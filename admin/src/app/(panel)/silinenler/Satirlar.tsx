'use client';

import Link from 'next/link';
import IslemDugmesi from '@/components/Islem';
import { Rozet, tarih } from '@/components/ui';
import { kullaniciGeriAl, kullaniciyiKaliciSil } from '@/lib/actions';
import type { SilmeKaydi } from '@/lib/sanctions';

export default function Satirlar({ kayitlar }: { kayitlar: SilmeKaydi[] }) {
  return (
    <div className="kart overflow-hidden">
      <div className="overflow-x-auto">
        <table className="tablo">
          <thead>
            <tr>
              <th>Hesap</th>
              <th>İşaretleyen</th>
              <th>Gerekçe</th>
              <th>Kalıcılaşma</th>
              <th>İşlem</th>
            </tr>
          </thead>
          <tbody>
            {kayitlar.map((k) => {
              const suresiDoldu = k.purgeAfter
                ? new Date(k.purgeAfter).getTime() <= Date.now()
                : false;
              const ad = k.displayName ?? k.email ?? k.uid;

              return (
                <tr key={k.uid}>
                  <td>
                    <Link href={`/kullanicilar/${k.uid}`} className="block hover:text-marka-300">
                      <span className="font-medium">{k.displayName ?? '(isimsiz)'}</span>
                      <span className="block text-xs text-slate-400">{k.email ?? '—'}</span>
                    </Link>
                  </td>
                  <td className="whitespace-nowrap text-slate-300">
                    <span className="block text-xs">{tarih(k.requestedAt)}</span>
                    <span className="block text-xs text-slate-400">
                      {k.requestedByEmail ?? '—'}
                    </span>
                  </td>
                  <td className="max-w-xs text-slate-300">{k.reason ?? '—'}</td>
                  <td className="whitespace-nowrap">
                    {suresiDoldu ? (
                      <Rozet renk="kirmizi">Süre doldu</Rozet>
                    ) : (
                      <span className="text-slate-300">{tarih(k.purgeAfter)}</span>
                    )}
                  </td>
                  <td>
                    <div className="flex gap-2">
                      <IslemDugmesi
                        etiket="Geri al"
                        baslik="Hesabı geri al"
                        aciklama={`${ad} hesabı yeniden açılacak ve silme kuyruğundan çıkacak.`}
                        cesit="birincil"
                        eylem={(g) => kullaniciGeriAl(k.uid, g)}
                      />
                      <IslemDugmesi
                        etiket="Kalıcı sil"
                        baslik="Kalıcı silme — geri dönüşü yok"
                        aciklama={`${ad} hesabı, sahibi olduğu çiftlikler, ilanları ve fotoğrafları kalıcı olarak silinecek. Başkalarının da üye olduğu çiftlikler silinmez, sahipsiz kalır.`}
                        cesit="tehlike"
                        onayKelimesi="KALICI SİL"
                        eylem={(g) => kullaniciyiKaliciSil(k.uid, g)}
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
  );
}
