'use client';

import { useRouter } from 'next/navigation';
import { useState, useTransition } from 'react';
import { createPortal } from 'react-dom';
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

      {/* body'ye tasiniyor: .kart'taki backdrop-filter, icindeki "fixed"
          ogeyi ekrana degil karta gore konumlandiriyor. Pencere kartin
          icinde aciliyor, onay dugmesi alttaki kartin altinda kaliyordu. */}
      {acik && createPortal(
        <div
          className="fixed inset-0 z-50 flex items-center justify-center bg-slate-950/70 p-4 backdrop-blur-sm"
          role="dialog"
          aria-modal="true"
          aria-labelledby="islem-baslik"
        >
          <div className="w-full max-w-md rounded-2xl border border-white/15 bg-slate-900/90 p-6 shadow-cam-yukari backdrop-blur-2xl">
            <h3 id="islem-baslik" className="text-base font-semibold text-slate-100">
              {baslik}
            </h3>
            <p className="mt-1.5 text-sm text-slate-300">{aciklama}</p>

            <div className="mt-4 space-y-3">
              <div>
                <label
                  htmlFor="gerekce"
                  className="mb-1.5 block text-sm font-medium text-slate-200"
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
                  <label htmlFor="gun" className="mb-1.5 block text-sm font-medium text-slate-200">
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
                  <p className="mt-1 text-xs text-slate-400">
                    Süre dolunca askı kendiliğinden kalkmaz; silinenler sayfasından
                    kaldırmanız gerekir.
                  </p>
                </div>
              )}

              {onayKelimesi && (
                <div>
                  <label htmlFor="onay" className="mb-1.5 block text-sm font-medium text-slate-200">
                    Onaylamak için <code className="text-red-300">{onayKelimesi}</code> yazın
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
                    sonuc.tamam ? 'bg-marka-400/15 text-marka-300' : 'bg-red-400/15 text-red-200'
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
        </div>,
        document.body,
      )}
    </>
  );
}
