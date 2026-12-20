'use client';

import Link from 'next/link';
import { useMemo, useState } from 'react';
import { AramaKutusu } from '@/components/Arama';
import { PlatformSimge } from '@/components/Platform';
import { SuzgecDugmeleri, baslangicSuzgeci, useSuzgecParametresi } from '@/components/Suzgec';
import { Bos, Rozet, sayi, tarih } from '@/components/ui';
import { ADMIN_ROLE_LABEL, type UserRow } from '@/lib/types';

const SECENEKLER = [
  ['hepsi', 'Hepsi'],
  ['yeni', 'Son 7 gün'],
  ['engelli', 'Engelli'],
  ['ciftliksiz', 'Çiftliksiz'],
] as const;

type Suzgec = (typeof SECENEKLER)[number][0];

export default function KullaniciTablosu({ kullanicilar }: { kullanicilar: UserRow[] }) {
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
    return kullanicilar.filter((k) => {
      if (suzgec === 'engelli' && !k.disabled) return false;
      // Yonetici hesaplari zaten ciftliksiz; listeyi kirletmesinler.
      if (suzgec === 'ciftliksiz' && (k.farmIds.length > 0 || k.adminRole)) return false;
      if (suzgec === 'yeni' && !(k.createdAt && new Date(k.createdAt).getTime() >= yediGunOnce))
        return false;
      if (!q) return true;
      return (
        (k.email ?? '').toLocaleLowerCase('tr').includes(q) ||
        (k.displayName ?? '').toLocaleLowerCase('tr').includes(q) ||
        k.uid.toLowerCase().includes(q)
      );
    });
  }, [kullanicilar, sorgu, suzgec, yediGunOnce]);

  const platformsuz = kullanicilar.filter((k) => !k.platform && !k.adminRole).length;

  return (
    <div className="space-y-4">
      <div className="flex flex-wrap items-center gap-3">
        <div className="min-w-64 flex-1">
          <AramaKutusu yerTutucu="E-posta, isim veya kullanıcı kimliği…" onDegisti={setSorgu} />
        </div>
        <SuzgecDugmeleri secenekler={SECENEKLER} secili={suzgec} degisti={setSuzgec} />
      </div>

      <p className="text-sm text-slate-400">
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
                  <th>Platform</th>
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
                        className="block transition hover:text-marka-300"
                      >
                        <span className="font-medium text-slate-100">
                          {k.displayName ?? '(isimsiz)'}
                        </span>
                        {k.adminRole && (
                          <span className="ml-2 align-middle">
                            <Rozet renk="mavi">{ADMIN_ROLE_LABEL[k.adminRole]}</Rozet>
                          </span>
                        )}
                        <span className="block text-xs text-slate-500">{k.email ?? '—'}</span>
                      </Link>
                    </td>
                    <td>
                      <PlatformSimge platform={k.platform} surum={k.platformSurum} />
                    </td>
                    <td className="tabular-nums text-slate-300">
                      {k.farmIds.length > 0 ? sayi(k.farmIds.length) : '—'}
                    </td>
                    <td className="whitespace-nowrap text-slate-400">{tarih(k.createdAt)}</td>
                    <td className="whitespace-nowrap text-slate-400">{tarih(k.lastSignInAt)}</td>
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

      {platformsuz > 0 && (
        <p className="text-xs text-slate-500">
          {sayi(platformsuz)} kullanıcının platformu henüz bilinmiyor. Bu bilgiyi uygulama girişte
          bildiriyor; eski kayıtlar kullanıcı uygulamaya bir sonraki girişinde dolacak.
        </p>
      )}
    </div>
  );
}
