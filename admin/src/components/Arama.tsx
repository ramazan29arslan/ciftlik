'use client';

import { useState } from 'react';

/**
 * Istemci tarafi filtre. Firestore metin aramada zayif oldugu icin
 * liste zaten tumuyle sunucudan geliyor ve burada suzuluyor.
 * Kullanici sayisi binleri asarsa sunucu tarafi aramaya gecilmeli.
 */
export function AramaKutusu({
  yerTutucu,
  onDegisti,
}: {
  yerTutucu: string;
  onDegisti: (deger: string) => void;
}) {
  const [deger, setDeger] = useState('');
  return (
    <div className="relative">
      <span className="pointer-events-none absolute left-3 top-1/2 -translate-y-1/2 text-slate-400">
        ⌕
      </span>
      <input
        type="search"
        className="girdi pl-8"
        placeholder={yerTutucu}
        value={deger}
        onChange={(e) => {
          setDeger(e.target.value);
          onDegisti(e.target.value);
        }}
      />
    </div>
  );
}
