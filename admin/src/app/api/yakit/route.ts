import { NextResponse } from 'next/server';
import { yakitFiyatlariniGuncelle } from '@/lib/yakit';

export const runtime = 'nodejs'; // Admin SDK Edge'de calismaz
export const dynamic = 'force-dynamic';
export const maxDuration = 60; // Hobby planinin tavani

/**
 * Gunluk yakit fiyati guncellemesi. vercel.json'daki cron cagiriyor.
 *
 * CRON_SECRET ile korunuyor: temizlik ucuyla ayni gerekce degil (burada
 * silinen bir sey yok) ama acik birakilirsa herkes kaynak siteye bizim
 * adimiza istek yaptirabilir.
 */
export async function GET(request: Request) {
  const gizli = process.env.CRON_SECRET;
  if (!gizli) {
    return NextResponse.json({ hata: 'Yapılandırma eksik' }, { status: 503 });
  }
  if (request.headers.get('authorization') !== `Bearer ${gizli}`) {
    return NextResponse.json({ hata: 'Yetkisiz' }, { status: 401 });
  }

  try {
    const sonuc = await yakitFiyatlariniGuncelle();
    // Yazilmadiysa da 200: cron basarisiz sayilmasin, sebep govdede.
    // Ayristirma bozulmasi beklenen bir durum, cokme degil.
    return NextResponse.json(sonuc);
  } catch (e) {
    console.error('Yakıt fiyatları güncellenemedi:', e);
    return NextResponse.json(
      { hata: 'Güncellenemedi', ayrinti: e instanceof Error ? e.message : String(e) },
      { status: 500 },
    );
  }
}
