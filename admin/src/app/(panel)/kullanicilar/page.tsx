import { Suspense } from 'react';
import { Baslik } from '@/components/ui';
import { requireSession } from '@/lib/auth';
import { kullanicilariGetir } from '@/lib/data';
import KullaniciTablosu from './KullaniciTablosu';

export const dynamic = 'force-dynamic';

export default async function KullanicilarSayfasi() {
  await requireSession();
  const kullanicilar = await kullanicilariGetir();

  return (
    <>
      <Baslik
        baslik="Kullanıcılar"
        alt="Firebase hesapları ve bağlı oldukları çiftlikler"
      />
      <div className="p-4 sm:p-6 lg:p-8">
        {/* useSearchParams istemci bileseninde; Suspense sinirini Next istiyor. */}
        <Suspense fallback={null}>
          <KullaniciTablosu kullanicilar={kullanicilar} />
        </Suspense>
      </div>
    </>
  );
}
