#!/usr/bin/env node
/**
 * Vercel'e girilecek ortam degiskenlerini hazirlar.
 *
 * serviceAccount.json'u okur, eksik sirlari uretir ve ekrana yazar.
 * Hicbir seyi dosyaya yazmaz; ciktiyi siz Vercel'e yapistirirsiniz.
 *
 *   node scripts/vercel-degiskenleri.mjs [panel-adresi]
 */
import { randomBytes } from 'node:crypto';
import { existsSync, readFileSync } from 'node:fs';
import { resolve } from 'node:path';

/** .env.local'deki bir degeri oku. Yoksa null. */
function yereldenOku(ad) {
  const yol = resolve('.env.local');
  if (!existsSync(yol)) return null;
  for (const satir of readFileSync(yol, 'utf8').split('\n')) {
    const [anahtar, ...kalan] = satir.split('=');
    if (anahtar?.trim() === ad) return kalan.join('=').trim() || null;
  }
  return null;
}

const anahtarYolu = resolve(process.argv[3] ?? '../serviceAccount.json');
const panelAdresi = process.argv[2] ?? 'https://PANEL-ADRESINIZ.vercel.app';

let sa;
try {
  sa = JSON.parse(readFileSync(anahtarYolu, 'utf8'));
} catch (e) {
  console.error(`serviceAccount.json okunamadı (${anahtarYolu}): ${e.message}`);
  process.exit(1);
}

const sir = () => randomBytes(32).toString('hex');

const satirlar = [
  ['FIREBASE_PROJECT_ID', sa.project_id],
  ['FIREBASE_CLIENT_EMAIL', sa.client_email],
  ['FIREBASE_PRIVATE_KEY', sa.private_key.replace(/\n/g, '\\n')],
  [
    'NEXT_PUBLIC_FIREBASE_API_KEY',
    process.env.NEXT_PUBLIC_FIREBASE_API_KEY ??
      yereldenOku('NEXT_PUBLIC_FIREBASE_API_KEY') ??
      '(Firebase konsolu > Proje ayarları > Web uygulaması)',
  ],
  ['NEXT_PUBLIC_FIREBASE_AUTH_DOMAIN', `${sa.project_id}.firebaseapp.com`],
  ['NEXT_PUBLIC_FIREBASE_PROJECT_ID', sa.project_id],
  ['NEXT_PUBLIC_PANEL_URL', panelAdresi],
  ['MAIL_FROM_NAME', 'Çiftlik Yönetim'],
  ['MAIL_FROM_EMAIL', 'yonetimciftlik@gmail.com'],
  ['BREVO_API_KEY', yereldenOku('BREVO_API_KEY') ?? '(Brevo > SMTP & API > API Keys)'],
  ['MAIL_OPTOUT_SECRET', sir()],
  ['CRON_SECRET', sir()],
  ['OTP_SECRET', sir()],
];

console.log('\n── Vercel ortam değişkenleri ───────────────────────────');
console.log('Proje > Settings > Environment Variables\n');
for (const [ad, deger] of satirlar) console.log(`${ad}=${deger}`);
console.log('\nNotlar:');
console.log('• FIREBASE_PRIVATE_KEY tek satır, \\n kaçışlarıyla. Vercel arayüzüne');
console.log('  yapıştırırken tırnak KOYMAYIN.');
console.log('• MAIL_OPTOUT_SECRET, CRON_SECRET ve OTP_SECRET burada üretildi; not alın,');
console.log('  bu betiği tekrar çalıştırırsanız farklı değerler üretir.');
console.log('• CRON_SECRET olmadan gece temizliği hiç çalışmaz (kasten).');
console.log('• OTP_SECRET olmadan uygulamadan kayıt olunamaz: /api/otp/* 503 döner.');
console.log('• NEXT_PUBLIC_PANEL_URL yanlışsa mail çıkış bağlantıları kırılır.\n');
