#!/usr/bin/env node
/**
 * Uyelik ve davet denetimi. YALNIZCA OKUR, hicbir sey yazmaz ve silmez.
 *
 * Eski guvenlik kurallari giris yapan herkesin kendini bir ciftlige sahip
 * olarak eklemesine ve davet kodu uretmesine izin veriyordu. Yeni kurallar
 * bunu engelliyor ama onceden eklenmis kayitlari gecersiz kilmiyor. Bu
 * betik o kayitlari bulup listeler; ne yapilacagina siz karar verirsiniz.
 *
 * Kullanim (admin/ klasorunde):
 *   node scripts/uyelik-denetimi.mjs
 *
 * Servis hesabi anahtari: GOOGLE_APPLICATION_CREDENTIALS ya da
 * varsayilan olarak ../serviceAccount.json
 */
import { readFileSync } from 'node:fs';
import { dirname, resolve } from 'node:path';
import { fileURLToPath } from 'node:url';
import { cert, initializeApp } from 'firebase-admin/app';
import { getFirestore } from 'firebase-admin/firestore';

const ROLLER = ['owner', 'admin', 'member', 'viewer'];
/** Uygulama davetleri 7 gun gecerli uretiyor. */
const DAVET_OMRU_MS = 7 * 864e5;
/** Kurulan ciftliklerin kimligi; kisisel alanlar uid (28 karakter) tasiyor. */
const ciftlikKimligi = (id) => /^[A-Za-z0-9]{20}$/.test(id);

function baslat() {
  // Emulatorde denerken anahtar gerekmiyor.
  if (process.env.FIRESTORE_EMULATOR_HOST) {
    initializeApp({ projectId: process.env.GCLOUD_PROJECT ?? 'demo-ciftlik' });
    return;
  }
  const burasi = dirname(fileURLToPath(import.meta.url));
  const yol =
    process.env.GOOGLE_APPLICATION_CREDENTIALS ?? resolve(burasi, '../../serviceAccount.json');
  let anahtar;
  try {
    anahtar = JSON.parse(readFileSync(yol, 'utf8'));
  } catch {
    console.error(`Servis hesabı anahtarı okunamadı: ${yol}`);
    console.error('GOOGLE_APPLICATION_CREDENTIALS ile başka bir yol verebilirsiniz.');
    process.exit(1);
  }
  initializeApp({ credential: cert(anahtar), projectId: anahtar.project_id });
}

baslat();
const db = getFirestore();

// listDocuments, belgesi olmayip alt koleksiyonu duran kimlikleri de verir:
// kisisel alanlar ve belgesi silinmis eski ciftlikler ancak boyle gorunuyor.
const [kimlikler, ciftlikSnap, uyeSnap, davetSnap] = await Promise.all([
  db.collection('farms').listDocuments(),
  db.collection('farms').get(),
  db.collectionGroup('members').get(),
  db.collection('farmInvites').get(),
]);

const ciftlikler = new Map(ciftlikSnap.docs.map((d) => [d.id, d.data()]));
const uyeler = new Map();
for (const d of uyeSnap.docs) {
  const farmId = d.ref.parent.parent?.id;
  if (!farmId) continue;
  if (!uyeler.has(farmId)) uyeler.set(farmId, new Map());
  uyeler.get(farmId).set(d.id, d.data());
}

const yonetici = (farmId, uid) =>
  ciftlikler.get(farmId)?.ownerId === uid ||
  ['owner', 'admin'].includes(uyeler.get(farmId)?.get(uid)?.role);
const ciftlikAdi = (id) => `"${ciftlikler.get(id)?.name ?? 'belgesi yok'}" (${id})`;
const kisi = (uid, u) => `${u?.displayName ?? 'adsız'} <${u?.email ?? 'e-posta yok'}> uid=${uid}`;

const bulgular = {
  'Sahte sahip: rolü sahip ama çiftliğin sahibi değil': [],
  'Başkasının kişisel alanına açılmış çiftlik ya da üyelik': [],
  'Şüpheli etkin davet kodu': [],
  'Kontrol edin: ekleyen kişi şu an çiftliğin yöneticisi değil': [],
  'Kontrol edin: geçersiz rol ya da sahibin üyelik kaydı eksik': [],
  'Belgesi silinmiş ama verisi duran çiftlik': [],
};
const [SAHTE, KISISEL, DAVET, EKLEYEN, ROL, YETIM] = Object.keys(bulgular);

for (const { id } of kimlikler) {
  const c = ciftlikler.get(id);
  const liste = uyeler.get(id) ?? new Map();

  if (!ciftlikKimligi(id)) {
    if (c && c.ownerId !== id) bulgular[KISISEL].push(`${ciftlikAdi(id)}, sahibi uid=${c.ownerId}`);
    for (const [uid, u] of liste) {
      if (uid !== id) bulgular[KISISEL].push(`farms/${id} altında üye: ${kisi(uid, u)}`);
    }
    continue;
  }
  if (!c) {
    bulgular[YETIM].push(`${id}, ${liste.size} üyelik kaydı`);
    continue;
  }

  for (const [uid, u] of liste) {
    const rol = u.role ?? 'member';
    const satir = `${ciftlikAdi(id)}: ${kisi(uid, u)}`;
    if (rol === 'owner' && uid !== c.ownerId) bulgular[SAHTE].push(satir);
    else if (!ROLLER.includes(rol)) bulgular[ROL].push(`${satir}, rol=${rol}`);
    else if (uid !== c.ownerId && u.addedBy !== 'superAdmin'
        && (u.addedBy === uid || !yonetici(id, u.addedBy))) {
      bulgular[EKLEYEN].push(`${satir}, rol=${rol}, ekleyen=${u.addedBy ?? 'yok'}`);
    }
  }
  if (liste.get(c.ownerId)?.role !== 'owner') {
    bulgular[ROL].push(`${ciftlikAdi(id)}: sahibin (uid=${c.ownerId}) sahip üyeliği yok`);
  }
}

const simdi = Date.now();
for (const d of davetSnap.docs) {
  const v = d.data();
  const bitis = v.expiresAt?.toMillis?.() ?? null;
  const etkin =
    v.status === 'active' &&
    (bitis === null || bitis > simdi) &&
    (v.maxUses == null || (v.usedCount ?? 0) < v.maxUses);
  if (!etkin) continue;

  const sebepler = [];
  const c = ciftlikler.get(v.farmId);
  if (!c) sebepler.push('çiftlik yok');
  else if (c.deletedAt) sebepler.push('çiftlik silme kuyruğunda');
  if (c && !yonetici(v.farmId, v.createdBy)) sebepler.push('üreten kişi yönetici değil');
  if (!['admin', 'member', 'viewer'].includes(v.role)) sebepler.push(`geçersiz rol: ${v.role}`);
  if (v.maxUses == null) sebepler.push('kullanım sınırı yok');
  const uretim = v.createdAt?.toMillis?.() ?? simdi;
  // Bir saatlik pay: uretim sunucu, bitis cihaz saatiyle yaziliyor.
  if (bitis === null || bitis - uretim > DAVET_OMRU_MS + 36e5) sebepler.push('süresi 7 günden uzun');

  if (sebepler.length > 0) {
    bulgular[DAVET].push(
      `${d.id} -> ${ciftlikAdi(v.farmId)}, rol=${v.role}, üreten=${v.createdBy}: ${sebepler.join(', ')}`,
    );
  }
}

console.log(
  `Okundu: ${ciftlikler.size} çiftlik, ${uyeSnap.size} üyelik, ${davetSnap.size} davet kodu.\n`,
);
let toplam = 0;
for (const [baslik, satirlar] of Object.entries(bulgular)) {
  if (satirlar.length === 0) continue;
  toplam += satirlar.length;
  console.log(`## ${baslik} (${satirlar.length})`);
  for (const s of satirlar) console.log(`- ${s}`);
  console.log('');
}
console.log(
  toplam === 0
    ? 'Şüpheli kayıt bulunmadı.'
    : `${toplam} kayıt listelendi. Hiçbir şey değiştirilmedi.`,
);
