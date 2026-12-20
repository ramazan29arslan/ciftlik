import { NextResponse } from 'next/server';
import { otpDogrula } from '@/lib/otp';

export const runtime = 'nodejs'; // Admin SDK Edge'de calismaz
export const dynamic = 'force-dynamic';

/**
 * Kullanicinin yazdigi kodu dogrular.
 *
 * Karsilastirma sunucuda: istemci kodu hic gormuyor, yalnizca
 * evet/hayir aliyor. Yanlis denemeler otp.ts'te sayiliyor, besinciden
 * sonra kod yaniyor — alti haneyi tek tek denemek bu yuzden ise yaramaz.
 */
export async function POST(request: Request) {
  if (!process.env.OTP_SECRET) {
    return NextResponse.json({ hata: 'Yapılandırma eksik' }, { status: 503 });
  }

  let email: unknown;
  let kod: unknown;
  try {
    ({ email, kod } = await request.json());
  } catch {
    return NextResponse.json({ hata: 'Geçersiz istek' }, { status: 400 });
  }

  if (typeof email !== 'string' || !email.trim()) {
    return NextResponse.json({ hata: 'E-posta adresi gerekli.' }, { status: 400 });
  }
  if (typeof kod !== 'string') {
    return NextResponse.json({ hata: 'Kod gerekli.' }, { status: 400 });
  }

  try {
    const sonuc = await otpDogrula(email, kod);
    if (!sonuc.ok) {
      return NextResponse.json({ hata: sonuc.hata }, { status: 400 });
    }
    return NextResponse.json({ tamam: true });
  } catch (e) {
    console.error('OTP doğrulanamadı:', e);
    return NextResponse.json({ hata: 'Doğrulanamadı. Tekrar deneyin.' }, { status: 500 });
  }
}
