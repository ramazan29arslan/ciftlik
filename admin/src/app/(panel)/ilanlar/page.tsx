import { Baslik } from '@/components/ui';
import { requireSession } from '@/lib/auth';
import { ilanlariGetir } from '@/lib/data';
import IlanTablosu from './IlanTablosu';

export const dynamic = 'force-dynamic';

export default async function IlanlarSayfasi({
  searchParams,
}: {
  searchParams: Promise<{ satici?: string }>;
}) {
  await requireSession();
  const [ilanlar, { satici }] = await Promise.all([ilanlariGetir(), searchParams]);

  return (
    <>
      <Baslik baslik="İlanlar" alt="Pazar yerindeki tüm ilanlar" />
      <div className="p-8">
        <IlanTablosu ilanlar={ilanlar} satici={satici} />
      </div>
    </>
  );
}
