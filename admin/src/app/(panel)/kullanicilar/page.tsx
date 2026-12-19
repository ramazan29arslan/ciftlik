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
      <div className="p-8">
        <KullaniciTablosu kullanicilar={kullanicilar} />
      </div>
    </>
  );
}
