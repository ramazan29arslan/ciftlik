import { Baslik } from '@/components/ui';
import { requireSession } from '@/lib/auth';
import { mailKayitlariGetir } from '@/lib/data';
import Kayitlar from './Kayitlar';
import Yazac from './Yazac';

export const dynamic = 'force-dynamic';

export default async function MailSayfasi() {
  const oturum = await requireSession();
  const kayitlar = await mailKayitlariGetir();

  return (
    <>
      <Baslik baslik="Toplu mail" alt="Gönderim ve geçmiş; içerikler saklanır" />
      <div className="space-y-8 p-4 sm:p-6 lg:p-8">
        {oturum.role === 'super' ? (
          <section>
            <h2 className="mb-3 text-sm font-semibold text-slate-200">Yeni gönderim</h2>
            <Yazac />
          </section>
        ) : (
          <div className="kart p-4 text-sm text-slate-300">
            Toplu mail göndermek için süper yönetici yetkisi gerekiyor. Geçmiş gönderimleri
            görebilirsiniz.
          </div>
        )}

        <section>
          <h2 className="mb-3 text-sm font-semibold text-slate-200">Gönderilen mailler</h2>
          <Kayitlar kayitlar={kayitlar} />
        </section>
      </div>
    </>
  );
}
