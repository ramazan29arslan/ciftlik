'use client';

import { useRouter } from 'next/navigation';
import { useState, useTransition } from 'react';
import type { Sonuc } from '@/lib/actions';

type Cesit = 'birincil' | 'ikincil' | 'tehlike';

const SINIF: Record<Cesit, string> = {
  birincil: 'dugme-birincil',
  ikincil: 'dugme-ikincil',
  tehlike: 'dugme-tehlike',
};

/**
 * Gerekce sormadan yaptirim uygulanmiyor: islem gunlugunde "neden"
 * sutunu bos kalirsa gunluk bir sikayet aninda ise yaramaz.
 *
 * Geri alinamaz islemlerde ayrica yazili onay isteniyor.
 */
export default function IslemDugmesi({
  etiket,
  baslik,
  aciklama,
  cesit = 'ikincil',
  eylem,
  gunSor,
  varsayilanGun = 7,
  onayKelimesi,
}: {
  etiket: string;
  baslik: string;
  aciklama: string;
  cesit?: Cesit;
  eylem: (gerekce: string, gun?: number) => Promise<Sonuc>;
  gunSor?: boolean;
  varsayilanGun?: number;
  /** Verilirse kullanici bu kelimeyi yazmadan islem calismaz. */
  onayKelimesi?: string;
}) {
  const router = useRouter();
  const [acik, setAcik] = useState(false);
  const [gerekce, setGerekce] = useState('');
  const [gun, setGun] = useState(varsayilanGun);
  const [onay, setOnay] = useState('');
  const [sonuc, setSonuc] = useState<Sonuc | null>(null);
  const [bekliyor, basla] = useTransition();

  function kapat() {
    setAcik(false);
    setGerekce('');
    setOnay('');
    setSonuc(null);
  }

  const onayTamam = !onayKelimesi || onay.trim() === onayKelimesi;
  const gonderilebilir = gerekce.trim().length >= 10 && onayTamam && !bekliyor;

  function gonder() {
    basla(async () => {
      const s = await eylem(gerekce, gunSor ? gun : undefined);
      setSonuc(s);
      if (s.tamam) {
        router.refresh();
        setTimeout(kapat, 1200);
      }
    });
  }

  return (
    <>
      <button className={SINIF[cesit]} onClick={() => setAcik(true)}>
        {etiket}
      </button>

      {acik && (
        <div
          className="fixed inset-0 z-50 flex items-center justify-center bg-slate-900/50 p-4"
          role="dialog"
          aria-modal="true"
          aria-labelledby="islem-baslik"
        >
          <div className="w-full max-w-md rounded-xl bg-white p-6 shadow-yukari">
            <h3 id="islem-baslik" className="text-base font-semibold text-slate-900">
              {baslik}
            </h3>
            <p className="mt-1.5 text-sm text-slate-600">{aciklama}</p>

            <div className="mt-4 space-y-3">
              <div>
                <label
                  htmlFor="gerekce"
                  className="mb-1.5 block text-sm font-medium text-slate-700"
                >
                  Gerekçe <span className="font-normal text-slate-400">(en az 10 karakter)</span>
                </label>
                <textarea
                  id="gerekce"
                  rows={3}
                  className="girdi resize-none"
                  placeholder="Bu işlemin nedenini yazın. İşlem günlüğüne kaydedilecek."
                  value={gerekce}
                  onChange={(e) => setGerekce(e.target.value)}
                />
              </div>

              {gunSor && (
                <div>
                  <label htmlFor="gun" className="mb-1.5 block text-sm font-medium text-slate-700">
                    Süre (gün)
                  </label>
                  <input
                    id="gun"
                    type="number"
                    min={1}
                    max={365}
                    className="girdi"
                    value={gun}
                    onChange={(e) => setGun(Number(e.target.value))}
                  />
                  <p className="mt-1 text-xs text-slate-500">
                    Süre dolunca askı kendiliğinden kalkmaz; silinenler sayfasından
                    kaldırmanız gerekir.
                  </p>
                </div>
              )}

              {onayKelimesi && (
                <div>
                  <label htmlFor="onay" className="mb-1.5 block text-sm font-medium text-slate-700">
                    Onaylamak için <code className="text-red-600">{onayKelimesi}</code> yazın
                  </label>
                  <input
                    id="onay"
                    className="girdi"
                    value={onay}
                    onChange={(e) => setOnay(e.target.value)}
                    autoComplete="off"
                  />
                </div>
              )}

              {sonuc && (
                <p
                  role="status"
                  className={`rounded-lg px-3 py-2 text-sm ${
                    sonuc.tamam ? 'bg-marka-50 text-marka-700' : 'bg-red-50 text-red-700'
                  }`}
                >
                  {sonuc.mesaj}
                </p>
              )}
            </div>

            <div className="mt-5 flex justify-end gap-2">
              <button className="dugme-ikincil" onClick={kapat} disabled={bekliyor}>
                Vazgeç
              </button>
              <button
                className={cesit === 'tehlike' ? 'dugme-tehlike' : 'dugme-birincil'}
                onClick={gonder}
                disabled={!gonderilebilir}
              >
                {bekliyor ? 'Uygulanıyor…' : etiket}
              </button>
            </div>
          </div>
        </div>
      )}
    </>
  );
}
