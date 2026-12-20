import { Baslik, sayi } from '@/components/ui';
import { requireSession } from '@/lib/auth';
import { sikayetleriGetir } from '@/lib/data';
import Liste from './Liste';

export const dynamic = 'force-dynamic';

export default async function SikayetlerSayfasi() {
  const oturum = await requireSession();
  const gruplar = await sikayetleriGetir();
  const bekleyen = gruplar.reduce((t, g) => t + g.bekleyen, 0);

  return (
    <>
      <Baslik
        baslik="Şikayetler"
        alt={
          bekleyen > 0
            ? `${sayi(bekleyen)} şikayet inceleme bekliyor`
            : 'Bekleyen şikayet yok'
        }
      />
      <div className="p-4 sm:p-6 lg:p-8">
        <Liste gruplar={gruplar} islemYapabilir={oturum.role === 'super'} />
      </div>
    </>
  );
}
