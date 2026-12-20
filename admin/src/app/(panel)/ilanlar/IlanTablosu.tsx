'use client';

import Link from 'next/link';
import { useMemo, useState } from 'react';
import { AramaKutusu } from '@/components/Arama';
import { SuzgecDugmeleri, baslangicSuzgeci, useSuzgecParametresi } from '@/components/Suzgec';
import IslemDugmesi from '@/components/Islem';
import { ilanGeriAl, ilanKaldir, ilanSil } from '@/lib/actions';
import { Bos, Rozet, para, sayi, tarih } from '@/components/ui';
import type { IlanRow } from '@/lib/data';

const DURUM_ROZET: Record<string, { renk: 'yesil' | 'gri' | 'kirmizi' | 'sari'; ad: string }> = {
  active: { renk: 'yesil', ad: 'Yayında' },
  sold: { renk: 'gri', ad: 'Satıldı' },
  passive: { renk: 'gri', ad: 'Pasif' },
  removed: { renk: 'kirmizi', ad: 'Kaldırıldı' },
};

const SECENEKLER = [
  ['hepsi', 'Hepsi'],
  ['aktif', 'Yayında'],
  ['pasif', 'Yayından kalkmış'],
] as const;

type Suzgec = (typeof SECENEKLER)[number][0];

export default function IlanTablosu({
  ilanlar,
  satici,
}: {
  ilanlar: IlanRow[];
  satici?: string;
}) {
  const [sorgu, setSorgu] = useState('');
  const [suzgec, setSuzgec] = useState<Suzgec>(
    baslangicSuzgeci(
      useSuzgecParametresi(),
      SECENEKLER.map((s) => s[0]),
      'hepsi',
    ),
  );

  const gosterilen = useMemo(() => {
    const q = sorgu.trim().toLocaleLowerCase('tr');
    return ilanlar.filter((i) => {
      if (satici && i.sellerUserId !== satici) return false;
      const aktif = (i.status ?? 'active') === 'active';
      if (suzgec === 'aktif' && !aktif) return false;
      if (suzgec === 'pasif' && aktif) return false;
      if (!q) return true;
      return (
        i.title.toLocaleLowerCase('tr').includes(q) ||
        (i.sellerName ?? '').toLocaleLowerCase('tr').includes(q) ||
        (i.city ?? '').toLocaleLowerCase('tr').includes(q)
      );
    });
  }, [ilanlar, sorgu, satici, suzgec]);

  return (
    <div className="space-y-4">
      <div className="flex flex-wrap items-center gap-3">
        <div className="min-w-64 flex-1">
          <AramaKutusu yerTutucu="Başlık, satıcı veya şehir…" onDegisti={setSorgu} />
        </div>
        <SuzgecDugmeleri secenekler={SECENEKLER} secili={suzgec} degisti={setSuzgec} />
      </div>

      <p className="text-sm text-slate-400">
        {sayi(gosterilen.length)} ilan
        {satici && ' (tek satıcı süzüldü)'}
      </p>

      {gosterilen.length === 0 ? (
        <Bos mesaj="Bu ölçütlere uyan ilan yok." />
      ) : (
        <div className="kart overflow-hidden">
          <div className="overflow-x-auto">
            <table className="tablo">
              <thead>
                <tr>
                  <th>İlan</th>
                  <th>Satıcı</th>
                  <th>Fiyat</th>
                  <th>Şehir</th>
                  <th>Görüntülenme</th>
                  <th>Tarih</th>
                  <th>Durum</th>
                  <th>İşlem</th>
                </tr>
              </thead>
              <tbody>
                {gosterilen.map((i) => {
                  const d = DURUM_ROZET[i.status] ?? { renk: 'gri' as const, ad: i.status };
                  return (
                    <tr key={i.id}>
                      <td>
                        <span className="font-medium">{i.title}</span>
                        <span className="block text-xs text-slate-400">
                          {i.category ?? '—'}
                          {i.photoCount > 0 && ` · ${i.photoCount} fotoğraf`}
                        </span>
                      </td>
                      <td>
                        {i.sellerUserId ? (
                          <Link
                            href={`/kullanicilar/${i.sellerUserId}`}
                            className="hover:text-marka-300"
                          >
                            {i.sellerName ?? '(isimsiz)'}
                          </Link>
                        ) : (
                          <span className="text-slate-400">—</span>
                        )}
                      </td>
                      <td className="whitespace-nowrap tabular-nums">{para(i.price)}</td>
                      <td className="text-slate-300">{i.city ?? '—'}</td>
                      <td className="tabular-nums text-slate-300">{sayi(i.viewCount)}</td>
                      <td className="whitespace-nowrap text-slate-300">{tarih(i.createdAt)}</td>
                      <td>
                        <Rozet renk={d.renk}>{d.ad}</Rozet>
                      </td>
                      <td>
                        <div className="flex gap-2">
                          {i.status === 'removed' ? (
                            <IslemDugmesi
                              etiket="Geri al"
                              baslik="İlanı yayına döndür"
                              aciklama={`"${i.title}" yeniden yayına girecek.`}
                              cesit="birincil"
                              eylem={(g) => ilanGeriAl(i.id, g)}
                            />
                          ) : (
                            <IslemDugmesi
                              etiket="Kaldır"
                              baslik="İlanı yayından kaldır"
                              aciklama={`"${i.title}" yayından kalkacak. Silinmiyor, geri alınabilir. Gerekçe satıcıya gösterilebilir.`}
                              eylem={(g) => ilanKaldir(i.id, g)}
                            />
                          )}
                          <IslemDugmesi
                            etiket="Sil"
                            baslik="İlanı kalıcı olarak sil"
                            aciklama={`"${i.title}" ve fotoğrafları kalıcı olarak silinecek. Geri dönüşü yok.`}
                            cesit="tehlike"
                            onayKelimesi="SİL"
                            eylem={(g) => ilanSil(i.id, g)}
                          />
                        </div>
                      </td>
                    </tr>
                  );
                })}
              </tbody>
            </table>
          </div>
        </div>
      )}
    </div>
  );
}
