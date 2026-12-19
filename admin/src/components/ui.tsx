import Link from 'next/link';

export function Baslik({
  baslik,
  alt,
  sag,
}: {
  baslik: string;
  alt?: string;
  sag?: React.ReactNode;
}) {
  return (
    <header className="flex flex-wrap items-center justify-between gap-3 border-b border-slate-200 bg-white px-8 py-5">
      <div>
        <h1 className="text-lg font-semibold text-slate-900">{baslik}</h1>
        {alt && <p className="mt-0.5 text-sm text-slate-500">{alt}</p>}
      </div>
      {sag}
    </header>
  );
}

export function Istatistik({
  etiket,
  deger,
  alt,
  renk = 'marka',
}: {
  etiket: string;
  deger: number | string;
  alt?: string;
  renk?: 'marka' | 'vurgu' | 'kirmizi' | 'notr';
}) {
  const renkler = {
    marka: 'text-marka-600',
    vurgu: 'text-vurgu-600',
    kirmizi: 'text-red-600',
    notr: 'text-slate-700',
  } as const;

  return (
    <div className="kart p-5">
      <p className="text-xs font-medium uppercase tracking-wide text-slate-500">{etiket}</p>
      <p className={`mt-2 text-3xl font-semibold tabular-nums ${renkler[renk]}`}>{deger}</p>
      {alt && <p className="mt-1 text-xs text-slate-500">{alt}</p>}
    </div>
  );
}

const ROZET_RENK: Record<string, string> = {
  yesil: 'bg-marka-50 text-marka-700',
  sari: 'bg-amber-50 text-amber-700',
  kirmizi: 'bg-red-50 text-red-700',
  mavi: 'bg-blue-50 text-blue-700',
  gri: 'bg-slate-100 text-slate-600',
};

export function Rozet({
  children,
  renk = 'gri',
}: {
  children: React.ReactNode;
  renk?: keyof typeof ROZET_RENK;
}) {
  return <span className={`rozet ${ROZET_RENK[renk]}`}>{children}</span>;
}

export function Bos({ mesaj }: { mesaj: string }) {
  return (
    <div className="kart flex flex-col items-center justify-center gap-2 px-6 py-16 text-center">
      <span className="text-3xl opacity-40">📭</span>
      <p className="text-sm text-slate-500">{mesaj}</p>
    </div>
  );
}

export function Satir({ etiket, children }: { etiket: string; children: React.ReactNode }) {
  return (
    <div className="flex items-start justify-between gap-6 border-b border-slate-100 py-2.5 last:border-0">
      <span className="shrink-0 text-sm text-slate-500">{etiket}</span>
      <span className="min-w-0 break-words text-right text-sm font-medium text-slate-900">
        {children}
      </span>
    </div>
  );
}

export function GeriLink({ href, children }: { href: string; children: React.ReactNode }) {
  return (
    <Link href={href} className="text-sm text-marka-600 hover:text-marka-700 hover:underline">
      ← {children}
    </Link>
  );
}

/** Tarihleri her yerde ayni bicimde goster. */
export function tarih(iso: string | null, saatli = false): string {
  if (!iso) return '—';
  const d = new Date(iso);
  if (Number.isNaN(d.getTime())) return '—';
  return d.toLocaleDateString('tr-TR', {
    day: '2-digit',
    month: 'short',
    year: 'numeric',
    ...(saatli ? { hour: '2-digit', minute: '2-digit' } : {}),
  });
}

export function sayi(n: number): string {
  return n.toLocaleString('tr-TR');
}

export function para(n: number | null): string {
  if (n === null) return '—';
  return n.toLocaleString('tr-TR', { style: 'currency', currency: 'TRY', maximumFractionDigits: 0 });
}
