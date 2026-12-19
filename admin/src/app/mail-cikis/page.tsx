import { adminDb } from '@/lib/firebase-admin';
import { imzaGecerli } from '@/lib/mail';

export const dynamic = 'force-dynamic';

/**
 * Mail alt bilgisindeki cikis baglantisi buraya geliyor. Giris
 * gerektirmiyor — alici zaten uygulamaya girmeden tiklayabilmeli.
 * Baskasini listeden cikarmayi imza engelliyor.
 */
export default async function MailCikis({
  searchParams,
}: {
  searchParams: Promise<{ u?: string; t?: string }>;
}) {
  const { u, t } = await searchParams;

  let durum: 'tamam' | 'gecersiz' = 'gecersiz';

  if (u && t && imzaGecerli(u, t)) {
    await adminDb.collection('userProfiles').doc(u).set({ mailOptOut: true }, { merge: true });
    durum = 'tamam';
  }

  return (
    <main className="flex min-h-screen items-center justify-center bg-slate-50 px-4">
      <div className="kart max-w-md p-8 text-center">
        <div className="mb-4 text-4xl">{durum === 'tamam' ? '✓' : '⚠'}</div>
        <h1 className="text-lg font-semibold text-slate-900">
          {durum === 'tamam' ? 'Listeden çıkarıldınız' : 'Bağlantı geçersiz'}
        </h1>
        <p className="mt-2 text-sm text-slate-600">
          {durum === 'tamam'
            ? 'Bundan sonra duyuru e-postaları almayacaksınız. Hesabınızla ilgili zorunlu bildirimler (doğrulama kodu gibi) gönderilmeye devam eder.'
            : 'Bu bağlantı eksik ya da artık geçerli değil. E-postadaki bağlantının tamamını kopyaladığınızdan emin olun.'}
        </p>
      </div>
    </main>
  );
}
