import 'server-only';
import { FieldValue, Timestamp } from 'firebase-admin/firestore';
import { adminAuth, adminDb, kova } from './firebase-admin';
import { DELETED_COLLECTION, SANCTIONS_COLLECTION, SILME_BEKLEME_GUNU } from './sanctions';

/**
 * Kalici silme.
 *
 * Istemci hicbir seyi kalici silmiyor; yalnizca `deletedAt` isareti
 * birakiyor. Burasi, suresi dolanlari alt koleksiyonlari ve dosyalariyla
 * birlikte gercekten siler. Admin SDK guvenlik kurallarini atladigi icin
 * recursiveDelete tum alt koleksiyonlara iner — istemciden yapilamayan,
 * yarida kalirsa artik veri biraktigi icin yapilmamasi gereken is.
 */

/** `deletedAt` damgasindan bitis tarihi. */
export function bitisTarihi(deletedAt: unknown): Date | null {
  if (deletedAt instanceof Timestamp) {
    return new Date(deletedAt.toMillis() + SILME_BEKLEME_GUNU * 864e5);
  }
  return null;
}

export function suresiDoldu(deletedAt: unknown, simdi = new Date()): boolean {
  const b = bitisTarihi(deletedAt);
  return b !== null && simdi > b;
}

/**
 * Ciftligi alt koleksiyonlari ve fotograflariyla birlikte siler.
 *
 * Uyelerin profilindeki bagi once kopariyoruz. Yoksa `farmIds` icinde
 * olmayan bir ciftligin kimligi kaliyor, daha kotusu `activeFarmId` o
 * ciftligi gosteriyor: uygulama acilista var olmayan bir ciftligi okumaya
 * calisiyor, listeler bos geliyor ve kullanicinin disari cikis yolu yok.
 * Uye listesi `recursiveDelete` ile gidecegi icin once okunmali.
 */
export async function ciftligiKaliciSil(farmId: string): Promise<void> {
  const uyeler = await adminDb
    .collection('farms')
    .doc(farmId)
    .collection('members')
    .get()
    .catch(() => null);

  for (const uye of uyeler?.docs ?? []) {
    const ref = adminDb.collection('userProfiles').doc(uye.id);
    const profil = await ref.get().catch(() => null);
    if (!profil?.exists) continue;

    const guncelleme: Record<string, unknown> = {
      farmIds: FieldValue.arrayRemove(farmId),
    };
    // Baska bir ciftlige gecmis olabilir: yalnizca hala bunu gosteriyorsa sil.
    if (profil.data()?.activeFarmId === farmId) {
      guncelleme.activeFarmId = FieldValue.delete();
    }
    await ref.set(guncelleme, { merge: true }).catch(() => {});
  }

  await adminDb.recursiveDelete(adminDb.collection('farms').doc(farmId));
  await kova()
    .deleteFiles({ prefix: `farms/${farmId}/` })
    .catch(() => {});
}

export interface KullaniciSilmeSonucu {
  silinenCiftlikler: string[];
  silinenIlan: number;
}

/**
 * Kullaniciyi ve geride birakacagi her seyi siler.
 *
 * Sahibi oldugu ciftlikler, baska uyeleri olsa bile silinir: sahip
 * ciftligi devretmeden hesabini kapatiyorsa ciftlik de kapanir. Sahipsiz
 * ciftlik birakmak, kimsenin yonetemedigi ama verisi duran kayitlar
 * demekti — veritabaninda zaten bu yuzden artik kayitlar olusmustu.
 */
export async function kullaniciyiTemizle(uid: string): Promise<KullaniciSilmeSonucu> {
  const silinenCiftlikler: string[] = [];

  const ciftlikler = await adminDb.collection('farms').where('ownerId', '==', uid).get();
  for (const c of ciftlikler.docs) {
    await ciftligiKaliciSil(c.id);
    silinenCiftlikler.push(c.id);
  }

  // Sahibi olmadigi ciftliklerdeki uyeligini kaldir.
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

  const ilanlar = await adminDb.collection('listings').where('sellerUserId', '==', uid).get();
  if (!ilanlar.empty) {
    const toplu = adminDb.batch();
    ilanlar.docs.forEach((d) => toplu.delete(d.ref));
    await toplu.commit();
  }
  await kova()
    .deleteFiles({ prefix: `listings/${uid}/` })
    .catch(() => {});

  await adminDb.collection('userProfiles').doc(uid).delete().catch(() => {});
  await adminDb.collection(SANCTIONS_COLLECTION).doc(uid).delete().catch(() => {});
  await adminAuth.deleteUser(uid).catch(() => {});
  await adminDb.collection(DELETED_COLLECTION).doc(uid).delete().catch(() => {});

  return { silinenCiftlikler, silinenIlan: ilanlar.size };
}

export interface TemizlikRaporu {
  silinenKullanici: string[];
  silinenCiftlik: string[];
  silinenOtp: number;
  atlanan: { tur: string; id: string; sebep: string }[];
}

/**
 * Zamanlanmis temizlik. Suresi dolmus her seyi siler.
 *
 * Yonetici tarafindan silme kuyruguna konan hesaplar (deletedUsers)
 * buraya dahil degil: onlari yonetici bilerek isaretledi ve kalici
 * silmeyi de yonetici onaylamali. Burasi yalnizca kullanicinin kendi
 * baslattigi silmeleri bitirir.
 */
export async function suresiDolanlariTemizle(simdi = new Date()): Promise<TemizlikRaporu> {
  const rapor: TemizlikRaporu = { silinenKullanici: [], silinenCiftlik: [], silinenOtp: 0, atlanan: [] };

  // 1) Kendi hesabini silmek isteyen kullanicilar
  const bekleyenler = await adminDb
    .collection('userProfiles')
    .where('accountStatus', '==', 'pendingDelete')
    .get();

  for (const d of bekleyenler.docs) {
    const deletedAt = d.data().deletedAt;
    if (!deletedAt) {
      rapor.atlanan.push({ tur: 'kullanici', id: d.id, sebep: 'deletedAt yok' });
      continue;
    }
    if (!suresiDoldu(deletedAt, simdi)) continue;

    // Yonetici hesabi bu yoldan silinmesin.
    const auth = await adminAuth.getUser(d.id).catch(() => null);
    if (auth?.customClaims?.adminRole) {
      rapor.atlanan.push({ tur: 'kullanici', id: d.id, sebep: 'yonetici hesabi' });
      continue;
    }

    await kullaniciyiTemizle(d.id);
    rapor.silinenKullanici.push(d.id);
  }

  // 2) Silme kuyrugundaki ciftlikler. Sahibi birlikte silindiyse
  //    ciftlik zaten gitmistir; kalanlar dogrudan silinen ciftlikler.
  const ciftlikler = await adminDb.collection('farms').where('deletedAt', '!=', null).get();
  for (const d of ciftlikler.docs) {
    if (!suresiDoldu(d.data().deletedAt, simdi)) continue;
    await ciftligiKaliciSil(d.id);
    rapor.silinenCiftlik.push(d.id);
  }

  // 3) Olmus dogrulama kodu ve hiz sayaclari.
  //    Her kayit isini bitirince cop; birikmelerinin tek sonucu sisen
  //    bir koleksiyon olurdu. Bir gun eskiyenler gidiyor: pencereler
  //    en fazla bir saatlik, o yuzden bir gun fazlasiyla guvenli.
  rapor.silinenOtp = await eskiOtpKayitlariniSil(simdi);

  if (rapor.silinenKullanici.length > 0 || rapor.silinenCiftlik.length > 0) {
    await adminDb.collection('adminAuditLogs').add({
      action: 'system.purge',
      actorEmail: 'sistem',
      actorUid: 'sistem',
      targetType: 'system',
      targetId: 'temizlik',
      reason: `Saklama süresi (${SILME_BEKLEME_GUNU} gün) doldu.`,
      details: {
        silinenKullanici: rapor.silinenKullanici,
        silinenCiftlik: rapor.silinenCiftlik,
        atlanan: rapor.atlanan,
      },
      at: FieldValue.serverTimestamp(),
    });
  }

  return rapor;
}

/**
 * Bir gunden eski OTP kayitlarini siler.
 *
 * Kodun kendisi zaten dogrulanınca ya da suresi dolunca ise yaramiyor;
 * burada temizlenen yalnizca kabuk: hiz sayaclari ve olmus ozetler.
 */
async function eskiOtpKayitlariniSil(simdi: Date): Promise<number> {
  const sinir = Timestamp.fromMillis(simdi.getTime() - 24 * 60 * 60 * 1000);
  let silinen = 0;

  for (const koleksiyon of ['otpKodlari', 'otpIpSayaclari']) {
    const alan = koleksiyon === 'otpKodlari' ? 'sonGonderim' : 'pencereBasi';
    const snap = await adminDb
      .collection(koleksiyon)
      .where(alan, '<', sinir)
      .limit(500)
      .get();

    if (snap.empty) continue;
    const toplu = adminDb.batch();
    snap.docs.forEach((d) => toplu.delete(d.ref));
    await toplu.commit();
    silinen += snap.size;
  }

  return silinen;
}
