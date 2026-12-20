import Link from 'next/link';
import { notFound } from 'next/navigation';
import { Baslik, GeriLink, Rozet, Satir, sayi, tarih } from '@/components/ui';
import { requireSession } from '@/lib/auth';
import { kullaniciGetir } from '@/lib/data';
import { SANCTION_LABEL, SANCTION_RENK } from '@/lib/sanctions';
import { FARM_ROLE_LABEL } from '@/lib/types';
import Islemler from './Islemler';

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
          <div className="flex items-center gap-2">
            <Rozet renk={SANCTION_RENK[k.yaptirim.status]}>
              {SANCTION_LABEL[k.yaptirim.status]}
            </Rozet>
            {k.disabled && <Rozet renk="kirmizi">Girişi kapalı</Rozet>}
          </div>
        }
      />

      <div className="space-y-6 p-4 sm:p-6 lg:p-8">
        <GeriLink href="/kullanicilar">Kullanıcılar</GeriLink>

        <div className="grid gap-6 lg:grid-cols-2">
          <section className="kart p-6">
            <h2 className="mb-4 text-sm font-semibold text-slate-200">Hesap</h2>
            <Satir etiket="Kullanıcı kimliği">
              <code className="rounded bg-white/10 px-1.5 py-0.5 text-xs">{k.uid}</code>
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
            <h2 className="mb-4 text-sm font-semibold text-slate-200">Pazar</h2>
            <Satir etiket="İlan sayısı">
              {k.ilanSayisi > 0 ? (
                <Link
                  href={`/ilanlar?satici=${k.uid}`}
                  className="text-marka-300 hover:underline"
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
                  className="text-marka-300 hover:underline"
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

        <section className="kart p-6">
          <h2 className="text-sm font-semibold text-slate-200">İşlemler</h2>

          {k.silinmeKaydi && (
            <div className="mt-3 rounded-lg border border-red-400/30 bg-red-400/15 p-4">
              <p className="text-sm font-medium text-red-200">Bu hesap silinmek üzere.</p>
              <p className="mt-1 text-sm text-red-200">
                {tarih(k.silinmeKaydi.requestedAt, true)} tarihinde{' '}
                {k.silinmeKaydi.requestedByEmail ?? 'bir yönetici'} tarafından işaretlendi.
              </p>
              {k.silinmeKaydi.reason && (
                <p className="mt-1 text-sm text-red-200">Gerekçe: {k.silinmeKaydi.reason}</p>
              )}
              <p className="mt-2 text-sm font-medium text-red-200">
                {k.silinmeKaydi.purgeAfter
                  ? `${tarih(k.silinmeKaydi.purgeAfter)} tarihine kadar geri alınabilir.`
                  : 'Geri alınabilir.'}
              </p>
            </div>
          )}

          {k.yaptirim.status !== 'none' && !k.silinmeKaydi && (
            <div className="mt-3 rounded-lg border border-amber-400/30 bg-amber-400/15 p-4">
              <p className="text-sm font-medium text-amber-900">
                Mevcut yaptırım: {SANCTION_LABEL[k.yaptirim.status]}
                {k.yaptirim.until && ` — ${tarih(k.yaptirim.until)} tarihine kadar`}
              </p>
              {k.yaptirim.reason && (
                <p className="mt-1 text-sm text-amber-200">Gerekçe: {k.yaptirim.reason}</p>
              )}
              <p className="mt-1 text-xs text-amber-200">
                {tarih(k.yaptirim.updatedAt, true)} ·{' '}
                {k.yaptirim.updatedByEmail ?? 'bilinmiyor'}
              </p>
            </div>
          )}

          <div className="mt-4">
            <Islemler
              uid={k.uid}
              ad={k.displayName ?? k.email ?? 'Bu hesap'}
              durum={k.yaptirim.status}
              silinmekUzere={k.silinmeKaydi !== null}
              geriAlinabilir={
                k.silinmeKaydi?.purgeAfter
                  ? new Date(k.silinmeKaydi.purgeAfter).getTime() > Date.now()
                  : true
              }
            />
          </div>
        </section>

        <section>
          <h2 className="mb-3 text-sm font-semibold text-slate-200">
            Çiftlikler ({k.uyelikler.length})
          </h2>
          {k.uyelikler.length === 0 ? (
            <div className="kart px-6 py-10 text-center text-sm text-slate-400">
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
                          className="font-medium hover:text-marka-300"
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
