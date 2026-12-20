import { Baslik, Bos, sayi } from '@/components/ui';
import { requireSession } from '@/lib/auth';
import { silinenleriGetir, suresiDolmusAskilar } from '@/lib/data';
import { SILME_BEKLEME_GUNU } from '@/lib/sanctions';
import Satirlar from './Satirlar';

export const dynamic = 'force-dynamic';

export default async function SilinenlerSayfasi() {
  await requireSession();
  const [kayitlar, askilar] = await Promise.all([silinenleriGetir(), suresiDolmusAskilar()]);

  return (
    <>
      <Baslik
        baslik="Silme kuyruğu"
        alt={`İşaretlenen hesaplar ${SILME_BEKLEME_GUNU} gün geri alınabilir`}
      />
      <div className="space-y-6 p-4 sm:p-6 lg:p-8">
        {askilar.length > 0 && (
          <div className="kart border-amber-400/30 bg-amber-400/15 p-4">
            <p className="text-sm font-medium text-amber-900">
              {sayi(askilar.length)} hesabın askı süresi doldu.
            </p>
            <p className="mt-1 text-sm text-amber-200">
              Askı kendiliğinden kalkmıyor. İlgili kullanıcıların sayfasından
              &quot;Yaptırımı kaldır&quot; demeniz gerekiyor.
            </p>
          </div>
        )}

        {kayitlar.length === 0 ? (
          <Bos mesaj="Silinmek üzere işaretlenmiş hesap yok." />
        ) : (
          <Satirlar kayitlar={kayitlar} />
        )}
      </div>
    </>
  );
}
