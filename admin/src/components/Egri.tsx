import { sayi } from './ui';

/**
 * Basit sutun grafigi. Grafik kutuphanesi eklemiyorum: tek bir egri
 * icin 50 kB javascript indirmek mantiksiz, CSS yetiyor.
 */
export default function Egri({ veri }: { veri: { gun: string; sayi: number }[] }) {
  const enYuksek = Math.max(1, ...veri.map((v) => v.sayi));
  const toplam = veri.reduce((t, v) => t + v.sayi, 0);

  return (
    <div className="kart p-5">
      <div className="flex items-baseline justify-between">
        <p className="text-xs font-medium uppercase tracking-wide text-slate-500">
          Son 14 gün — yeni kayıt
        </p>
        <p className="text-sm font-semibold tabular-nums text-slate-700">
          {sayi(toplam)} toplam
        </p>
      </div>

      <div className="mt-4 flex h-28 items-end gap-1.5">
        {veri.map((v) => {
          const gun = new Date(v.gun);
          const etiket = gun.toLocaleDateString('tr-TR', { day: 'numeric', month: 'short' });
          return (
            <div key={v.gun} className="group relative flex flex-1 flex-col items-center gap-1">
              <div
                className="w-full rounded-t bg-marka-500 transition group-hover:bg-marka-600"
                style={{ height: `${Math.max(3, (v.sayi / enYuksek) * 100)}%` }}
                role="img"
                aria-label={`${etiket}: ${v.sayi} kayıt`}
              />
              <span className="pointer-events-none absolute -top-7 hidden whitespace-nowrap rounded bg-slate-900 px-2 py-1 text-xs text-white group-hover:block">
                {etiket}: {sayi(v.sayi)}
              </span>
            </div>
          );
        })}
      </div>

      <div className="mt-2 flex justify-between text-xs text-slate-400">
        <span>
          {new Date(veri[0].gun).toLocaleDateString('tr-TR', {
            day: 'numeric',
            month: 'short',
          })}
        </span>
        <span>bugün</span>
      </div>
    </div>
  );
}
