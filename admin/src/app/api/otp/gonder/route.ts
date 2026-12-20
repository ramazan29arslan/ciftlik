import { NextResponse } from 'next/server';
import { otpGonder } from '@/lib/otp';

export const runtime = 'nodejs'; // Admin SDK Edge'de calismaz
export const dynamic = 'force-dynamic';

/**
 * Kayit dogrulama kodu ister. Uygulamadan cagriliyor, oturum yok.
 *
 * Oturumsuz ve acik bir uc: kime mail gidecegini isteyen belirliyor.
 * Tek savunma hiz sinirlari (otp.ts) — adres basina, adresler arasi
 * bekleme ve IP basina saatlik tavan. Bunlar olmasa uc, baskalarinin
 * adresine mail yagdirmak icin bedava bir boru olurdu.
 */
export async function POST(request: Request) {
  if (!process.env.OTP_SECRET || !process.env.BREVO_API_KEY) {
    return NextResponse.json({ hata: 'Yapılandırma eksik' }, { status: 503 });
  }

  let email: unknown;
  let ad: unknown;
  try {
    ({ email, ad } = await request.json());
  } catch {
    return NextResponse.json({ hata: 'Geçersiz istek' }, { status: 400 });
  }

  if (typeof email !== 'string' || !email.trim()) {
    return NextResponse.json({ hata: 'E-posta adresi gerekli.' }, { status: 400 });
  }
  if (typeof ad !== 'string' || ad.length > 100) {
    return NextResponse.json({ hata: 'Geçersiz ad.' }, { status: 400 });
  }

  // Vercel gercek istemci IP'sini bu basligin ilk ogesine koyuyor.
  const ip = (request.headers.get('x-forwarded-for') ?? '').split(',')[0].trim() || null;

  try {
    const sonuc = await otpGonder(email, ad, ip);
    if (!sonuc.ok) {
      // 429: istemci "biraz bekle" ile "adres hatali"yi ayirt edebilsin.
      const kod = sonuc.saniye !== undefined || sonuc.hata.includes('Çok fazla') ? 429 : 400;
      return NextResponse.json({ hata: sonuc.hata, saniye: sonuc.saniye }, { status: kod });
    }
    return NextResponse.json({ tamam: true });
  } catch (e) {
    // Ic ayrinti disari sizmasin; sunucu gunlugune dusuyor.
    console.error('OTP gönderilemedi:', e);
    return NextResponse.json({ hata: 'Kod gönderilemedi. Tekrar deneyin.' }, { status: 500 });
  }
}
