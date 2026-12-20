'use client';

import { useState } from 'react';
import { Bos, Rozet, sayi, tarih } from '@/components/ui';
import type { MailKaydi } from '@/lib/data';

export default function Kayitlar({ kayitlar }: { kayitlar: MailKaydi[] }) {
  const [acik, setAcik] = useState<MailKaydi | null>(null);

  if (kayitlar.length === 0) {
    return <Bos mesaj="Henüz toplu mail gönderilmemiş." />;
  }

  return (
    <>
      <div className="kart overflow-hidden">
        <div className="overflow-x-auto">
          <table className="tablo">
            <thead>
              <tr>
                <th>Konu</th>
                <th>Kime</th>
                <th>Gönderim</th>
                <th>Tarih</th>
                <th>Gönderen</th>
              </tr>
            </thead>
            <tbody>
              {kayitlar.map((m) => (
                <tr key={m.id}>
                  <td>
                    <button
                      onClick={() => setAcik(m)}
                      className="text-left font-medium hover:text-marka-300"
                    >
                      {m.konu}
                    </button>
                    <span className="block text-xs text-slate-400">
                      İçeriği görmek için tıklayın
                    </span>
                  </td>
                  <td className="text-slate-300">{m.hedefAdi}</td>
                  <td>
                    {m.basarisizSayisi > 0 ? (
                      <Rozet renk="sari">
                        {sayi(m.gonderilen)} / {sayi(m.aliciSayisi)}
                      </Rozet>
                    ) : (
                      <Rozet renk="yesil">{sayi(m.gonderilen)} kişi</Rozet>
                    )}
                  </td>
                  <td className="whitespace-nowrap text-slate-300">
                    {tarih(m.gonderildi, true)}
                  </td>
                  <td className="text-slate-300">{m.gonderenEmail ?? '—'}</td>
                </tr>
              ))}
            </tbody>
          </table>
        </div>
      </div>

      {acik && (
        <div
          className="fixed inset-0 z-50 flex items-center justify-center bg-slate-900/50 p-4"
          role="dialog"
          aria-modal="true"
          onClick={() => setAcik(null)}
        >
          <div
            className="max-h-[80vh] w-full max-w-2xl overflow-auto rounded-xl bg-white/[0.06] p-6 shadow-yukari"
            onClick={(e) => e.stopPropagation()}
          >
            <h3 className="text-base font-semibold text-slate-100">{acik.konu}</h3>
            <p className="mt-1 text-sm text-slate-400">
              {acik.hedefAdi} · {sayi(acik.gonderilen)} kişiye gönderildi ·{' '}
              {tarih(acik.gonderildi, true)}
              {acik.basarisizSayisi > 0 && ` · ${sayi(acik.basarisizSayisi)} başarısız`}
            </p>
            <div className="mt-4 whitespace-pre-wrap rounded-lg bg-white/[0.04] p-4 text-sm leading-relaxed text-slate-100">
              {acik.metin}
            </div>
            <div className="mt-5 flex justify-end">
              <button className="dugme-ikincil" onClick={() => setAcik(null)}>
                Kapat
              </button>
            </div>
          </div>
        </div>
      )}
    </>
  );
}
