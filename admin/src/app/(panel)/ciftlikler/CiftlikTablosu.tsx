'use client';

import Link from 'next/link';
import { useMemo, useState } from 'react';
import { AramaKutusu } from '@/components/Arama';
import { SuzgecDugmeleri, baslangicSuzgeci, useSuzgecParametresi } from '@/components/Suzgec';
import { Bos, Rozet, sayi, tarih } from '@/components/ui';
import type { FarmRow } from '@/lib/types';

const SECENEKLER = [
  ['hepsi', 'Hepsi'],
  ['yeni', 'Son 7 gün'],
  ['sahipsiz', 'Sahipsiz'],
  ['silinecek', 'Silinecek'],
] as const;

type Suzgec = (typeof SECENEKLER)[number][0];

export default function CiftlikTablosu({ ciftlikler }: { ciftlikler: FarmRow[] }) {
  const [sorgu, setSorgu] = useState('');
  const [suzgec, setSuzgec] = useState<Suzgec>(
    baslangicSuzgeci(
      useSuzgecParametresi(),
      SECENEKLER.map((s) => s[0]),
      'hepsi',
    ),
  );

  const yediGunOnce = Date.now() - 7 * 24 * 60 * 60 * 1000;

  const gosterilen = useMemo(() => {
    const q = sorgu.trim().toLocaleLowerCase('tr');
    return ciftlikler.filter((c) => {
      if (suzgec === 'sahipsiz' && !c.sahipsiz) return false;
      if (suzgec === 'silinecek' && !c.deletedAt) return false;
      if (suzgec === 'yeni' && !(c.createdAt && new Date(c.createdAt).getTime() >= yediGunOnce))
        return false;
      if (!q) return true;
      return (
        c.name.toLocaleLowerCase('tr').includes(q) ||
        (c.ownerName ?? '').toLocaleLowerCase('tr').includes(q) ||
        (c.ownerEmail ?? '').toLocaleLowerCase('tr').includes(q) ||
        c.id.toLowerCase().includes(q)
      );
    });
  }, [ciftlikler, sorgu, suzgec, yediGunOnce]);

  const sahipsizSayisi = ciftlikler.filter((c) => c.sahipsiz).length;

  return (
    <div className="space-y-4">
      <div className="flex flex-wrap items-center gap-3">
        <div className="min-w-64 flex-1">
          <AramaKutusu yerTutucu="Çiftlik adı, sahibi veya kimlik…" onDegisti={setSorgu} />
        </div>
        <SuzgecDugmeleri secenekler={SECENEKLER} secili={suzgec} degisti={setSuzgec} />
      </div>

      {sahipsizSayisi > 0 && suzgec !== 'sahipsiz' && (
        <div className="kart flex flex-wrap items-center gap-3 border-amber-400/25 bg-amber-400/[0.07] p-4">
          <span className="text-lg">⚠️</span>
          <p className="flex-1 text-sm text-amber-100">
            <strong className="font-semibold">{sayi(sahipsizSayisi)} çiftliğin</strong> sahibinin
            Firebase hesabı artık yok. Bu kayıtlar hesap silindikten sonra geride kalmış; sahibi
            olarak görünen e-posta o anki kaydın kopyası, mevcut bir kullanıcıya ait değil.
          </p>
          <button onClick={() => setSuzgec('sahipsiz')} className="dugme-ikincil shrink-0">
            Göster
          </button>
        </div>
      )}

      <p className="text-sm text-slate-400">
        {sayi(gosterilen.length)} çiftlik
        {gosterilen.length !== ciftlikler.length && ` (toplam ${sayi(ciftlikler.length)})`}
      </p>

      {gosterilen.length === 0 ? (
        <Bos mesaj="Bu ölçütlere uyan çiftlik yok." />
      ) : (
        <div className="kart overflow-hidden">
          <div className="overflow-x-auto">
            <table className="tablo">
              <thead>
                <tr>
                  <th>Çiftlik</th>
                  <th>Sahibi</th>
                  <th>Üye</th>
                  <th>Oluşturulma</th>
                </tr>
              </thead>
              <tbody>
                {gosterilen.map((c) => (
                  <tr key={c.id}>
                    <td>
                      <Link
                        href={`/ciftlikler/${c.id}`}
                        className="font-medium text-slate-100 transition hover:text-marka-300"
                      >
                        {c.name}
                      </Link>
                      {c.sahipsiz && (
                        <span className="ml-2 align-middle">
                          <Rozet renk="sari">Sahipsiz</Rozet>
                        </span>
                      )}
                      {c.deletedAt && (
                        <span className="ml-2 align-middle">
                          <Rozet renk="kirmizi">Silinecek</Rozet>
                        </span>
                      )}
                    </td>
                    <td>
                      {!c.ownerId ? (
                        <span className="text-slate-500">—</span>
                      ) : c.sahipsiz ? (
                        // Hesap yok: bagli link vermiyoruz, 404'e goturur.
                        <span className="block text-slate-400">
                          <span className="block">{c.ownerName ?? '(isimsiz)'}</span>
                          <span className="block text-xs text-slate-500">
                            {c.ownerEmail ?? '—'} · hesap silinmiş
                          </span>
                        </span>
                      ) : (
                        <Link
                          href={`/kullanicilar/${c.ownerId}`}
                          className="block transition hover:text-marka-300"
                        >
                          <span className="block">{c.ownerName ?? '(isimsiz)'}</span>
                          <span className="block text-xs text-slate-500">
                            {c.ownerEmail ?? '—'}
                          </span>
                        </Link>
                      )}
                    </td>
                    <td className="tabular-nums text-slate-300">{sayi(c.memberCount)}</td>
                    <td className="whitespace-nowrap text-slate-400">{tarih(c.createdAt)}</td>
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
