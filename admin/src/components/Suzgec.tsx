'use client';

import { useSearchParams } from 'next/navigation';

/**
 * Gosterge panelindeki sayilar listelere `?suzgec=` ile bagli.
 * Boylece bir karoya basinca o sayiyi olusturan kayitlar aciliyor.
 */
export function baslangicSuzgeci<T extends string>(
  parametre: string | null,
  gecerliler: readonly T[],
  varsayilan: T,
): T {
  return (gecerliler as readonly string[]).includes(parametre ?? '')
    ? (parametre as T)
    : varsayilan;
}

export function useSuzgecParametresi(): string | null {
  return useSearchParams().get('suzgec');
}

export function SuzgecDugmeleri<T extends string>({
  secenekler,
  secili,
  degisti,
}: {
  secenekler: readonly (readonly [T, string])[];
  secili: T;
  degisti: (d: T) => void;
}) {
  return (
    <div className="flex gap-1 rounded-xl border border-white/10 bg-white/[0.06] p-1 backdrop-blur">
      {secenekler.map(([deger, etiket]) => (
        <button
          key={deger}
          onClick={() => degisti(deger)}
          aria-pressed={secili === deger}
          className={`rounded-lg px-3 py-1.5 text-sm font-medium transition duration-200 ${
            secili === deger
              ? 'bg-marka-500/80 text-white shadow-[0_4px_14px_-4px_rgba(46,125,50,.9)]'
              : 'text-slate-400 hover:bg-white/[0.07] hover:text-slate-100'
          }`}
        >
          {etiket}
        </button>
      ))}
    </div>
  );
}
