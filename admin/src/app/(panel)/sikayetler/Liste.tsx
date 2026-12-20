'use client';

import Link from 'next/link';
import IslemDugmesi from '@/components/Islem';
import { Bos, Rozet, sayi, tarih } from '@/components/ui';
import { ilanKaldir, sikayetSonuclandir } from '@/lib/actions';
import type { SikayetGrubu } from '@/lib/data';

export default function Liste({
  gruplar,
  islemYapabilir,
}: {
  gruplar: SikayetGrubu[];
  islemYapabilir: boolean;
}) {
  if (gruplar.length === 0) return <Bos mesaj="Şikayet yok." />;

  return (
    <div className="space-y-4">
      {gruplar.map((g) => (
        <div
          key={`${g.targetType}:${g.targetId}`}
          className={`kart p-5 ${g.bekleyen > 0 ? 'border-l-4 border-l-red-500' : ''}`}
        >
          <div className="flex flex-wrap items-start justify-between gap-3">
            <div className="min-w-0">
              <div className="flex flex-wrap items-center gap-2">
                <Rozet renk={g.bekleyen > 0 ? 'kirmizi' : 'yesil'}>
                  {g.bekleyen > 0
                    ? `${sayi(g.bekleyen)} bekleyen`
                    : 'Sonuçlandırıldı'}
                </Rozet>
                <Rozet renk="gri">
                  Toplam {sayi(g.sikayetler.length)} şikayet
                </Rozet>
              </div>

              <h3 className="mt-2 font-medium text-slate-100">
                {g.targetType === 'listing' ? (g.baslik ?? g.targetId) : g.targetId}
              </h3>
              <p className="mt-0.5 text-xs text-slate-400">
                {g.targetType === 'listing' ? 'İlan' : 'Kullanıcı'}
                {g.targetOwnerId && (
                  <>
                    {' · sahibi: '}
                    <Link
                      href={`/kullanicilar/${g.targetOwnerId}`}
                      className="text-marka-300 hover:underline"
                    >
                      profili aç
                    </Link>
                  </>
                )}
                {g.targetType === 'listing' && (
                  <>
                    {' · '}
                    <Link href="/ilanlar" className="text-marka-300 hover:underline">
                      ilanlarda bul
                    </Link>
                  </>
                )}
              </p>
            </div>

            {islemYapabilir && g.bekleyen > 0 && (
              <div className="flex flex-wrap gap-2">
                <IslemDugmesi
                  etiket="İlanı kaldır"
                  baslik="İlanı yayından kaldır"
                  aciklama="İlan yayından kalkacak. Şikayetleri ayrıca sonuçlandırmanız gerekiyor."
                  eylem={(a) => ilanKaldir(g.targetId, a)}
                />
                <IslemDugmesi
                  etiket="Haklı bul"
                  baslik="Şikayetleri haklı bul"
                  aciklama={`Bu hedefe gelen ${g.bekleyen} bekleyen şikayet haklı bulunarak kapatılacak.`}
                  cesit="tehlike"
                  eylem={(a) => sikayetSonuclandir(g.targetType, g.targetId, 'resolved', a)}
                />
                <IslemDugmesi
                  etiket="Reddet"
                  baslik="Şikayetleri reddet"
                  aciklama={`Bu hedefe gelen ${g.bekleyen} bekleyen şikayet haksız bulunarak kapatılacak.`}
                  eylem={(a) => sikayetSonuclandir(g.targetType, g.targetId, 'dismissed', a)}
                />
              </div>
            )}
          </div>

          <div className="mt-4 space-y-2 border-t border-white/[0.07] pt-3">
            {g.sikayetler.map((s) => (
              <div key={s.id} className="text-sm">
                <div className="flex flex-wrap items-center gap-2">
                  <span className="font-medium text-slate-100">{s.reasonLabel}</span>
                  <span className="text-xs text-slate-400">{tarih(s.createdAt, true)}</span>
                  {s.status !== 'pending' && (
                    <Rozet renk={s.status === 'resolved' ? 'kirmizi' : 'gri'}>
                      {s.status === 'resolved' ? 'Haklı bulundu' : 'Reddedildi'}
                    </Rozet>
                  )}
                </div>
                {s.detail && (
                  <p className="mt-0.5 whitespace-pre-wrap text-slate-300">{s.detail}</p>
                )}
                {s.resolution && (
                  <p className="mt-0.5 text-xs text-slate-400">
                    Karar: {s.resolution} — {s.resolvedByEmail ?? '—'}
                  </p>
                )}
              </div>
            ))}
          </div>
        </div>
      ))}
    </div>
  );
}
