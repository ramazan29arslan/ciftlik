import Link from 'next/link';
import { Baslik, Bos, Rozet, sayi, tarih } from '@/components/ui';
import { requireSession } from '@/lib/auth';
import {
  kendiSilmeTalepleri,
  silinecekCiftlikler,
  silinenleriGetir,
  suresiDolmusAskilar,
} from '@/lib/data';
import { SILME_BEKLEME_GUNU } from '@/lib/sanctions';
import Satirlar from './Satirlar';

export const dynamic = 'force-dynamic';

export default async function SilinenlerSayfasi() {
  await requireSession();
  const [kayitlar, askilar, kendi, ciftlikler] = await Promise.all([
    silinenleriGetir(),
    suresiDolmusAskilar(),
    kendiSilmeTalepleri(),
    silinecekCiftlikler(),
  ]);

  return (
    <>
      <Baslik
        baslik="Silme kuyruğu"
        alt={`İşaretlenen kayıtlar ${SILME_BEKLEME_GUNU} gün saklanır`}
      />
      <div className="space-y-8 p-4 sm:p-6 lg:p-8">
        {askilar.length > 0 && (
          <div className="kart border-amber-400/30 bg-amber-400/15 p-4">
            <p className="text-sm font-medium text-amber-100">
              {sayi(askilar.length)} hesabın askı süresi doldu.
            </p>
            <p className="mt-1 text-sm text-amber-200/80">
              Askı kendiliğinden kalkmıyor. İlgili kullanıcıların sayfasından
              &quot;Yaptırımı kaldır&quot; demeniz gerekiyor.
            </p>
          </div>
        )}

        <section>
          <h2 className="mb-3 text-xs font-semibold uppercase tracking-[0.12em] text-slate-400">
            Yönetici işaretlemesi
          </h2>
          {kayitlar.length === 0 ? (
            <Bos mesaj="Panelden silinmek üzere işaretlenmiş hesap yok." />
          ) : (
            <Satirlar kayitlar={kayitlar} />
          )}
        </section>

        <section>
          <h2 className="mb-3 text-xs font-semibold uppercase tracking-[0.12em] text-slate-400">
            Kullanıcının kendi silme isteği
          </h2>
          <p className="mb-3 text-sm text-slate-400">
            Uygulamadan başlatıldı. Kullanıcı süre dolmadan tekrar giriş yaparsa hesabı ve
            hesabıyla kapanan çiftlikleri kendiliğinden geri gelir; giriş yapmazsa gece
            çalışan temizlik görevi kalıcı olarak siler.
          </p>
          {kendi.length === 0 ? (
            <Bos mesaj="Bekleyen kullanıcı isteği yok." />
          ) : (
            <div className="kart overflow-hidden">
              <div className="overflow-x-auto">
                <table className="tablo">
                  <thead>
                    <tr>
                      <th>Kullanıcı</th>
                      <th>İstek tarihi</th>
                      <th>Kalan</th>
                    </tr>
                  </thead>
                  <tbody>
                    {kendi.map((k) => (
                      <tr key={k.uid}>
                        <td>
                          <Link
                            href={`/kullanicilar/${k.uid}`}
                            className="block transition hover:text-marka-300"
                          >
                            <span className="font-medium text-slate-100">
                              {k.displayName ?? '(isimsiz)'}
                            </span>
                            <span className="block text-xs text-slate-500">
                              {k.email ?? '—'}
                            </span>
                          </Link>
                        </td>
                        <td className="whitespace-nowrap text-slate-400">
                          {tarih(k.deletedAt, true)}
                        </td>
                        <td>
                          <KalanRozet gun={k.kalanGun} />
                        </td>
                      </tr>
                    ))}
                  </tbody>
                </table>
              </div>
            </div>
          )}
        </section>

        <section>
          <h2 className="mb-3 text-xs font-semibold uppercase tracking-[0.12em] text-slate-400">
            Silinecek çiftlikler
          </h2>
          {ciftlikler.length === 0 ? (
            <Bos mesaj="Silme kuyruğunda çiftlik yok." />
          ) : (
            <div className="kart overflow-hidden">
              <div className="overflow-x-auto">
                <table className="tablo">
                  <thead>
                    <tr>
                      <th>Çiftlik</th>
                      <th>Sebep</th>
                      <th>Silinme tarihi</th>
                      <th>Kalan</th>
                    </tr>
                  </thead>
                  <tbody>
                    {ciftlikler.map((c) => (
                      <tr key={c.id}>
                        <td>
                          <Link
                            href={`/ciftlikler/${c.id}`}
                            className="font-medium text-slate-100 transition hover:text-marka-300"
                          >
                            {c.name}
                          </Link>
                        </td>
                        <td className="text-slate-300">
                          {c.deleteReason === 'ownerAccount'
                            ? 'Sahibi hesabını sildi'
                            : 'Sahibi çiftliği sildi'}
                        </td>
                        <td className="whitespace-nowrap text-slate-400">
                          {tarih(c.deletedAt, true)}
                        </td>
                        <td>
                          <KalanRozet gun={c.kalanGun} />
                        </td>
                      </tr>
                    ))}
                  </tbody>
                </table>
              </div>
            </div>
          )}
        </section>
      </div>
    </>
  );
}

function KalanRozet({ gun }: { gun: number }) {
  if (gun <= 0) return <Rozet renk="kirmizi">Süre doldu</Rozet>;
  if (gun <= 3) return <Rozet renk="sari">{gun} gün</Rozet>;
  return <Rozet renk="gri">{gun} gün</Rozet>;
}
