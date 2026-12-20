import { Baslik } from '@/components/ui';
import { requireSession } from '@/lib/auth';
import { duyurulariGetir } from '@/lib/data';
import { Liste, Yayinla } from './Duyurular';

export const dynamic = 'force-dynamic';

export default async function DuyurularSayfasi() {
  const oturum = await requireSession();
  const duyurular = await duyurulariGetir();
  const super_ = oturum.role === 'super';

  return (
    <>
      <Baslik baslik="Duyurular" alt="Uygulama içinde tüm kullanıcılara görünür" />
      <div className="space-y-8 p-4 sm:p-6 lg:p-8">
        {super_ && (
          <section>
            <h2 className="mb-3 text-sm font-semibold text-slate-200">Yeni duyuru</h2>
            <Yayinla />
          </section>
        )}
        <section>
          <h2 className="mb-3 text-sm font-semibold text-slate-200">Yayındakiler</h2>
          <Liste duyurular={duyurular} silebilir={super_} />
        </section>
      </div>
    </>
  );
}
