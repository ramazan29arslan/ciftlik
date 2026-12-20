import Link from 'next/link';
import { notFound } from 'next/navigation';
import { Baslik, GeriLink, Rozet, Satir, sayi, tarih } from '@/components/ui';
import { requireSession } from '@/lib/auth';
import { ciftlikGetir } from '@/lib/data';
import { FARM_COLLECTION_LABEL, FARM_COLLECTIONS, FARM_ROLE_LABEL } from '@/lib/types';

export const dynamic = 'force-dynamic';

export default async function CiftlikDetay({ params }: { params: Promise<{ id: string }> }) {
  await requireSession();
  const { id } = await params;
  const c = await ciftlikGetir(id);
  if (!c) notFound();

  // Ana varliklar once, kayit defterleri sonra.
  const anaOlanlar = ['animals', 'vehicles', 'buildings', 'fields', 'stockItems'] as const;
  const digerleri = FARM_COLLECTIONS.filter(
    (k) => !(anaOlanlar as readonly string[]).includes(k),
  );

  return (
    <>
      <Baslik baslik={c.name} alt={`Çiftlik kimliği: ${c.id}`} />

      <div className="space-y-6 p-4 sm:p-6 lg:p-8">
        <GeriLink href="/ciftlikler">Çiftlikler</GeriLink>

        <section className="grid gap-4 sm:grid-cols-2 lg:grid-cols-5">
          {anaOlanlar.map((k) => (
            <Link
              key={k}
              href={`/ciftlikler/${c.id}/${k}`}
              className="kart p-5 transition hover:shadow-yukari"
            >
              <p className="text-xs font-medium uppercase tracking-wide text-slate-400">
                {FARM_COLLECTION_LABEL[k]}
              </p>
              <p className="mt-2 text-2xl font-semibold tabular-nums text-marka-300">
                {sayi(c.sayilar[k])}
              </p>
            </Link>
          ))}
        </section>

        <div className="grid gap-6 lg:grid-cols-2">
          <section className="kart p-6">
            <h2 className="mb-4 text-sm font-semibold text-slate-200">Çiftlik</h2>
            <Satir etiket="Sahibi">
              {c.ownerId ? (
                <Link
                  href={`/kullanicilar/${c.ownerId}`}
                  className="text-marka-300 hover:underline"
                >
                  {c.ownerName ?? c.ownerEmail ?? c.ownerId}
                </Link>
              ) : (
                '—'
              )}
            </Satir>
            <Satir etiket="Oluşturulma">{tarih(c.createdAt, true)}</Satir>
            <Satir etiket="Üye sayısı">{sayi(c.memberCount)}</Satir>
          </section>

          <section className="kart p-6">
            <h2 className="mb-4 text-sm font-semibold text-slate-200">Diğer kayıtlar</h2>
            {digerleri.map((k) => (
              <Satir key={k} etiket={FARM_COLLECTION_LABEL[k]}>
                <Link
                  href={`/ciftlikler/${c.id}/${k}`}
                  className={
                    c.sayilar[k] > 0 ? 'text-marka-300 hover:underline' : 'text-slate-400'
                  }
                >
                  {sayi(c.sayilar[k])}
                </Link>
              </Satir>
            ))}
          </section>
        </div>

        <section>
          <h2 className="mb-3 text-sm font-semibold text-slate-200">
            Çalışanlar ({c.uyeler.length})
          </h2>
          {c.uyeler.length === 0 ? (
            <div className="kart px-6 py-10 text-center text-sm text-slate-400">
              Üye kaydı yok.
            </div>
          ) : (
            <div className="kart overflow-hidden">
              <table className="tablo">
                <thead>
                  <tr>
                    <th>Kişi</th>
                    <th>Rolü</th>
                    <th>Katılma</th>
                  </tr>
                </thead>
                <tbody>
                  {c.uyeler.map((u) => (
                    <tr key={u.uid}>
                      <td>
                        <Link
                          href={`/kullanicilar/${u.uid}`}
                          className="block hover:text-marka-300"
                        >
                          <span className="font-medium">{u.displayName || '(isimsiz)'}</span>
                          <span className="block text-xs text-slate-400">{u.email || '—'}</span>
                        </Link>
                      </td>
                      <td>
                        <Rozet renk={u.role === 'owner' ? 'yesil' : 'gri'}>
                          {FARM_ROLE_LABEL[u.role]}
                        </Rozet>
                      </td>
                      <td className="whitespace-nowrap text-slate-300">{tarih(u.joinedAt)}</td>
                    </tr>
                  ))}
                </tbody>
              </table>
            </div>
          )}
        </section>
      </div>
    </>
  );
}
