'use client';

import { useEffect, useState, useTransition } from 'react';
import {
  MAIL_HEDEF_ADI,
  aliciSayisi,
  topluMailAt,
  type MailHedefi,
  type Sonuc,
} from '@/lib/actions';

const HEDEFLER: MailHedefi[] = ['hepsi', 'ciftlikSahipleri', 'ilanVerenler'];

export default function Yazac() {
  const [hedef, setHedef] = useState<MailHedefi>('hepsi');
  const [konu, setKonu] = useState('');
  const [metin, setMetin] = useState('');
  const [sayi, setSayi] = useState<number | null>(null);
  const [onayAcik, setOnayAcik] = useState(false);
  const [sonuc, setSonuc] = useState<Sonuc | null>(null);
  const [bekliyor, basla] = useTransition();

  // Hedef degisince kac kisiye gidecegini gosterelim: "hepsi"ne basmadan
  // once kac kisi oldugunu gormek onemli.
  useEffect(() => {
    let iptal = false;
    setSayi(null);
    aliciSayisi(hedef).then((n) => {
      if (!iptal) setSayi(n);
    });
    return () => {
      iptal = true;
    };
  }, [hedef]);

  const hazir = konu.trim().length >= 3 && metin.trim().length >= 20 && !bekliyor;

  function gonder() {
    basla(async () => {
      const s = await topluMailAt(konu, metin, hedef);
      setSonuc(s);
      setOnayAcik(false);
      if (s.tamam) {
        setKonu('');
        setMetin('');
      }
    });
  }

  return (
    <div className="kart space-y-4 p-6">
      <div>
        <label className="mb-1.5 block text-sm font-medium text-slate-700">Kimlere</label>
        <div className="flex flex-wrap gap-2">
          {HEDEFLER.map((h) => (
            <button
              key={h}
              onClick={() => setHedef(h)}
              className={`rounded-lg border px-3 py-2 text-sm font-medium transition ${
                hedef === h
                  ? 'border-marka-600 bg-marka-50 text-marka-700'
                  : 'border-slate-300 bg-white text-slate-600 hover:bg-slate-50'
              }`}
            >
              {MAIL_HEDEF_ADI[h]}
            </button>
          ))}
        </div>
        <p className="mt-2 text-sm text-slate-500">
          {sayi === null ? 'Alıcı sayısı hesaplanıyor…' : `${sayi} kişiye gidecek.`}{' '}
          <span className="text-slate-400">
            Hesabı kapalı olanlar ve listeden çıkmış olanlar hariç.
          </span>
        </p>
      </div>

      <div>
        <label htmlFor="konu" className="mb-1.5 block text-sm font-medium text-slate-700">
          Konu
        </label>
        <input
          id="konu"
          className="girdi"
          value={konu}
          onChange={(e) => setKonu(e.target.value)}
          maxLength={200}
        />
      </div>

      <div>
        <label htmlFor="metin" className="mb-1.5 block text-sm font-medium text-slate-700">
          Mesaj
        </label>
        <textarea
          id="metin"
          rows={10}
          className="girdi resize-y"
          placeholder="Düz metin yazın. Boş satır bırakarak paragraf ayırabilirsiniz."
          value={metin}
          onChange={(e) => setMetin(e.target.value)}
          maxLength={10000}
        />
        <p className="mt-1 text-xs text-slate-500">
          Metin düz yazı olarak gönderilir; HTML yazarsanız olduğu gibi görünür, çalışmaz.
          Alt bilgiye listeden çıkma bağlantısı otomatik eklenir.
        </p>
      </div>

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

      <div className="flex justify-end">
        <button className="dugme-birincil" disabled={!hazir} onClick={() => setOnayAcik(true)}>
          Gönder
        </button>
      </div>

      {onayAcik && (
        <div
          className="fixed inset-0 z-50 flex items-center justify-center bg-slate-900/50 p-4"
          role="dialog"
          aria-modal="true"
        >
          <div className="w-full max-w-md rounded-xl bg-white p-6 shadow-yukari">
            <h3 className="text-base font-semibold text-slate-900">Gönderimi onaylayın</h3>
            <p className="mt-2 text-sm text-slate-600">
              <strong>{sayi ?? '?'}</strong> kişiye &quot;{konu}&quot; konulu e-posta
              gönderilecek. Gönderilen mail geri alınamaz.
            </p>
            <div className="mt-5 flex justify-end gap-2">
              <button className="dugme-ikincil" onClick={() => setOnayAcik(false)}>
                Vazgeç
              </button>
              <button className="dugme-birincil" onClick={gonder} disabled={bekliyor}>
                {bekliyor ? 'Gönderiliyor…' : 'Gönder'}
              </button>
            </div>
          </div>
        </div>
      )}
    </div>
  );
}
