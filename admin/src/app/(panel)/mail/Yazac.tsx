'use client';

import { useEffect, useState, useTransition } from 'react';
import { aliciSayisi, topluMailAt, type Sonuc } from '@/lib/actions';
import { MAIL_HEDEF_ADI, type MailHedefi } from '@/lib/types';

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
        <label className="mb-1.5 block text-sm font-medium text-slate-200">Kimlere</label>
        <div className="flex flex-wrap gap-2">
          {HEDEFLER.map((h) => (
            <button
              key={h}
              onClick={() => setHedef(h)}
              className={`rounded-lg border px-3 py-2 text-sm font-medium transition ${
                hedef === h
                  ? 'border-marka-600 bg-marka-400/15 text-marka-300'
                  : 'border-white/15 bg-white/[0.06] text-slate-300 hover:bg-white/[0.04]'
              }`}
            >
              {MAIL_HEDEF_ADI[h]}
            </button>
          ))}
        </div>
        <p className="mt-2 text-sm text-slate-400">
          {sayi === null ? 'Alıcı sayısı hesaplanıyor…' : `${sayi} kişiye gidecek.`}{' '}
          <span className="text-slate-400">
            Hesabı kapalı olanlar ve listeden çıkmış olanlar hariç.
          </span>
        </p>
      </div>

      <div>
        <label htmlFor="konu" className="mb-1.5 block text-sm font-medium text-slate-200">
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
        <label htmlFor="metin" className="mb-1.5 block text-sm font-medium text-slate-200">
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
        <p className="mt-1 text-xs text-slate-400">
          Metin düz yazı olarak gönderilir; HTML yazarsanız olduğu gibi görünür, çalışmaz.
          Alt bilgiye listeden çıkma bağlantısı otomatik eklenir.
        </p>
      </div>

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
          <div className="w-full max-w-md rounded-xl bg-white/[0.06] p-6 shadow-yukari">
            <h3 className="text-base font-semibold text-slate-100">Gönderimi onaylayın</h3>
            <p className="mt-2 text-sm text-slate-300">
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
