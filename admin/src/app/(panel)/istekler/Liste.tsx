'use client';

import Link from 'next/link';
import IslemDugmesi from '@/components/Islem';
import { Bos, Rozet, tarih } from '@/components/ui';
import { katilmaIstegiOnayla, katilmaIstegiReddet } from '@/lib/actions';
import type { KatilmaIstegi } from '@/lib/data';
import { FARM_ROLE_LABEL } from '@/lib/types';

const DURUM = {
  pending: { ad: 'Bekliyor', renk: 'sari' },
  approved: { ad: 'Onaylandı', renk: 'yesil' },
  rejected: { ad: 'Reddedildi', renk: 'kirmizi' },
} as const;

export default function Liste({
  istekler,
  islemYapabilir,
}: {
  istekler: KatilmaIstegi[];
  islemYapabilir: boolean;
}) {
  if (istekler.length === 0) return <Bos mesaj="Katılma isteği yok." />;

  return (
    <div className="space-y-3">
      {istekler.map((i) => (
        <Kart key={i.id} istek={i} islemYapabilir={islemYapabilir} />
      ))}
    </div>
  );
}

function Kart({ istek: i, islemYapabilir }: { istek: KatilmaIstegi; islemYapabilir: boolean }) {
  const bekliyor = i.durum === 'pending';
  const kisi = i.userName || i.userEmail || '(isimsiz)';
  const rol = i.rol ? FARM_ROLE_LABEL[i.rol] : '—';

  return (
    <div className={`kart p-5 ${bekliyor ? 'border-l-4 border-l-vurgu-500' : ''}`}>
      <div className="flex flex-wrap items-start justify-between gap-3">
        <div className="min-w-0">
          <div className="flex flex-wrap items-center gap-2">
            <Rozet renk={DURUM[i.durum].renk}>{DURUM[i.durum].ad}</Rozet>
            <Rozet renk="gri">Rol: {rol}</Rozet>
          </div>

          <h3 className="mt-2 font-medium text-slate-100">
            <Link href={`/kullanicilar/${i.userId}`} className="hover:text-marka-300">
              {kisi}
            </Link>
            <span className="text-slate-500"> → </span>
            <Link href={`/ciftlikler/${i.farmId}`} className="hover:text-marka-300">
              {i.farmName}
            </Link>
          </h3>
          <p className="mt-0.5 text-xs text-slate-400">
            {i.userEmail ?? '—'} · {tarih(i.requestedAt, true)}
            {i.inviteCode && ` · davet kodu ${i.inviteCode}`}
          </p>
        </div>

        {islemYapabilir && bekliyor && (
          <div className="flex flex-wrap gap-2">
            {!i.engel && (
              <IslemDugmesi
                etiket="Onayla"
                baslik="Katılma isteğini onayla"
                aciklama={`${kisi}, ${i.farmName} çiftliğine ${rol} rolüyle eklenecek ve çiftliğin verilerine erişecek.`}
                cesit="birincil"
                eylem={(g) => katilmaIstegiOnayla(i.id, g)}
              />
            )}
            <IslemDugmesi
              etiket="Reddet"
              baslik="Katılma isteğini reddet"
              aciklama="Kullanıcı çiftliğe eklenmeyecek. Yazdığınız gerekçeyi uygulamada görecek."
              cesit="tehlike"
              eylem={(g) => katilmaIstegiReddet(i.id, g)}
            />
          </div>
        )}
      </div>

      {bekliyor && (
        <p className="mt-3 text-sm text-slate-300">
          Şu an üye olduğu çiftlikler:{' '}
          {i.mevcutCiftlikler.length === 0
            ? 'yok'
            : i.mevcutCiftlikler.map((c, n) => (
                <span key={c.id}>
                  {n > 0 && ', '}
                  <Link href={`/ciftlikler/${c.id}`} className="text-marka-300 hover:underline">
                    {c.name}
                  </Link>
                </span>
              ))}
        </p>
      )}

      {i.engel && (
        <p className="mt-3 rounded-lg bg-amber-400/15 px-3 py-2 text-sm text-amber-100">
          Onaylanamaz: {i.engel}
        </p>
      )}

      {!bekliyor && (
        <p className="mt-3 text-sm text-slate-300">
          {tarih(i.reviewedAt, true)} tarihinde sonuçlandı.
          {i.redNedeni && ` Gerekçe: ${i.redNedeni}`}
        </p>
      )}
    </div>
  );
}
