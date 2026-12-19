import Link from 'next/link';
import { notFound } from 'next/navigation';
import { Baslik, GeriLink, Rozet, Satir, sayi, tarih } from '@/components/ui';
import { requireSession } from '@/lib/auth';
import { kullaniciGetir } from '@/lib/data';
import { FARM_ROLE_LABEL } from '@/lib/types';

export const dynamic = 'force-dynamic';

export default async function KullaniciDetay({
  params,
}: {
  params: Promise<{ uid: string }>;
}) {
  await requireSession();
  const { uid } = await params;
  const k = await kullaniciGetir(uid);
  if (!k) notFound();

  return (
    <>
      <Baslik
        baslik={k.displayName ?? k.email ?? 'Kullanıcı'}
        alt={k.email ?? undefined}
        sag={
          k.disabled ? <Rozet renk="kirmizi">Engelli</Rozet> : <Rozet renk="yesil">Aktif</Rozet>
        }
      />

      <div className="space-y-6 p-8">
        <GeriLink href="/kullanicilar">Kullanıcılar</GeriLink>

        <div className="grid gap-6 lg:grid-cols-2">
          <section className="kart p-6">
            <h2 className="mb-4 text-sm font-semibold text-slate-700">Hesap</h2>
            <Satir etiket="Kullanıcı kimliği">
              <code className="rounded bg-slate-100 px-1.5 py-0.5 text-xs">{k.uid}</code>
            </Satir>
            <Satir etiket="E-posta">{k.email ?? '—'}</Satir>
            <Satir etiket="Telefon">{k.phoneNumber ?? '—'}</Satir>
            <Satir etiket="Giriş yöntemi">
              {k.providers.length ? k.providers.join(', ') : '—'}
            </Satir>
            <Satir etiket="Kayıt">{tarih(k.createdAt, true)}</Satir>
            <Satir etiket="Son giriş">{tarih(k.lastSignInAt, true)}</Satir>
            <Satir etiket="Panel yetkisi">
              {k.adminRole ? (
                <Rozet renk="mavi">{k.adminRole}</Rozet>
              ) : (
                <span className="text-slate-400">yok</span>
              )}
            </Satir>
            {k.isSuperAdmin && (
              <Satir etiket="Eski isSuperAdmin alanı">
                <Rozet renk="sari">true</Rozet>
              </Satir>
            )}
          </section>

          <section className="kart p-6">
            <h2 className="mb-4 text-sm font-semibold text-slate-700">Pazar</h2>
            <Satir etiket="İlan sayısı">
              {k.ilanSayisi > 0 ? (
                <Link
                  href={`/ilanlar?satici=${k.uid}`}
                  className="text-marka-600 hover:underline"
                >
                  {sayi(k.ilanSayisi)} ilan
                </Link>
              ) : (
                '—'
              )}
            </Satir>
            <Satir etiket="Aktif çiftlik">
              {k.activeFarmId ? (
                <Link
                  href={`/ciftlikler/${k.activeFarmId}`}
                  className="text-marka-600 hover:underline"
                >
                  {k.uyelikler.find((u) => u.farmId === k.activeFarmId)?.farmName ??
                    k.activeFarmId}
                </Link>
              ) : (
                '—'
              )}
            </Satir>
          </section>
        </div>

        <section>
          <h2 className="mb-3 text-sm font-semibold text-slate-700">
            Çiftlikler ({k.uyelikler.length})
          </h2>
          {k.uyelikler.length === 0 ? (
            <div className="kart px-6 py-10 text-center text-sm text-slate-500">
              Bu kullanıcı hiçbir çiftliğe bağlı değil.
            </div>
          ) : (
            <div className="kart overflow-hidden">
              <table className="tablo">
                <thead>
                  <tr>
                    <th>Çiftlik</th>
                    <th>Rolü</th>
                    <th>Sahibi mi</th>
                  </tr>
                </thead>
                <tbody>
                  {k.uyelikler.map((u) => (
                    <tr key={u.farmId}>
                      <td>
                        <Link
                          href={`/ciftlikler/${u.farmId}`}
                          className="font-medium hover:text-marka-700"
                        >
                          {u.farmName}
                        </Link>
                      </td>
                      <td>
                        <Rozet renk={u.role === 'owner' ? 'yesil' : 'gri'}>
                          {FARM_ROLE_LABEL[u.role]}
                        </Rozet>
                      </td>
                      <td>
                        {u.owner ? (
                          <Rozet renk="yesil">Sahibi</Rozet>
                        ) : (
                          <span className="text-slate-400">—</span>
                        )}
                      </td>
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
