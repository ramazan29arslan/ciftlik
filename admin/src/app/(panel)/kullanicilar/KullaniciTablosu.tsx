'use client';

import Link from 'next/link';
import { useMemo, useState } from 'react';
import { AramaKutusu } from '@/components/Arama';
import { Bos, Rozet, sayi, tarih } from '@/components/ui';
import { ADMIN_ROLE_LABEL, type UserRow } from '@/lib/types';

export default function KullaniciTablosu({ kullanicilar }: { kullanicilar: UserRow[] }) {
  const [sorgu, setSorgu] = useState('');
  const [suzgec, setSuzgec] = useState<'hepsi' | 'engelli' | 'ciftliksiz'>('hepsi');

  const gosterilen = useMemo(() => {
    const q = sorgu.trim().toLocaleLowerCase('tr');
    return kullanicilar.filter((k) => {
      if (suzgec === 'engelli' && !k.disabled) return false;
      // Yonetici hesaplari zaten ciftliksiz; listeyi kirletmesinler.
      if (suzgec === 'ciftliksiz' && (k.farmIds.length > 0 || k.adminRole)) return false;
      if (!q) return true;
      return (
        (k.email ?? '').toLocaleLowerCase('tr').includes(q) ||
        (k.displayName ?? '').toLocaleLowerCase('tr').includes(q) ||
        k.uid.toLowerCase().includes(q)
      );
    });
  }, [kullanicilar, sorgu, suzgec]);

  return (
    <div className="space-y-4">
      <div className="flex flex-wrap items-center gap-3">
        <div className="min-w-64 flex-1">
          <AramaKutusu yerTutucu="E-posta, isim veya kullanıcı kimliği…" onDegisti={setSorgu} />
        </div>
        <div className="flex gap-1 rounded-lg border border-slate-300 bg-white p-1">
          {(
            [
              ['hepsi', 'Hepsi'],
              ['engelli', 'Engelli'],
              ['ciftliksiz', 'Çiftliksiz'],
            ] as const
          ).map(([deger, etiket]) => (
            <button
              key={deger}
              onClick={() => setSuzgec(deger)}
              className={`rounded px-3 py-1.5 text-sm font-medium transition ${
                suzgec === deger
                  ? 'bg-marka-600 text-white'
                  : 'text-slate-600 hover:bg-slate-50'
              }`}
            >
              {etiket}
            </button>
          ))}
        </div>
      </div>

      <p className="text-sm text-slate-500">
        {sayi(gosterilen.length)} kullanıcı
        {gosterilen.length !== kullanicilar.length && ` (toplam ${sayi(kullanicilar.length)})`}
      </p>

      {gosterilen.length === 0 ? (
        <Bos mesaj="Bu ölçütlere uyan kullanıcı yok." />
      ) : (
        <div className="kart overflow-hidden">
          <div className="overflow-x-auto">
            <table className="tablo">
              <thead>
                <tr>
                  <th>Kullanıcı</th>
                  <th>Çiftlik</th>
                  <th>Kayıt</th>
                  <th>Son giriş</th>
                  <th>Durum</th>
                </tr>
              </thead>
              <tbody>
                {gosterilen.map((k) => (
                  <tr key={k.uid}>
                    <td>
                      <Link
                        href={`/kullanicilar/${k.uid}`}
                        className="block hover:text-marka-700"
                      >
                        <span className="font-medium">{k.displayName ?? '(isimsiz)'}</span>
                        {k.adminRole && (
                          <span className="ml-2 align-middle">
                            <Rozet renk="mavi">{ADMIN_ROLE_LABEL[k.adminRole]}</Rozet>
                          </span>
                        )}
                        <span className="block text-xs text-slate-500">{k.email ?? '—'}</span>
                      </Link>
                    </td>
                    <td className="text-slate-600 tabular-nums">
                      {k.farmIds.length > 0 ? sayi(k.farmIds.length) : '—'}
                    </td>
                    <td className="whitespace-nowrap text-slate-600">{tarih(k.createdAt)}</td>
                    <td className="whitespace-nowrap text-slate-600">
                      {tarih(k.lastSignInAt)}
                    </td>
                    <td>
                      {k.disabled ? (
                        <Rozet renk="kirmizi">Engelli</Rozet>
                      ) : (
                        <Rozet renk="yesil">Aktif</Rozet>
                      )}
                    </td>
                  </tr>
                ))}
              </tbody>
            </table>
          </div>
        </div>
      )}
    </div>
  );
}
