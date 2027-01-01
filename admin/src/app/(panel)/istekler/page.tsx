import { Baslik, sayi } from '@/components/ui';
import { requireSession } from '@/lib/auth';
import { katilmaIstekleriniGetir } from '@/lib/data';
import Liste from './Liste';

export const dynamic = 'force-dynamic';

export default async function IsteklerSayfasi() {
  const oturum = await requireSession();
  const istekler = await katilmaIstekleriniGetir();
  const bekleyen = istekler.filter((i) => i.durum === 'pending').length;

  return (
    <>
      <Baslik
        baslik="Katılma istekleri"
        alt={
          bekleyen > 0
            ? `${sayi(bekleyen)} istek onay bekliyor`
            : 'Onay bekleyen istek yok'
        }
      />
      <div className="p-4 sm:p-6 lg:p-8">
        <Liste istekler={istekler} islemYapabilir={oturum.role === 'super'} />
      </div>
    </>
  );
}
