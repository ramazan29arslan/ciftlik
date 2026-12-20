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
    <header className="sticky top-0 z-20 flex flex-wrap items-center justify-between gap-3 border-b border-white/10 bg-slate-950/50 py-5 pl-16 pr-4 backdrop-blur-xl sm:pr-6 lg:px-8">
      <div>
        <h1 className="text-lg font-semibold tracking-tight text-white">{baslik}</h1>
        {alt && <p className="mt-0.5 text-sm text-slate-400">{alt}</p>}
      </div>
      {sag}
    </header>
  );
}

const ISTATISTIK_RENK = {
  marka: { metin: 'text-marka-300', isik: 'rgba(94,154,99,.35)' },
  vurgu: { metin: 'text-vurgu-300', isik: 'rgba(245,127,23,.35)' },
  kirmizi: { metin: 'text-red-300', isik: 'rgba(239,68,68,.35)' },
  notr: { metin: 'text-slate-100', isik: 'rgba(148,163,184,.28)' },
} as const;

/**
 * Sayi karosu. `href` verilirse tiklanabilir olur ve o sayinin arkasindaki
 * kayitlara goturur — paneldeki her sayinin bir karsiligi olmali.
 */
export function Istatistik({
  etiket,
  deger,
  alt,
  renk = 'marka',
  href,
  simge,
}: {
  etiket: string;
  deger: number | string;
  alt?: string;
  renk?: keyof typeof ISTATISTIK_RENK;
  href?: string;
  simge?: React.ReactNode;
}) {
  const r = ISTATISTIK_RENK[renk];

  const icerik = (
    <>
      {/* Karonun sol ustunde renkli isik sizintisi */}
      <span
        aria-hidden
        className="pointer-events-none absolute -left-6 -top-10 h-28 w-28 rounded-full blur-2xl"
        style={{ background: r.isik }}
      />
      <div className="relative flex items-start justify-between gap-3">
        <div className="min-w-0">
          <p className="text-xs font-medium uppercase tracking-wider text-slate-400">{etiket}</p>
          <p className={`mt-2 text-3xl font-semibold tabular-nums ${r.metin}`}>{deger}</p>
          {alt && <p className="mt-1 text-xs text-slate-400">{alt}</p>}
        </div>
        {simge && <span className="shrink-0 text-slate-500">{simge}</span>}
      </div>
      {href && (
        <span className="relative mt-3 inline-flex items-center gap-1 text-xs text-slate-400 transition group-hover:text-slate-200">
          Ayrıntı
          <span className="transition group-hover:translate-x-0.5">›</span>
        </span>
      )}
    </>
  );

  if (!href) return <div className="kart overflow-hidden p-5">{icerik}</div>;

  return (
    <Link href={href} className="kart-tiklanir group block overflow-hidden p-5">
      {icerik}
    </Link>
  );
}

const ROZET_RENK: Record<string, string> = {
  yesil: 'border-marka-400/30 bg-marka-400/15 text-marka-200',
  sari: 'border-amber-400/30 bg-amber-400/15 text-amber-200',
  kirmizi: 'border-red-400/30 bg-red-400/15 text-red-200',
  mavi: 'border-sky-400/30 bg-sky-400/15 text-sky-200',
  mor: 'border-violet-400/30 bg-violet-400/15 text-violet-200',
  gri: 'border-white/15 bg-white/10 text-slate-300',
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
    <div className="kart flex flex-col items-center justify-center gap-3 px-6 py-16 text-center">
      <span className="text-3xl opacity-30">📭</span>
      <p className="text-sm text-slate-400">{mesaj}</p>
    </div>
  );
}

export function Satir({ etiket, children }: { etiket: string; children: React.ReactNode }) {
  return (
    <div className="flex items-start justify-between gap-6 border-b border-white/[0.07] py-2.5 last:border-0">
      <span className="shrink-0 text-sm text-slate-400">{etiket}</span>
      <span className="min-w-0 break-words text-right text-sm font-medium text-slate-100">
        {children}
      </span>
    </div>
  );
}

export function GeriLink({ href, children }: { href: string; children: React.ReactNode }) {
  return (
    <Link href={href} className="text-sm text-marka-300 transition hover:text-marka-200">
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
