import { NextResponse } from 'next/server';
import { suresiDolanlariTemizle } from '@/lib/temizlik';

export const runtime = 'nodejs'; // Admin SDK Edge'de calismaz
export const dynamic = 'force-dynamic';
// Silme isi uzun surebilir; varsayilan 10 sn yetmeyebilir.
// 60, Hobby planinin tavani. Daha yuksek bir deger plan sinirini asar.
// Veri buyuyup 60 sn yetmezse temizlik parca parca calismali (her
// kosuda en fazla N kayit), sureyi uzatmak degil.
export const maxDuration = 60;

/**
 * Saklama suresi dolmus hesap ve ciftlikleri kalici olarak siler.
 *
 * Vercel Cron her gece cagiriyor (vercel.json). Disaridan cagrilamasin
 * diye CRON_SECRET zorunlu: tanimli degilse istek hic islenmez, cunku
 * korumasiz birakilmis bir silme ucu, acik bir silme dugmesidir.
 */
export async function GET(request: Request) {
  const sir = process.env.CRON_SECRET;

  if (!sir) {
    console.error('CRON_SECRET tanımlı değil; temizlik çalıştırılmadı.');
    return NextResponse.json({ hata: 'Yapılandırma eksik' }, { status: 503 });
  }

  if (request.headers.get('authorization') !== `Bearer ${sir}`) {
    return NextResponse.json({ hata: 'Yetkisiz' }, { status: 401 });
  }

  try {
    const rapor = await suresiDolanlariTemizle();
    console.log('Temizlik:', JSON.stringify(rapor));
    return NextResponse.json({ tamam: true, ...rapor });
  } catch (e) {
    console.error('Temizlik başarısız:', e);
    return NextResponse.json({ hata: 'Temizlik başarısız' }, { status: 500 });
  }
}
