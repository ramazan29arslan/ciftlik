import 'server-only';
import { createHmac, timingSafeEqual } from 'node:crypto';

/**
 * Brevo ile mail gonderimi — sunucu tarafinda.
 *
 * Uygulamada anahtar derlemeye gomuluydu (--dart-define), yani IPA'yi
 * acan herkes gorebiliyordu. Toplu gonderim buradan gidince anahtar
 * yalnizca Vercel ortam degiskeninde duruyor.
 */
const BREVO_URL = 'https://api.brevo.com/v3/smtp/email';
const GONDEREN = {
  name: process.env.MAIL_FROM_NAME ?? 'Çiftlik Yönetim',
  email: process.env.MAIL_FROM_EMAIL ?? 'yonetimciftlik@gmail.com',
};

/** Brevo tek cagrida bu kadar alici surumu kabul ediyor. */
const SURUM_SINIRI = 1000;

export interface Alici {
  uid: string;
  email: string;
  name: string;
}

export interface GonderimSonucu {
  gonderilen: number;
  basarisiz: { email: string; hata: string }[];
}

/**
 * Toplu gonderim.
 *
 * messageVersions kullaniliyor: tek "to" dizisine herkesi koymak
 * butun alicilarin birbirinin adresini gormesine yol acardi.
 * Her surumun kendi alicisi var, kimse digerini gormuyor.
 */
export async function topluMailGonder(
  konu: string,
  html: string,
  alicilar: Alici[],
): Promise<GonderimSonucu> {
  const anahtar = process.env.BREVO_API_KEY;
  if (!anahtar) throw new Error('BREVO_API_KEY tanımlı değil.');
  if (alicilar.length === 0) return { gonderilen: 0, basarisiz: [] };

  const basarisiz: GonderimSonucu['basarisiz'] = [];
  let gonderilen = 0;

  for (let i = 0; i < alicilar.length; i += SURUM_SINIRI) {
    const dilim = alicilar.slice(i, i + SURUM_SINIRI);

    const yanit = await fetch(BREVO_URL, {
      method: 'POST',
      headers: { 'api-key': anahtar, 'Content-Type': 'application/json' },
      body: JSON.stringify({
        sender: GONDEREN,
        subject: konu,
        htmlContent: html,
        // Her surum kendi cikis baglantisini tasiyor: imza aliciya
        // ozel oldugu icin sablona sabit bir URL gomulemez.
        messageVersions: dilim.map((a) => ({
          to: [{ email: a.email, name: a.name || a.email }],
          params: { cikis: cikisBaglantisi(a.uid) },
        })),
      }),
    });

    if (yanit.ok) {
      gonderilen += dilim.length;
    } else {
      const govde = await yanit.text().catch(() => '');
      const hata = `HTTP ${yanit.status}: ${govde.slice(0, 200)}`;
      dilim.forEach((a) => basarisiz.push({ email: a.email, hata }));
    }
  }

  return { gonderilen, basarisiz };
}

/**
 * Tek aliciya islemsel mail — dogrulama kodu gibi.
 *
 * topluMailGonder'den ayri: burada listeden cikma baglantisi YOK.
 * Dogrulama kodu pazarlama maili degil, kullanicinin kendi istedigi
 * bir islem; listeden cikmis olmasi kodu almasini engellememeli.
 */
export async function tekMailGonder(girdi: {
  email: string;
  ad: string;
  konu: string;
  html: string;
}): Promise<void> {
  const anahtar = process.env.BREVO_API_KEY;
  if (!anahtar) throw new Error('BREVO_API_KEY tanımlı değil.');

  const yanit = await fetch(BREVO_URL, {
    method: 'POST',
    headers: { 'api-key': anahtar, 'Content-Type': 'application/json' },
    body: JSON.stringify({
      sender: GONDEREN,
      to: [{ email: girdi.email, name: girdi.ad || girdi.email }],
      subject: girdi.konu,
      htmlContent: girdi.html,
    }),
  });

  if (!yanit.ok) {
    const govde = await yanit.text().catch(() => '');
    throw new Error(`E-posta gönderilemedi (HTTP ${yanit.status}): ${govde.slice(0, 200)}`);
  }
}

/* ── Listeden cikma ─────────────────────────────────────── */

/**
 * Cikis baglantisi icin imza. Kullanici kimligi acikta gidiyor ama
 * imzasiz bir baglantiyla baskasini listeden cikaramazsiniz.
 */
function imza(uid: string): string {
  const gizli = process.env.MAIL_OPTOUT_SECRET;
  if (!gizli) throw new Error('MAIL_OPTOUT_SECRET tanımlı değil.');
  return createHmac('sha256', gizli).update(uid).digest('hex');
}

export function cikisBaglantisi(uid: string): string {
  const taban = process.env.NEXT_PUBLIC_PANEL_URL ?? '';
  return `${taban}/mail-cikis?u=${encodeURIComponent(uid)}&t=${imza(uid)}`;
}

export function imzaGecerli(uid: string, token: string): boolean {
  try {
    const beklenen = Buffer.from(imza(uid));
    const gelen = Buffer.from(token);
    return beklenen.length === gelen.length && timingSafeEqual(beklenen, gelen);
  } catch {
    return false;
  }
}

/* ── Sablon ─────────────────────────────────────────────── */

/**
 * Govdeyi uygulamanin kimligiyle sarmalar ve alt bilgiye cikis
 * baglantisini koyar.
 *
 * Ticari ileti gonderiyorsaniz Turkiye'de IYS kaydi ve cikis
 * baglantisi zorunlu. Hizmet bildirimi icin gerekmiyor. Ikisinin
 * sinirini hukukcunuza sorun; bu baglanti her iki halde de zararsiz.
 */
export function mailSablonu(baslik: string, govdeHtml: string, cikisVar = false): string {
  return `<!DOCTYPE html>
<html lang="tr"><body style="margin:0;padding:20px;background:#f5f5f5;font-family:Arial,Helvetica,sans-serif;">
  <div style="max-width:560px;margin:0 auto;background:#fff;border-radius:16px;overflow:hidden;box-shadow:0 2px 8px rgba(0,0,0,.08);">
    <div style="background:#2E7D32;padding:24px;text-align:center;">
      <h2 style="color:#fff;margin:0;font-size:20px;">🚜 Çiftlik Yönetim</h2>
    </div>
    <div style="padding:28px;color:#333;font-size:15px;line-height:1.65;">
      <h3 style="margin:0 0 14px;font-size:17px;color:#1B5E20;">${kacis(baslik)}</h3>
      ${govdeHtml}
    </div>
    <div style="padding:16px 28px;background:#fafafa;border-top:1px solid #eee;color:#888;font-size:12px;line-height:1.6;">
      Bu e-posta Çiftlik Yönetim uygulaması tarafından gönderildi.
      ${cikisVar ? '<br><a href="{{params.cikis}}" style="color:#888;">Bu listeden çıkmak için tıklayın</a>' : ''}
    </div>
  </div>
</body></html>`;
}

/** Konu ve baslik gibi duz metin alanlari icin. */
export function kacis(s: string): string {
  return s
    .replace(/&/g, '&amp;')
    .replace(/</g, '&lt;')
    .replace(/>/g, '&gt;')
    .replace(/"/g, '&quot;');
}

/**
 * Yoneticinin yazdigi duz metni HTML'e cevirir.
 *
 * Kacis sart: yonetici metnine HTML gomebilseydi gonderilen mail
 * uzerinden baskalarina istedigi icerigi gosterebilirdi.
 */
export function metinHtml(metin: string): string {
  return metin
    .split(/\n{2,}/)
    .map((p) => `<p style="margin:0 0 12px;">${kacis(p).replace(/\n/g, '<br>')}</p>`)
    .join('');
}
