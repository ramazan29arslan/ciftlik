import 'server-only';
import { createHmac, randomInt, timingSafeEqual } from 'node:crypto';
import { FieldValue, Timestamp } from 'firebase-admin/firestore';
import { adminDb } from './firebase-admin';
import { kacis, tekMailGonder } from './mail';

/**
 * Kayit dogrulama kodu — uretimi, gonderimi ve dogrulamasi sunucuda.
 *
 * Onceden kod telefonda uretiliyor, bellekte tutuluyor ve yine telefonda
 * karsilastiriliyordu. Yani dogrulama bir guvenlik denetimi degil, bir
 * nezaket adimiydi: kodu bilen taraf ile kontrol eden taraf ayniydi.
 * Brevo anahtari da derlemeye gomuluydu, IPA'yi acan herkes gorebiliyordu.
 *
 * Simdi kod burada uretiliyor, ozeti saklaniyor ve karsilastirma burada
 * yapiliyor. Istemci kodu hic gormuyor; yalnizca kullanicinin yazdigini
 * gonderip evet/hayir aliyor.
 */

/** Kod bu kadar dakika gecerli. Mail metninde de bu yaziyor. */
export const GECERLILIK_DK = 10;

/** Bir kod icin en fazla bu kadar yanlis deneme; sonra kod yanar. */
const EN_FAZLA_DENEME = 5;

/** Ayni adrese pencere basina en fazla bu kadar kod. */
const PENCERE_GONDERIM = 3;
const PENCERE_DK = 15;

/** Iki gonderim arasinda en az bu kadar saniye. */
const BEKLEME_SN = 60;

/** Ayni IP'den saatte en fazla bu kadar kod. Acik uc, spam borusu olmasin. */
const IP_SAATLIK = 20;

const KOLEKSIYON = 'otpKodlari';
const IP_KOLEKSIYON = 'otpIpSayaclari';

export type OtpSonuc = { ok: true } | { ok: false; hata: string; saniye?: number };

/** Adresi hem anahtar hem karsilastirma icin tek bicime indirger. */
function normalize(email: string): string {
  return email.trim().toLowerCase();
}

/**
 * Belge kimligi adresin ozeti — ham adres kimlik olarak kullanilsa
 * Firestore'un kabul etmedigi karakterler sorun cikarir, ayrica kimlikler
 * log'larda daha az yer eder.
 */
function anahtar(email: string): string {
  return createHmac('sha256', gizli()).update('id:' + normalize(email)).digest('hex');
}

function gizli(): string {
  const g = process.env.OTP_SECRET;
  if (!g) throw new Error('OTP_SECRET tanımlı değil.');
  return g;
}

/**
 * Kodun kendisi degil ozeti saklaniyor. Altı hane 10^6 ihtimal demek,
 * duz SHA-256 olsa veritabanini okuyan biri hepsini saniyede dener;
 * sunucuda duran gizli anahtarla HMAC bunu kapatiyor.
 */
function ozet(email: string, kod: string): string {
  return createHmac('sha256', gizli()).update(normalize(email) + ':' + kod).digest('hex');
}

function esit(a: string, b: string): boolean {
  const x = Buffer.from(a, 'hex');
  const y = Buffer.from(b, 'hex');
  if (x.length !== y.length) return false;
  return timingSafeEqual(x, y);
}

function kodUret(): string {
  // randomInt kriptografik; Math.random kod uretimi icin kullanilmaz.
  return randomInt(100000, 1000000).toString();
}

/** Saatlik IP siniri. Adres bazli sinir asilmasin diye ayri sayac. */
async function ipSayaciniArtir(ip: string | null): Promise<boolean> {
  if (!ip) return true;
  const ref = adminDb.collection(IP_KOLEKSIYON).doc(createHmac('sha256', gizli()).update(ip).digest('hex'));
  const simdi = Date.now();

  return adminDb.runTransaction(async (islem) => {
    const anlik = await islem.get(ref);
    const d = anlik.data();
    const basi = d?.pencereBasi instanceof Timestamp ? d.pencereBasi.toMillis() : 0;
    const taze = simdi - basi < 60 * 60 * 1000;
    const sayi = taze ? ((d?.sayi as number | undefined) ?? 0) : 0;

    if (taze && sayi >= IP_SAATLIK) return false;

    islem.set(ref, {
      sayi: sayi + 1,
      pencereBasi: taze ? d!.pencereBasi : Timestamp.fromMillis(simdi),
      sonIstek: FieldValue.serverTimestamp(),
    });
    return true;
  });
}

/**
 * Kod uretir, saklar ve yollar.
 *
 * Donen deger kodu icermez — cagiran katman da gormesin diye.
 */
export async function otpGonder(
  email: string,
  ad: string,
  ip: string | null,
): Promise<OtpSonuc> {
  const adres = normalize(email);
  if (!/^[^\s@]+@[^\s@]+\.[^\s@]+$/.test(adres)) {
    return { ok: false, hata: 'Geçerli bir e-posta adresi girin.' };
  }

  const ref = adminDb.collection(KOLEKSIYON).doc(anahtar(adres));
  const simdi = Date.now();

  // Sinir denetimi ve sayac artisi tek islemde: ayni anda gelen iki istek
  // ikisi de "bir tane daha olur" deyip siniri asmasin.
  const izin = await adminDb.runTransaction<OtpSonuc>(async (islem) => {
    const anlik = await islem.get(ref);
    const d = anlik.data();

    const sonMs = d?.sonGonderim instanceof Timestamp ? d.sonGonderim.toMillis() : 0;
    const gecen = (simdi - sonMs) / 1000;
    if (sonMs && gecen < BEKLEME_SN) {
      return { ok: false, hata: 'Yeni kod istemek için biraz bekleyin.', saniye: Math.ceil(BEKLEME_SN - gecen) };
    }

    const pencereBasiMs = d?.pencereBasi instanceof Timestamp ? d.pencereBasi.toMillis() : 0;
    const pencereTaze = simdi - pencereBasiMs < PENCERE_DK * 60 * 1000;
    const pencereSayi = pencereTaze ? ((d?.pencereSayi as number | undefined) ?? 0) : 0;
    if (pencereTaze && pencereSayi >= PENCERE_GONDERIM) {
      return { ok: false, hata: `Çok fazla kod istendi. ${PENCERE_DK} dakika sonra tekrar deneyin.` };
    }

    islem.set(
      ref,
      {
        email: adres,
        pencereSayi: pencereSayi + 1,
        pencereBasi: pencereTaze ? d!.pencereBasi : Timestamp.fromMillis(simdi),
        sonGonderim: Timestamp.fromMillis(simdi),
      },
      { merge: true },
    );
    return { ok: true };
  });

  if (!izin.ok) return izin;

  if (!(await ipSayaciniArtir(ip))) {
    return { ok: false, hata: 'Çok fazla istek. Daha sonra tekrar deneyin.' };
  }

  const kod = kodUret();

  // Kod once saklanir, sonra yollanir. Tersi olsa mail gidip kayit
  // yazilamadiginda kullanici elindeki gecerli kodu doğrulatamazdi.
  await ref.set(
    {
      ozet: ozet(adres, kod),
      sonGecerlilik: Timestamp.fromMillis(simdi + GECERLILIK_DK * 60 * 1000),
      deneme: 0,
      olusturuldu: FieldValue.serverTimestamp(),
    },
    { merge: true },
  );

  try {
    await tekMailGonder({
      email: adres,
      ad: ad.trim() || 'Değerli kullanıcımız',
      konu: 'Kayıt Doğrulama Kodunuz',
      html: kodMaili(ad.trim() || 'Değerli kullanıcımız', kod),
    });
  } catch (e) {
    // Gonderim patladiysa bekleme cezasi kalksin: kullanicinin suclu
    // oldugu bir sey yok, hemen tekrar deneyebilmeli. Pencere sayaci
    // duruyor — Brevo bozukken uc yine de dovulemesin.
    await ref.set({ sonGonderim: FieldValue.delete() }, { merge: true });
    return { ok: false, hata: e instanceof Error ? e.message : 'E-posta gönderilemedi.' };
  }

  // Panelde gorunsun diye kayit. Kodun kendisi ve kodu iceren html
  // BILEREK yazilmiyor: panele erisen biri aktif kodlari okuyup
  // baskasinin kaydini tamamlayabilirdi.
  await adminDb.collection('mailLogs').add({
    tur: 'otp',
    konu: 'Kayıt Doğrulama Kodunuz',
    metin: 'Kayıt doğrulama kodu gönderildi. Kod güvenlik gereği kaydedilmiyor.',
    hedef: 'otp',
    hedefAdi: 'Doğrulama kodu',
    aliciSayisi: 1,
    gonderilen: 1,
    basarisizSayisi: 0,
    basarisiz: [],
    alicilar: [{ uid: null, email: adres }],
    gonderenUid: null,
    gonderenEmail: null,
    gonderildi: FieldValue.serverTimestamp(),
  });

  return { ok: true };
}

/** Kullanicinin yazdigi kodu dogrular. Dogruysa kod tuketilir. */
export async function otpDogrula(email: string, kod: string): Promise<OtpSonuc> {
  const adres = normalize(email);
  const girilen = kod.trim();
  if (!/^\d{6}$/.test(girilen)) {
    return { ok: false, hata: 'Kod 6 haneli olmalı.' };
  }

  const ref = adminDb.collection(KOLEKSIYON).doc(anahtar(adres));

  return adminDb.runTransaction<OtpSonuc>(async (islem) => {
    const anlik = await islem.get(ref);
    const d = anlik.data();

    if (!d?.ozet) return { ok: false, hata: 'Önce kod isteyin.' };

    const bitis = d.sonGecerlilik instanceof Timestamp ? d.sonGecerlilik.toMillis() : 0;
    if (Date.now() > bitis) {
      return { ok: false, hata: 'Kod süresi doldu. Yeni kod isteyin.' };
    }

    const deneme = (d.deneme as number | undefined) ?? 0;
    if (deneme >= EN_FAZLA_DENEME) {
      return { ok: false, hata: 'Çok fazla yanlış deneme. Yeni kod isteyin.' };
    }

    if (!esit(d.ozet as string, ozet(adres, girilen))) {
      islem.update(ref, { deneme: deneme + 1 });
      const kalan = EN_FAZLA_DENEME - deneme - 1;
      return {
        ok: false,
        hata: kalan > 0 ? `Hatalı kod. ${kalan} deneme hakkınız kaldı.` : 'Hatalı kod. Yeni kod isteyin.',
      };
    }

    // Tek kullanimlik: dogrulanan kod hemen silinir, tekrar kullanilamaz.
    islem.update(ref, {
      ozet: FieldValue.delete(),
      sonGecerlilik: FieldValue.delete(),
      deneme: 0,
      dogrulandi: FieldValue.serverTimestamp(),
    });
    return { ok: true };
  });
}

function kodMaili(ad: string, kod: string): string {
  return `<!DOCTYPE html>
<html>
<body style="font-family:Arial,sans-serif;background:#f5f5f5;margin:0;padding:20px;">
  <div style="max-width:420px;margin:0 auto;background:#fff;border-radius:16px;overflow:hidden;box-shadow:0 2px 8px rgba(0,0,0,.08);">
    <div style="background:#2E7D32;padding:24px;text-align:center;">
      <h2 style="color:#fff;margin:0;font-size:22px;">🌾 Çiftlik Yönetim</h2>
    </div>
    <div style="padding:32px 28px;">
      <p style="margin:0 0 8px;color:#333;font-size:15px;">Merhaba <strong>${kacis(ad)}</strong>,</p>
      <p style="color:#555;font-size:14px;line-height:1.6;">
        Hesabınızı doğrulamak için aşağıdaki 6 haneli kodu girin.
      </p>
      <div style="background:#E8F5E9;border-radius:12px;padding:28px;text-align:center;margin:24px 0;">
        <span style="font-size:42px;font-weight:700;letter-spacing:10px;color:#1B5E20;font-family:monospace;">${kod}</span>
      </div>
      <p style="color:#888;font-size:12px;margin:0;">
        ⏱ Bu kod <strong>${GECERLILIK_DK} dakika</strong> geçerlidir.<br>
        🔒 Kodu kimseyle paylaşmayın.
      </p>
    </div>
  </div>
</body>
</html>`;
}

