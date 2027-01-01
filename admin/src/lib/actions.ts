'use server';

import { FieldValue } from 'firebase-admin/firestore';
import { revalidatePath } from 'next/cache';
import { recordAudit, type AuditAction } from './audit';
import { requireSession, requireSuper } from './auth';
import { adminAuth, adminDb, kova } from './firebase-admin';
import { istekDenetle, istekDurumu, kimlik, metin } from './katilma';
import { mailSablonu, metinHtml, topluMailGonder, type Alici } from './mail';
import {
  DELETED_COLLECTION,
  FARM_DELETE_REASON,
  SANCTIONS_COLLECTION,
  SILME_BEKLEME_GUNU,
  girisiKapali,
  type SanctionStatus,
} from './sanctions';
import {
  ciftligiKaliciSil as ciftlikVerisiniYokEt,
  kullaniciyiTemizle,
  suresiDoldu,
} from './temizlik';
import { MAIL_HEDEF_ADI, type DuyuruTipi, type MailHedefi } from './types';

export interface Sonuc {
  tamam: boolean;
  mesaj: string;
}

function hata(mesaj: string): Sonuc {
  return { tamam: false, mesaj };
}

/** Yaptirimlarda gerekce zorunlu: gunluge "neden" yazilmadan islem olmaz. */
function gerekceKontrol(gerekce: string): string | null {
  const g = gerekce.trim();
  if (g.length < 10) return 'Gerekçe en az 10 karakter olmalı.';
  if (g.length > 500) return 'Gerekçe en fazla 500 karakter olabilir.';
  return null;
}

/* ── Kullanici yaptirimlari ─────────────────────────────── */

async function yaptirimUygula(
  uid: string,
  durum: SanctionStatus,
  gerekce: string,
  islem: AuditAction,
  gunSayisi?: number,
): Promise<Sonuc> {
  const oturum = await requireSuper();

  const g = gerekceKontrol(gerekce);
  if (g) return hata(g);

  // Yoneticinin kendi hesabini kilitlemesini engelle.
  if (uid === oturum.uid) return hata('Kendi hesabınıza yaptırım uygulayamazsınız.');

  let kullanici;
  try {
    kullanici = await adminAuth.getUser(uid);
  } catch {
    return hata('Kullanıcı bulunamadı.');
  }

  // Baska bir yoneticiyi kilitlemek kazara olmasin.
  if (kullanici.customClaims?.adminRole) {
    return hata('Panel yetkisi olan bir hesaba yaptırım uygulanamaz. Önce yetkisini alın.');
  }

  const bitis =
    durum === 'suspended' && gunSayisi
      ? new Date(Date.now() + gunSayisi * 24 * 60 * 60 * 1000)
      : null;

  const oncekiDurum =
    (await adminDb.collection(SANCTIONS_COLLECTION).doc(uid).get()).data()?.status ?? 'none';

  // Girisi kapatmasi gerekiyorsa Auth tarafinda da kapat. Sadece
  // Firestore'a bayrak koymak yetmez: kullanici uygulamayi kullanmaya
  // devam eder, cunku istemci o bayragi okumak zorunda degil.
  await adminAuth.updateUser(uid, { disabled: girisiKapali(durum) });
  if (girisiKapali(durum)) {
    // Acik oturumlar da dussun, yoksa token suresi dolana kadar icerde.
    await adminAuth.revokeRefreshTokens(uid);
  }

  await adminDb.collection(SANCTIONS_COLLECTION).doc(uid).set({
    status: durum,
    reason: gerekce.trim(),
    until: bitis,
    updatedAt: FieldValue.serverTimestamp(),
    updatedBy: oturum.uid,
    updatedByEmail: oturum.email,
  });

  await recordAudit(oturum, {
    action: islem,
    targetType: 'user',
    targetId: uid,
    reason: gerekce.trim(),
    details: {
      oncekiDurum,
      yeniDurum: durum,
      girisKapatildi: girisiKapali(durum),
      bitis: bitis?.toISOString() ?? null,
    },
  });

  revalidatePath(`/kullanicilar/${uid}`);
  revalidatePath('/kullanicilar');
  return { tamam: true, mesaj: 'Uygulandı.' };
}

export async function kullaniciUyar(uid: string, gerekce: string): Promise<Sonuc> {
  return yaptirimUygula(uid, 'warned', gerekce, 'user.warn');
}

export async function kullaniciKisitla(uid: string, gerekce: string): Promise<Sonuc> {
  return yaptirimUygula(uid, 'restricted', gerekce, 'user.restrict');
}

export async function kullaniciAskiyaAl(
  uid: string,
  gerekce: string,
  gun: number,
): Promise<Sonuc> {
  if (!Number.isInteger(gun) || gun < 1 || gun > 365) {
    return hata('Askı süresi 1 ile 365 gün arasında olmalı.');
  }
  return yaptirimUygula(uid, 'suspended', gerekce, 'user.suspend', gun);
}

export async function kullaniciYasakla(uid: string, gerekce: string): Promise<Sonuc> {
  return yaptirimUygula(uid, 'banned', gerekce, 'user.disable');
}

export async function yaptirimKaldir(uid: string, gerekce: string): Promise<Sonuc> {
  const oturum = await requireSuper();
  const g = gerekceKontrol(gerekce);
  if (g) return hata(g);

  try {
    await adminAuth.updateUser(uid, { disabled: false });
  } catch {
    return hata('Kullanıcı bulunamadı.');
  }

  await adminDb.collection(SANCTIONS_COLLECTION).doc(uid).set({
    status: 'none',
    reason: gerekce.trim(),
    until: null,
    updatedAt: FieldValue.serverTimestamp(),
    updatedBy: oturum.uid,
    updatedByEmail: oturum.email,
  });

  await recordAudit(oturum, {
    action: 'user.enable',
    targetType: 'user',
    targetId: uid,
    reason: gerekce.trim(),
  });

  revalidatePath(`/kullanicilar/${uid}`);
  revalidatePath('/kullanicilar');
  return { tamam: true, mesaj: 'Yaptırım kaldırıldı.' };
}

/* ── Hesap silme ────────────────────────────────────────── */

/**
 * Yumusak silme: hesap hemen kapatilir ama veri 30 gun durur.
 *
 * Yanlislikla silinen bir hesabin geri donusu olmali — gercek silme
 * geri alinamaz ve kullanicinin butun ciftlik gecmisi gider.
 */
export async function kullaniciSil(uid: string, gerekce: string): Promise<Sonuc> {
  const oturum = await requireSuper();
  const g = gerekceKontrol(gerekce);
  if (g) return hata(g);
  if (uid === oturum.uid) return hata('Kendi hesabınızı silemezsiniz.');

  let kullanici;
  try {
    kullanici = await adminAuth.getUser(uid);
  } catch {
    return hata('Kullanıcı bulunamadı.');
  }
  if (kullanici.customClaims?.adminRole) {
    return hata('Panel yetkisi olan bir hesap silinemez. Önce yetkisini alın.');
  }

  const profil = (await adminDb.collection('userProfiles').doc(uid).get()).data() ?? {};

  await adminAuth.updateUser(uid, { disabled: true });
  await adminAuth.revokeRefreshTokens(uid);

  const silmeTarihi = new Date(Date.now() + SILME_BEKLEME_GUNU * 24 * 60 * 60 * 1000);

  await adminDb.collection(DELETED_COLLECTION).doc(uid).set({
    uid,
    email: kullanici.email ?? null,
    displayName: kullanici.displayName ?? profil.displayName ?? null,
    reason: gerekce.trim(),
    requestedAt: FieldValue.serverTimestamp(),
    requestedBy: oturum.uid,
    requestedByEmail: oturum.email,
    purgeAfter: silmeTarihi,
    // Geri alinabilsin diye profilin o anki hali.
    profilYedegi: profil,
  });

  await recordAudit(oturum, {
    action: 'user.delete',
    targetType: 'user',
    targetId: uid,
    reason: gerekce.trim(),
    details: { email: kullanici.email, kalicilasma: silmeTarihi.toISOString() },
  });

  revalidatePath(`/kullanicilar/${uid}`);
  revalidatePath('/kullanicilar');
  revalidatePath('/silinenler');
  return {
    tamam: true,
    mesaj: `Hesap kapatıldı. ${SILME_BEKLEME_GUNU} gün içinde geri alınabilir.`,
  };
}

export async function kullaniciGeriAl(uid: string, gerekce: string): Promise<Sonuc> {
  const oturum = await requireSuper();
  const g = gerekceKontrol(gerekce);
  if (g) return hata(g);

  const kayit = await adminDb.collection(DELETED_COLLECTION).doc(uid).get();
  if (!kayit.exists) return hata('Bu hesap silinmek üzere işaretlenmemiş.');

  try {
    await adminAuth.updateUser(uid, { disabled: false });
  } catch {
    return hata('Hesap Auth tarafında bulunamadı; kalıcı olarak silinmiş olabilir.');
  }

  await adminDb.collection(DELETED_COLLECTION).doc(uid).delete();
  await adminDb.collection(SANCTIONS_COLLECTION).doc(uid).set(
    {
      status: 'none',
      reason: gerekce.trim(),
      until: null,
      updatedAt: FieldValue.serverTimestamp(),
      updatedBy: oturum.uid,
      updatedByEmail: oturum.email,
    },
    { merge: true },
  );

  await recordAudit(oturum, {
    action: 'user.restore',
    targetType: 'user',
    targetId: uid,
    reason: gerekce.trim(),
  });

  revalidatePath(`/kullanicilar/${uid}`);
  revalidatePath('/silinenler');
  return { tamam: true, mesaj: 'Hesap geri alındı.' };
}

/**
 * Gercek silme. Geri donusu yok.
 *
 * Sadece profil belgesini silmek yetmez — Auth hesabi, ciftlik verisi,
 * ilanlar ve depodaki fotograflar geride kalir. Hepsi burada.
 *
 * Baskalarinin da uye oldugu bir ciftlik silinmiyor: o ciftlik artik
 * sahipsiz kaliyor ve devredilmesi gerekiyor, gunlukte isaretleniyor.
 */
export async function kullaniciyiKaliciSil(uid: string, gerekce: string): Promise<Sonuc> {
  const oturum = await requireSuper();
  const g = gerekceKontrol(gerekce);
  if (g) return hata(g);
  if (uid === oturum.uid) return hata('Kendi hesabınızı silemezsiniz.');

  const kayit = await adminDb.collection(DELETED_COLLECTION).doc(uid).get();
  if (!kayit.exists) {
    return hata('Önce hesabı silinmek üzere işaretleyin; kalıcı silme o kuyruktan yapılır.');
  }

  // Sahibi oldugu ciftlikler, baska uyeleri olsa bile silinir: sahip
  // ciftligi devretmeden hesabini kapatiyorsa ciftlik de kapanir.
  const { silinenCiftlikler, silinenIlan } = await kullaniciyiTemizle(uid);

  // Gunluk kaydi kaliyor: kimin ne zaman neden sildigi silinmemeli.
  await recordAudit(oturum, {
    action: 'user.delete',
    targetType: 'user',
    targetId: uid,
    reason: gerekce.trim(),
    details: { kalici: true, silinenCiftlikler, silinenIlan },
  });

  revalidatePath('/kullanicilar');
  revalidatePath('/silinenler');

  return {
    tamam: true,
    mesaj:
      silinenCiftlikler.length > 0
        ? `Hesap kalıcı olarak silindi. ${silinenCiftlikler.length} çiftlik de verisiyle birlikte silindi.`
        : 'Hesap ve tüm verisi kalıcı olarak silindi.',
  };
}

/* ── Ciftlik silme ──────────────────────────────────────── */

/** Silinen ciftligi yoluna koyan ortak adimlar. */
async function ciftlikOku(farmId: string) {
  const ref = adminDb.collection('farms').doc(farmId);
  const doc = await ref.get();
  return { ref, doc, veri: doc.data() };
}

function ciftlikYolunuTazele(farmId: string) {
  revalidatePath(`/ciftlikler/${farmId}`);
  revalidatePath('/ciftlikler');
  revalidatePath('/silinenler');
}

/**
 * Yumusak silme: ciftlik kuyruga girer, verisi SILME_BEKLEME_GUNU gun durur.
 *
 * Uygulamadaki sahip silmesiyle ayni alanlari yaziyor (`deletedAt`,
 * `deletedBy`, `deleteReason`), yalnizca sebep kodu farkli. Boylece silme
 * kuyrugu sayfasi, zamanlanmis temizlik ve uygulamanin kendi filtreleri
 * hicbir degisiklik olmadan bu kaydi da taniyor.
 *
 * Uyelerin profilinden bagi hemen kopariyoruz: silinmis bir ciftlik
 * kimsenin ekraninda durmamali. Geri alinirsa uyelikler `members` alt
 * koleksiyonunda duruyor, oradan yeniden baglaniyor.
 */
export async function ciftlikSil(farmId: string, gerekce: string): Promise<Sonuc> {
  const oturum = await requireSuper();
  const g = gerekceKontrol(gerekce);
  if (g) return hata(g);

  const { ref, doc, veri } = await ciftlikOku(farmId);
  if (!doc.exists) return hata('Çiftlik bulunamadı.');
  if (veri?.deletedAt) return hata('Bu çiftlik zaten silme kuyruğunda.');

  const uyeler = await ref.collection('members').get();

  const toplu = adminDb.batch();
  toplu.set(
    ref,
    {
      deletedAt: FieldValue.serverTimestamp(),
      deletedBy: oturum.uid,
      deleteReason: FARM_DELETE_REASON.yonetici,
    },
    { merge: true },
  );
  for (const uye of uyeler.docs) {
    toplu.set(
      adminDb.collection('userProfiles').doc(uye.id),
      {
        farmIds: FieldValue.arrayRemove(farmId),
        activeFarmId: FieldValue.delete(),
      },
      { merge: true },
    );
  }
  await toplu.commit();

  // Davet kodlari kapansin: silinmis ciftlige katilim olmamali.
  const davetler = await adminDb.collection('farmInvites').where('farmId', '==', farmId).get();
  if (!davetler.empty) {
    const davetToplu = adminDb.batch();
    davetler.docs.forEach((d) => davetToplu.update(d.ref, { status: 'expired' }));
    await davetToplu.commit();
  }

  await recordAudit(oturum, {
    action: 'farm.delete',
    targetType: 'farm',
    targetId: farmId,
    reason: gerekce.trim(),
    details: {
      ad: veri?.name ?? null,
      sahip: veri?.ownerId ?? null,
      uyeSayisi: uyeler.size,
      kapatilanDavet: davetler.size,
    },
  });

  ciftlikYolunuTazele(farmId);
  return {
    tamam: true,
    mesaj: `Çiftlik kuyruğa alındı. ${SILME_BEKLEME_GUNU} gün içinde geri alınabilir.`,
  };
}

/** Kuyruktaki ciftligi geri alir. Saklama suresi dolduysa reddeder. */
export async function ciftlikGeriAl(farmId: string, gerekce: string): Promise<Sonuc> {
  const oturum = await requireSuper();
  const g = gerekceKontrol(gerekce);
  if (g) return hata(g);

  const { ref, doc, veri } = await ciftlikOku(farmId);
  if (!doc.exists) return hata('Çiftlik bulunamadı.');
  if (!veri?.deletedAt) return hata('Bu çiftlik silme kuyruğunda değil.');
  if (suresiDoldu(veri.deletedAt)) {
    return hata('Saklama süresi doldu; bu çiftlik geri alınamaz.');
  }

  const uyeler = await ref.collection('members').get();

  const toplu = adminDb.batch();
  toplu.set(
    ref,
    {
      deletedAt: FieldValue.delete(),
      deletedBy: FieldValue.delete(),
      deleteReason: FieldValue.delete(),
    },
    { merge: true },
  );
  // activeFarmId bilerek geri yazilmiyor: kullanici bu arada baska bir
  // ciftlige gecmis olabilir, onu habersiz geri cevirmek yanlis olur.
  for (const uye of uyeler.docs) {
    toplu.set(
      adminDb.collection('userProfiles').doc(uye.id),
      { farmIds: FieldValue.arrayUnion(farmId) },
      { merge: true },
    );
  }
  await toplu.commit();

  await recordAudit(oturum, {
    action: 'farm.restore',
    targetType: 'farm',
    targetId: farmId,
    reason: gerekce.trim(),
    details: { ad: veri?.name ?? null, uyeSayisi: uyeler.size },
  });

  ciftlikYolunuTazele(farmId);
  return { tamam: true, mesaj: 'Çiftlik geri alındı. Üyeler yeniden erişebilir.' };
}

/**
 * Gercek silme. Geri donusu yok.
 *
 * Kullanici silmede oldugu gibi yalnizca kuyruktan yapiliyor: tek tiklamayla
 * yok edilebilen bir ciftlik, yanlis satira basmanin bedelini butun hayvan,
 * tarla ve stok gecmisine odetir.
 */
export async function ciftlikKaliciSil(farmId: string, gerekce: string): Promise<Sonuc> {
  const oturum = await requireSuper();
  const g = gerekceKontrol(gerekce);
  if (g) return hata(g);

  const { doc, veri } = await ciftlikOku(farmId);
  if (!doc.exists) return hata('Çiftlik bulunamadı.');
  if (!veri?.deletedAt) {
    return hata('Önce çiftliği silme kuyruğuna alın; kalıcı silme o kuyruktan yapılır.');
  }

  await ciftlikVerisiniYokEt(farmId);

  await recordAudit(oturum, {
    action: 'farm.delete',
    targetType: 'farm',
    targetId: farmId,
    reason: gerekce.trim(),
    details: { kalici: true, ad: veri?.name ?? null, sahip: veri?.ownerId ?? null },
  });

  ciftlikYolunuTazele(farmId);
  return { tamam: true, mesaj: 'Çiftlik ve tüm verisi kalıcı olarak silindi.' };
}

/* ── Ciftlige katilma istekleri ─────────────────────────── */

/**
 * Istegi onaylar ve kullaniciyi ciftlige uye yapar.
 *
 * Hepsi tek islemde (transaction): uyelik yazilip istek "bekliyor" kalirsa
 * ikinci onay davet kodunun hakkini bosa harcar; tersi olursa kullanici
 * "onaylandi" gorup ciftlige giremez.
 *
 * activeFarmId bilerek degismiyor: kullanici o an oteki ciftliginde
 * calisiyor olabilir, gecisi uygulamadan kendisi yapiyor.
 */
export async function katilmaIstegiOnayla(istekId: string, gerekce: string): Promise<Sonuc> {
  const oturum = await requireSuper();
  const g = gerekceKontrol(gerekce);
  if (g) return hata(g);

  const ref = adminDb.collection('multiFarmRequests').doc(istekId);
  const uid = kimlik((await ref.get()).data()?.userId);
  if (!uid) return hata('İstek bulunamadı.');

  const hesap = await adminAuth.getUser(uid).catch(() => null);

  const sonuc = await adminDb.runTransaction(async (t) => {
    const istek = (await t.get(ref)).data();
    if (!istek) return { hata: 'İstek bulunamadı.' };
    if (istekDurumu(istek.status) !== 'pending') return { hata: 'Bu istek zaten sonuçlanmış.' };

    const farmId = kimlik(istek.farmId);
    const kod = kimlik(istek.inviteCode);
    if (!farmId || !kod) return { hata: 'İstek eksik ya da bozuk; yalnızca reddedilebilir.' };

    const ciftlikRef = adminDb.collection('farms').doc(farmId);
    const uyeRef = ciftlikRef.collection('members').doc(uid);
    const davetRef = adminDb.collection('farmInvites').doc(kod);

    const [ciftlik, uye, davet] = await Promise.all([
      t.get(ciftlikRef),
      t.get(uyeRef),
      t.get(davetRef),
    ]);
    const davetEdenUid = kimlik(davet.data()?.createdBy);
    const davetEden = davetEdenUid
      ? (await t.get(ciftlikRef.collection('members').doc(davetEdenUid))).data()
      : undefined;

    const { rol, engel } = istekDenetle({
      istek,
      davet: davet.data(),
      ciftlik: ciftlik.data(),
      davetEden,
      hesapAcik: hesap !== null && !hesap.disabled,
    });
    if (engel !== null) return { hata: engel };

    // Bu arada baska yoldan uye olduysa rolune dokunma, kodu da harcama.
    if (!uye.exists) {
      t.set(uyeRef, {
        role: rol,
        displayName: hesap?.displayName ?? metin(istek.userName) ?? '',
        email: hesap?.email ?? '',
        joinedAt: FieldValue.serverTimestamp(),
        addedBy: davetEdenUid,
      });
      t.update(davetRef, { usedCount: FieldValue.increment(1) });
    }
    t.set(
      adminDb.collection('userProfiles').doc(uid),
      { farmIds: FieldValue.arrayUnion(farmId) },
      { merge: true },
    );
    t.update(ref, { status: 'approved', role: rol, reviewedAt: FieldValue.serverTimestamp() });

    return {
      farmId,
      ad: metin(ciftlik.data()?.name),
      rol,
      zatenUye: uye.exists,
    };
  });
  if (sonuc.hata !== undefined) return hata(sonuc.hata);

  await recordAudit(oturum, {
    action: 'farm.join.approve',
    targetType: 'farm',
    targetId: sonuc.farmId,
    reason: gerekce.trim(),
    details: {
      istekId,
      ciftlik: sonuc.ad,
      uid,
      email: hesap?.email ?? null,
      rol: sonuc.rol,
      zatenUye: sonuc.zatenUye,
    },
  });

  revalidatePath('/istekler');
  revalidatePath(`/ciftlikler/${sonuc.farmId}`);
  revalidatePath(`/kullanicilar/${uid}`);
  return { tamam: true, mesaj: 'Onaylandı. Kullanıcı çiftliğe eklendi.' };
}

/** Istegi reddeder. Gerekce kullaniciya uygulamada gosteriliyor. */
export async function katilmaIstegiReddet(istekId: string, gerekce: string): Promise<Sonuc> {
  const oturum = await requireSuper();
  const g = gerekceKontrol(gerekce);
  if (g) return hata(g);

  const ref = adminDb.collection('multiFarmRequests').doc(istekId);
  const sonuc = await adminDb.runTransaction(async (t) => {
    const istek = (await t.get(ref)).data();
    if (!istek) return { hata: 'İstek bulunamadı.' };
    if (istekDurumu(istek.status) !== 'pending') return { hata: 'Bu istek zaten sonuçlanmış.' };

    t.update(ref, {
      status: 'rejected',
      rejectReason: gerekce.trim(),
      reviewedAt: FieldValue.serverTimestamp(),
    });
    return { istek };
  });
  if (sonuc.hata !== undefined) return hata(sonuc.hata);

  const { istek } = sonuc;
  await recordAudit(oturum, {
    action: 'farm.join.reject',
    targetType: 'farm',
    targetId: kimlik(istek.farmId) ?? '',
    reason: gerekce.trim(),
    details: {
      istekId,
      ciftlik: istek.farmName ?? null,
      uid: istek.userId ?? null,
      email: istek.userEmail ?? null,
    },
  });

  revalidatePath('/istekler');
  return { tamam: true, mesaj: 'İstek reddedildi. Kullanıcı gerekçeyi uygulamada görecek.' };
}

/* ── Ilan denetimi ──────────────────────────────────────── */

/**
 * Ilani yayindan kaldirir. Silmez: satici itiraz ederse geri alinabilsin
 * ve neyin neden kaldirildigi gorulebilsin.
 *
 * moderationReason alanini uygulama satisiya gosterebilir; ilan neden
 * kalktigini bilmeden tekrar ayni ilani acar.
 */
export async function ilanKaldir(ilanId: string, gerekce: string): Promise<Sonuc> {
  const oturum = await requireSuper();
  const g = gerekceKontrol(gerekce);
  if (g) return hata(g);

  const ref = adminDb.collection('listings').doc(ilanId);
  const doc = await ref.get();
  if (!doc.exists) return hata('İlan bulunamadı.');

  const onceki = doc.data()?.status ?? 'active';
  if (onceki === 'removed') return hata('Bu ilan zaten yayında değil.');

  await ref.update({
    status: 'removed',
    moderationReason: gerekce.trim(),
    moderatedAt: FieldValue.serverTimestamp(),
    moderatedBy: oturum.email,
    // Geri alinirsa eski durumuna donsun.
    previousStatus: onceki,
  });

  await recordAudit(oturum, {
    action: 'listing.hide',
    targetType: 'listing',
    targetId: ilanId,
    reason: gerekce.trim(),
    details: {
      baslik: doc.data()?.title ?? null,
      satici: doc.data()?.sellerUserId ?? null,
      oncekiDurum: onceki,
    },
  });

  revalidatePath('/ilanlar');
  return { tamam: true, mesaj: 'İlan yayından kaldırıldı.' };
}

export async function ilanGeriAl(ilanId: string, gerekce: string): Promise<Sonuc> {
  const oturum = await requireSuper();
  const g = gerekceKontrol(gerekce);
  if (g) return hata(g);

  const ref = adminDb.collection('listings').doc(ilanId);
  const doc = await ref.get();
  if (!doc.exists) return hata('İlan bulunamadı.');

  const geriDonulecek = (doc.data()?.previousStatus as string | undefined) ?? 'active';

  await ref.update({
    status: geriDonulecek,
    moderationReason: FieldValue.delete(),
    moderatedAt: FieldValue.delete(),
    moderatedBy: FieldValue.delete(),
    previousStatus: FieldValue.delete(),
  });

  await recordAudit(oturum, {
    action: 'listing.restore',
    targetType: 'listing',
    targetId: ilanId,
    reason: gerekce.trim(),
    details: { yeniDurum: geriDonulecek },
  });

  revalidatePath('/ilanlar');
  return { tamam: true, mesaj: 'İlan yayına döndü.' };
}

/** Ilani ve fotograflarini kalici olarak siler. */
export async function ilanSil(ilanId: string, gerekce: string): Promise<Sonuc> {
  const oturum = await requireSuper();
  const g = gerekceKontrol(gerekce);
  if (g) return hata(g);

  const ref = adminDb.collection('listings').doc(ilanId);
  const doc = await ref.get();
  if (!doc.exists) return hata('İlan bulunamadı.');

  const d = doc.data()!;
  const satici = d.sellerUserId as string | undefined;

  await ref.delete();
  if (satici) {
    await kova()
      .deleteFiles({ prefix: `listings/${satici}/${ilanId}/` })
      .catch(() => {});
  }

  await recordAudit(oturum, {
    action: 'listing.delete',
    targetType: 'listing',
    targetId: ilanId,
    reason: gerekce.trim(),
    details: { baslik: d.title ?? null, satici: satici ?? null },
  });

  revalidatePath('/ilanlar');
  return { tamam: true, mesaj: 'İlan kalıcı olarak silindi.' };
}

/* ── Toplu mail ─────────────────────────────────────────── */

/**
 * Hedefe gore alici listesi.
 *
 * Disarida birakilanlar: e-postasi olmayan, hesabi kapali ve listeden
 * cikmis kullanicilar. Cikmis olani gondermek hem yanlis hem de ticari
 * iletide hukuken sorunlu.
 */
async function alicilariTopla(hedef: MailHedefi): Promise<Alici[]> {
  const [authKullanicilar, profilSnap] = await Promise.all([
    adminAuth.listUsers(1000).then((r) => r.users),
    adminDb.collection('userProfiles').get(),
  ]);

  const profiller = new Map(profilSnap.docs.map((d) => [d.id, d.data()]));

  let izinli: Set<string> | null = null;
  if (hedef === 'ciftlikSahipleri') {
    const ciftlikler = await adminDb.collection('farms').get();
    izinli = new Set(ciftlikler.docs.map((d) => d.data().ownerId as string).filter(Boolean));
  } else if (hedef === 'ilanVerenler') {
    const ilanlar = await adminDb.collection('listings').get();
    izinli = new Set(ilanlar.docs.map((d) => d.data().sellerUserId as string).filter(Boolean));
  }

  return authKullanicilar
    .filter((u) => {
      if (!u.email || u.disabled) return false;
      if (izinli && !izinli.has(u.uid)) return false;
      if (profiller.get(u.uid)?.mailOptOut === true) return false;
      return true;
    })
    .map((u) => ({
      uid: u.uid,
      email: u.email!,
      name: u.displayName ?? (profiller.get(u.uid)?.displayName as string | undefined) ?? '',
    }));
}

/** Gondermeden once kac kisiye gidecegini gosterebilmek icin. */
export async function aliciSayisi(hedef: MailHedefi): Promise<number> {
  await requireSuper();
  return (await alicilariTopla(hedef)).length;
}

export async function topluMailAt(
  konu: string,
  metin: string,
  hedef: MailHedefi,
): Promise<Sonuc> {
  const oturum = await requireSuper();

  if (konu.trim().length < 3) return hata('Konu en az 3 karakter olmalı.');
  if (konu.length > 200) return hata('Konu en fazla 200 karakter olabilir.');
  if (metin.trim().length < 20) return hata('Mesaj en az 20 karakter olmalı.');
  if (metin.length > 10000) return hata('Mesaj en fazla 10.000 karakter olabilir.');

  const alicilar = await alicilariTopla(hedef);
  if (alicilar.length === 0) return hata('Bu hedefte gönderilecek kimse yok.');

  const govde = metinHtml(metin);

  let sonuc;
  try {
    // Cikis baglantisi sablonda {{params.cikis}} olarak duruyor;
    // Brevo her surumde o aliciya ozel imzali URL ile degistiriyor.
    sonuc = await topluMailGonder(konu.trim(), mailSablonu(konu.trim(), govde, true), alicilar);
  } catch (e) {
    return hata(e instanceof Error ? e.message : 'Gönderim başarısız.');
  }

  // Icerigi sakla: hangi maili kime gonderdigimizi sonradan gorebilmeliyiz.
  const kayit = await adminDb.collection('mailLogs').add({
    konu: konu.trim(),
    metin,
    html: govde,
    hedef,
    hedefAdi: MAIL_HEDEF_ADI[hedef],
    aliciSayisi: alicilar.length,
    gonderilen: sonuc.gonderilen,
    basarisizSayisi: sonuc.basarisiz.length,
    basarisiz: sonuc.basarisiz.slice(0, 50),
    alicilar: alicilar.slice(0, 500).map((a) => ({ uid: a.uid, email: a.email })),
    gonderenUid: oturum.uid,
    gonderenEmail: oturum.email,
    gonderildi: FieldValue.serverTimestamp(),
  });

  await recordAudit(oturum, {
    action: 'mail.send',
    targetType: 'broadcast',
    targetId: kayit.id,
    reason: konu.trim(),
    details: {
      hedef,
      aliciSayisi: alicilar.length,
      gonderilen: sonuc.gonderilen,
      basarisiz: sonuc.basarisiz.length,
    },
  });

  revalidatePath('/mail');

  return sonuc.basarisiz.length > 0
    ? {
        tamam: true,
        mesaj: `${sonuc.gonderilen} kişiye gönderildi, ${sonuc.basarisiz.length} gönderim başarısız.`,
      }
    : { tamam: true, mesaj: `${sonuc.gonderilen} kişiye gönderildi.` };
}

/* ── Duyurular ──────────────────────────────────────────── */

/**
 * Uygulama ici duyuru. app_announcements koleksiyonu kurallarda
 * istemciye kapali yaziliyordu (allow write: if false) — zaten sunucu
 * bekliyordu.
 */
export async function duyuruYayinla(
  baslik: string,
  govde: string,
  tip: DuyuruTipi,
  surum?: string,
): Promise<Sonuc> {
  const oturum = await requireSuper();

  if (baslik.trim().length < 3) return hata('Başlık en az 3 karakter olmalı.');
  if (govde.trim().length < 10) return hata('İçerik en az 10 karakter olmalı.');

  const kayit = await adminDb.collection('app_announcements').add({
    title: baslik.trim(),
    body: govde.trim(),
    type: tip,
    version: surum?.trim() || null,
    createdAt: FieldValue.serverTimestamp(),
    createdBy: oturum.email,
  });

  await recordAudit(oturum, {
    action: 'announcement.publish',
    targetType: 'broadcast',
    targetId: kayit.id,
    reason: baslik.trim(),
    details: { tip, surum: surum?.trim() || null },
  });

  revalidatePath('/duyurular');
  return { tamam: true, mesaj: 'Duyuru yayınlandı. Kullanıcılar uygulamada görecek.' };
}

export async function duyuruSil(id: string, gerekce: string): Promise<Sonuc> {
  const oturum = await requireSuper();
  const g = gerekceKontrol(gerekce);
  if (g) return hata(g);

  const doc = await adminDb.collection('app_announcements').doc(id).get();
  if (!doc.exists) return hata('Duyuru bulunamadı.');

  await doc.ref.delete();

  await recordAudit(oturum, {
    action: 'announcement.publish',
    targetType: 'broadcast',
    targetId: id,
    reason: gerekce.trim(),
    details: { silindi: true, baslik: doc.data()?.title ?? null },
  });

  revalidatePath('/duyurular');
  return { tamam: true, mesaj: 'Duyuru kaldırıldı.' };
}

/* ── Destek kuyrugu ─────────────────────────────────────── */

/**
 * Destek mesajina cevap. Hem Firestore'a yaziliyor (kullanici
 * uygulamada gorsun) hem de mail gonderiliyor — kullanici uygulamayi
 * acmayabilir.
 *
 * Destek personeli de cevap yazabilir; yaptirim uygulayamaz.
 */
export async function destekCevapla(
  id: string,
  cevap: string,
  mailAt: boolean,
): Promise<Sonuc> {
  const oturum = await requireSession();

  if (cevap.trim().length < 10) return hata('Cevap en az 10 karakter olmalı.');
  if (cevap.length > 5000) return hata('Cevap en fazla 5.000 karakter olabilir.');

  const ref = adminDb.collection('feedback').doc(id);
  const doc = await ref.get();
  if (!doc.exists) return hata('Mesaj bulunamadı.');

  const d = doc.data()!;

  await ref.update({
    status: 'replied',
    adminReply: cevap.trim(),
    repliedAt: FieldValue.serverTimestamp(),
    repliedByEmail: oturum.email,
  });

  let mailNotu = '';
  if (mailAt && d.userEmail) {
    try {
      const sonuc = await topluMailGonder(
        'Mesajınıza cevap verdik',
        mailSablonu(
          'Mesajınıza cevap verdik',
          `${metinHtml(cevap.trim())}
           <hr style="border:0;border-top:1px solid #eee;margin:18px 0;">
           <p style="margin:0;color:#888;font-size:13px;">Sizin mesajınız:</p>
           ${metinHtml((d.message as string | undefined) ?? '')}`,
          false,
        ),
        [
          {
            uid: (d.userId as string | undefined) ?? id,
            email: d.userEmail as string,
            name: (d.userName as string | undefined) ?? '',
          },
        ],
      );
      mailNotu = sonuc.gonderilen > 0 ? ' Mail gönderildi.' : ' Mail gönderilemedi.';
    } catch {
      mailNotu = ' Mail gönderilemedi.';
    }
  }

  await recordAudit(oturum, {
    action: 'feedback.reply',
    targetType: 'feedback',
    targetId: id,
    reason: cevap.trim().slice(0, 200),
    details: { mailAtildi: mailAt, kullanici: d.userEmail ?? null },
  });

  revalidatePath('/destek');
  return { tamam: true, mesaj: 'Cevap kaydedildi.' + mailNotu };
}

/* ── Sikayetler ─────────────────────────────────────────── */

export type SikayetKarari = 'resolved' | 'dismissed';

/**
 * Bir hedefe gelen butun bekleyen sikayetleri birlikte sonuclandirir.
 *
 * Tek tek kapatmak, ayni ilana gelen on sikayette on kere ayni karari
 * yazmak demek olurdu.
 */
export async function sikayetSonuclandir(
  targetType: string,
  targetId: string,
  karar: SikayetKarari,
  aciklama: string,
): Promise<Sonuc> {
  const oturum = await requireSuper();
  const g = gerekceKontrol(aciklama);
  if (g) return hata(g);

  const snap = await adminDb
    .collection('reports')
    .where('targetType', '==', targetType)
    .where('targetId', '==', targetId)
    .where('status', '==', 'pending')
    .get();

  if (snap.empty) return hata('Bu hedefte bekleyen şikayet yok.');

  const toplu = adminDb.batch();
  snap.docs.forEach((d) =>
    toplu.update(d.ref, {
      status: karar,
      resolution: aciklama.trim(),
      resolvedAt: FieldValue.serverTimestamp(),
      resolvedBy: oturum.uid,
      resolvedByEmail: oturum.email,
    }),
  );
  await toplu.commit();

  await recordAudit(oturum, {
    action: 'report.resolve',
    targetType: 'report',
    targetId: `${targetType}:${targetId}`,
    reason: aciklama.trim(),
    details: { karar, sikayetSayisi: snap.size },
  });

  revalidatePath('/sikayetler');
  return {
    tamam: true,
    mesaj:
      karar === 'resolved'
        ? `${snap.size} şikayet haklı bulundu ve kapatıldı.`
        : `${snap.size} şikayet reddedildi.`,
  };
}
