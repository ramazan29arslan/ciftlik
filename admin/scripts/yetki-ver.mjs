#!/usr/bin/env node
/**
 * Panel yetkisi verir ya da alir.
 *
 * Yetki Firebase custom claim'inde tutuluyor, Firestore'da degil:
 * kullanici kendi profiline yazabildigi icin oradaki bir bayrak yetki
 * icin guvenilir degil. Claim'i yalnizca Admin SDK yazabilir, yani
 * yalnizca bu betik ya da sunucu.
 *
 * Kullanim:
 *   node scripts/yetki-ver.mjs ornek@eposta.com super
 *   node scripts/yetki-ver.mjs ornek@eposta.com support
 *   node scripts/yetki-ver.mjs ornek@eposta.com yok
 *
 * Servis hesabi anahtari: GOOGLE_APPLICATION_CREDENTIALS ya da
 * varsayilan olarak ../serviceAccount.json
 */
import { readFileSync } from 'node:fs';
import { dirname, resolve } from 'node:path';
import { fileURLToPath } from 'node:url';
import { cert, initializeApp } from 'firebase-admin/app';
import { getAuth } from 'firebase-admin/auth';

const [eposta, rol] = process.argv.slice(2);

if (!eposta || !['super', 'support', 'yok'].includes(rol ?? '')) {
  console.error('Kullanim: node scripts/yetki-ver.mjs <eposta> <super|support|yok>');
  process.exit(1);
}

const burasi = dirname(fileURLToPath(import.meta.url));
const anahtarYolu =
  process.env.GOOGLE_APPLICATION_CREDENTIALS ?? resolve(burasi, '../../serviceAccount.json');

let anahtar;
try {
  anahtar = JSON.parse(readFileSync(anahtarYolu, 'utf8'));
} catch {
  console.error(`Servis hesabi anahtari okunamadi: ${anahtarYolu}`);
  console.error('GOOGLE_APPLICATION_CREDENTIALS ile baska bir yol verebilirsiniz.');
  process.exit(1);
}

initializeApp({ credential: cert(anahtar), projectId: anahtar.project_id });
const auth = getAuth();

const kullanici = await auth.getUserByEmail(eposta).catch(() => null);
if (!kullanici) {
  console.error(`Boyle bir kullanici yok: ${eposta}`);
  console.error('Once uygulamadan ya da Firebase konsolundan hesabi olusturun.');
  process.exit(1);
}

// Mevcut claim'leri koru, sadece adminRole'u degistir.
const oncekiler = kullanici.customClaims ?? {};
const yeni = { ...oncekiler };
if (rol === 'yok') delete yeni.adminRole;
else yeni.adminRole = rol;

await auth.setCustomUserClaims(kullanici.uid, yeni);

// Acik oturumlari dusur: yetkisi alinan biri eski token'iyla icerde kalmasin.
await auth.revokeRefreshTokens(kullanici.uid);

console.log(
  rol === 'yok'
    ? `${eposta} artik panele giremez.`
    : `${eposta} icin panel yetkisi: ${rol}`,
);
console.log('Acik oturumlar dusuruldu, yeniden giris gerekiyor.');
