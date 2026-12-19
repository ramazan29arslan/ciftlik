'use server';

import { FieldValue } from 'firebase-admin/firestore';
import { revalidatePath } from 'next/cache';
import { recordAudit, type AuditAction } from './audit';
import { requireSuper } from './auth';
import { adminAuth, adminDb, kova } from './firebase-admin';
import {
  DELETED_COLLECTION,
  SANCTIONS_COLLECTION,
  SILME_BEKLEME_GUNU,
  girisiKapali,
  type SanctionStatus,
} from './sanctions';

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

  const silinenCiftlikler: string[] = [];
  const sahipsizKalanlar: string[] = [];

  // 1) Sahibi oldugu ciftlikler
  const ciftlikler = await adminDb.collection('farms').where('ownerId', '==', uid).get();
  for (const c of ciftlikler.docs) {
    const uyeler = await c.ref.collection('members').count().get();
    if (uyeler.data().count > 1) {
      // Baskalari da var: ciftligi silmek onlarin verisini de silerdi.
      sahipsizKalanlar.push(c.id);
      await c.ref.collection('members').doc(uid).delete().catch(() => {});
      continue;
    }
    await adminDb.recursiveDelete(c.ref);
    await kova()
      .deleteFiles({ prefix: `farms/${c.id}/` })
      .catch(() => {});
    silinenCiftlikler.push(c.id);
  }

  // 2) Uye oldugu ama sahibi olmadigi ciftliklerden cikar
  const profil = (await adminDb.collection('userProfiles').doc(uid).get()).data() ?? {};
  for (const farmId of (profil.farmIds as string[] | undefined) ?? []) {
    if (silinenCiftlikler.includes(farmId)) continue;
    await adminDb
      .collection('farms')
      .doc(farmId)
      .collection('members')
      .doc(uid)
      .delete()
      .catch(() => {});
  }

  // 3) Ilanlar ve fotograflari
  const ilanlar = await adminDb.collection('listings').where('sellerUserId', '==', uid).get();
  const toplu = adminDb.batch();
  ilanlar.docs.forEach((d) => toplu.delete(d.ref));
  await toplu.commit();
  await kova()
    .deleteFiles({ prefix: `listings/${uid}/` })
    .catch(() => {});

  // 4) Profil, yaptirim kaydi ve Auth hesabi
  await adminDb.collection('userProfiles').doc(uid).delete().catch(() => {});
  await adminDb.collection(SANCTIONS_COLLECTION).doc(uid).delete().catch(() => {});
  await adminAuth.deleteUser(uid).catch(() => {});
  await adminDb.collection(DELETED_COLLECTION).doc(uid).delete();

  // Gunluk kaydi kaliyor: kimin ne zaman neden sildigi silinmemeli.
  await recordAudit(oturum, {
    action: 'user.delete',
    targetType: 'user',
    targetId: uid,
    reason: gerekce.trim(),
    details: {
      kalici: true,
      silinenCiftlikler,
      sahipsizKalanCiftlikler: sahipsizKalanlar,
      silinenIlan: ilanlar.size,
    },
  });

  revalidatePath('/kullanicilar');
  revalidatePath('/silinenler');

  return {
    tamam: true,
    mesaj:
      sahipsizKalanlar.length > 0
        ? `Hesap kalıcı olarak silindi. ${sahipsizKalanlar.length} çiftlik sahipsiz kaldı, devredilmesi gerekiyor.`
        : 'Hesap ve tüm verisi kalıcı olarak silindi.',
  };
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
