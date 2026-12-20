import { Suspense } from 'react';
import { Baslik, sayi } from '@/components/ui';
import { requireSession } from '@/lib/auth';
import { ciftlikleriGetir } from '@/lib/data';
import CiftlikTablosu from './CiftlikTablosu';

export const dynamic = 'force-dynamic';

export default async function CiftliklerSayfasi() {
  await requireSession();
  const ciftlikler = await ciftlikleriGetir();

  return (
    <>
      <Baslik baslik="Çiftlikler" alt={`${sayi(ciftlikler.length)} kayıtlı çiftlik`} />
      <div className="p-4 sm:p-6 lg:p-8">
        {/* useSearchParams istemci bileseninde; Suspense sinirini Next istiyor. */}
        <Suspense fallback={null}>
          <CiftlikTablosu ciftlikler={ciftlikler} />
        </Suspense>
      </div>
    </>
  );
}
