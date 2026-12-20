import { Baslik, sayi } from '@/components/ui';
import { requireSession } from '@/lib/auth';
import { destekGetir } from '@/lib/data';
import Liste from './Liste';

export const dynamic = 'force-dynamic';

export default async function DestekSayfasi() {
  await requireSession();
  const kayitlar = await destekGetir();
  const bekleyen = kayitlar.filter((k) => k.status === 'pending').length;

  return (
    <>
      <Baslik
        baslik="Destek"
        alt={
          bekleyen > 0
            ? `${sayi(bekleyen)} mesaj cevap bekliyor`
            : 'Tüm mesajlar cevaplanmış'
        }
      />
      <div className="p-4 sm:p-6 lg:p-8">
        <Liste kayitlar={kayitlar} />
      </div>
    </>
  );
}
