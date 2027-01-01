// Kural testlerinin ortak kurulumu: emulator baglantisi, sahte kullanicilar
// ve her testten once yuklenen ornek ciftlik.
import { readFileSync } from 'node:fs';
import { initializeTestEnvironment } from '@firebase/rules-unit-testing';
import { Timestamp, doc, serverTimestamp, setDoc, setLogLevel } from 'firebase/firestore';

// Reddedilen her istek icin basilan uyarilar test ciktisini bogmasin.
setLogLevel('silent');

const oku = (ad) => readFileSync(new URL(`../${ad}`, import.meta.url), 'utf8');

/** Gercek ciftlik kimlikleri Firestore'un urettigi 20 karakterlik kimlikler. */
export const CIFTLIK = 'Ab1Cd2Ef3Gh4Ij5Kl6Mn';
export const BASKA_CIFTLIK = 'Zy9Xw8Vu7Ts6Rq5Po4Nm';

export const SAHIP = 'sahipUid';
export const YONETICI = 'yoneticiUid';
export const UYE = 'uyeUid';
export const GORUNTULEYICI = 'goruntuleyiciUid';
export const YABANCI = 'yabanciUid';

/** Uygulamanin farms/{id} altinda kullandigi veri koleksiyonlari. */
export const VERI_KOLEKSIYONLARI = [
  'animals',
  'vaccinations',
  'milkRecords',
  'vehicles',
  'fuelRecords',
  'maintenanceRecords',
  'buildings',
  'fields',
  'stockItems',
  'stockMovements',
  'documents',
  'activityLogs',
];

export const gunSonra = (n) => Timestamp.fromMillis(Date.now() + n * 864e5);

export async function ortamKur(projectId) {
  return initializeTestEnvironment({
    projectId,
    firestore: { rules: oku('firestore.rules') },
    storage: { rules: oku('storage.rules') },
  });
}

/** Kurallari atlayarak belge yazar (Admin SDK'nin yaptigi gibi). */
export async function tohumla(ortam, belgeler) {
  await ortam.withSecurityRulesDisabled(async (ctx) => {
    const db = ctx.firestore();
    await Promise.all(Object.entries(belgeler).map(([yol, veri]) => setDoc(doc(db, yol), veri)));
  });
}

const uyelik = (uid, role) => ({
  role,
  displayName: uid,
  email: `${uid}@ornek.com`,
  joinedAt: serverTimestamp(),
  addedBy: SAHIP,
});

export const davet = (degisen = {}) => ({
  farmId: CIFTLIK,
  farmName: 'Ornek',
  createdBy: SAHIP,
  role: 'member',
  usedCount: 0,
  maxUses: 10,
  expiresAt: gunSonra(7),
  status: 'active',
  createdAt: serverTimestamp(),
  ...degisen,
});

/** Dort rolden birer uyesi ve birer kaydi olan ornek ciftlik. */
export async function ornekCiftlik(ortam) {
  const belgeler = {
    [`farms/${CIFTLIK}`]: { name: 'Ornek', ownerId: SAHIP, createdAt: serverTimestamp() },
    [`farms/${CIFTLIK}/members/${SAHIP}`]: uyelik(SAHIP, 'owner'),
    [`farms/${CIFTLIK}/members/${YONETICI}`]: uyelik(YONETICI, 'admin'),
    [`farms/${CIFTLIK}/members/${UYE}`]: uyelik(UYE, 'member'),
    [`farms/${CIFTLIK}/members/${GORUNTULEYICI}`]: uyelik(GORUNTULEYICI, 'viewer'),
    [`farms/${BASKA_CIFTLIK}`]: { name: 'Baska', ownerId: 'x', createdAt: serverTimestamp() },
    [`farms/${SAHIP}/animals/kisisel`]: { name: 'Kisisel alan kaydi' },
    'farmInvites/UYEKDU22': davet(),
    'farmInvites/YNTKDU22': davet({ role: 'admin' }),
  };
  for (const k of VERI_KOLEKSIYONLARI) belgeler[`farms/${CIFTLIK}/${k}/kayit`] = { name: 'Kayit' };
  await tohumla(ortam, belgeler);
}
