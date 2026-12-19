'use client';

import Link from 'next/link';
import { usePathname, useRouter } from 'next/navigation';
import { ADMIN_ROLE_LABEL, type AdminSession } from '@/lib/types';

const BOLUMLER: { yol: string; ad: string; ikon: React.ReactNode }[] = [
  { yol: '/', ad: 'Panel', ikon: <Kutu /> },
  { yol: '/kullanicilar', ad: 'Kullanıcılar', ikon: <Kisi /> },
  { yol: '/ciftlikler', ad: 'Çiftlikler', ikon: <Ev /> },
  { yol: '/ilanlar', ad: 'İlanlar', ikon: <Etiket /> },
  { yol: '/sikayetler', ad: 'Şikayetler', ikon: <Bayrak /> },
  { yol: '/destek', ad: 'Destek', ikon: <Balon /> },
  { yol: '/mail', ad: 'Toplu mail', ikon: <Zarf /> },
  { yol: '/duyurular', ad: 'Duyurular', ikon: <Megafon /> },
  { yol: '/silinenler', ad: 'Silme kuyruğu', ikon: <Cop /> },
  { yol: '/gunluk', ad: 'İşlem günlüğü', ikon: <Liste /> },
];

export default function Kenar({ oturum }: { oturum: AdminSession }) {
  const yol = usePathname();
  const router = useRouter();

  async function cik() {
    await fetch('/api/oturum', { method: 'DELETE' });
    router.replace('/giris');
    router.refresh();
  }

  return (
    <aside className="flex w-60 shrink-0 flex-col border-r border-slate-200 bg-white">
      <div className="flex items-center gap-2.5 px-5 py-5">
        <span className="text-2xl">🚜</span>
        <div className="leading-tight">
          <p className="text-sm font-semibold text-slate-900">Çiftlik Yönetim</p>
          <p className="text-xs text-slate-500">Yönetim Paneli</p>
        </div>
      </div>

      <nav className="flex-1 space-y-0.5 px-3">
        {BOLUMLER.map((b) => {
          const etkin = b.yol === '/' ? yol === '/' : yol.startsWith(b.yol);
          return (
            <Link
              key={b.yol}
              href={b.yol}
              aria-current={etkin ? 'page' : undefined}
              className={`flex items-center gap-3 rounded-lg px-3 py-2 text-sm font-medium transition ${
                etkin
                  ? 'bg-marka-50 text-marka-700'
                  : 'text-slate-600 hover:bg-slate-50 hover:text-slate-900'
              }`}
            >
              <span className={etkin ? 'text-marka-600' : 'text-slate-400'}>{b.ikon}</span>
              {b.ad}
            </Link>
          );
        })}
      </nav>

      <div className="border-t border-slate-200 p-3">
        <div className="mb-2 px-2">
          <p className="truncate text-sm font-medium text-slate-900">
            {oturum.name ?? oturum.email}
          </p>
          <p className="text-xs text-slate-500">{ADMIN_ROLE_LABEL[oturum.role]}</p>
        </div>
        <button onClick={cik} className="dugme-ikincil w-full">
          Çıkış
        </button>
      </div>
    </aside>
  );
}

/* ── ikonlar (bagimlilik eklememek icin satir ici) ──────────── */
const ic = 'h-[18px] w-[18px]';
const ortak = {
  fill: 'none',
  stroke: 'currentColor',
  strokeWidth: 1.8,
  strokeLinecap: 'round' as const,
  strokeLinejoin: 'round' as const,
};

function Kutu() {
  return (
    <svg className={ic} viewBox="0 0 24 24" {...ortak}>
      <rect x="3" y="3" width="7" height="9" rx="1.5" />
      <rect x="14" y="3" width="7" height="5" rx="1.5" />
      <rect x="14" y="12" width="7" height="9" rx="1.5" />
      <rect x="3" y="16" width="7" height="5" rx="1.5" />
    </svg>
  );
}
function Kisi() {
  return (
    <svg className={ic} viewBox="0 0 24 24" {...ortak}>
      <circle cx="12" cy="8" r="3.5" />
      <path d="M4.5 20a7.5 7.5 0 0 1 15 0" />
    </svg>
  );
}
function Ev() {
  return (
    <svg className={ic} viewBox="0 0 24 24" {...ortak}>
      <path d="M3 10.5 12 4l9 6.5" />
      <path d="M5.5 9.5V20h13V9.5" />
      <path d="M10 20v-5h4v5" />
    </svg>
  );
}
function Etiket() {
  return (
    <svg className={ic} viewBox="0 0 24 24" {...ortak}>
      <path d="M3 12.5V4h8.5L21 13.5 13.5 21 3 12.5Z" />
      <circle cx="7.5" cy="8" r="1.2" />
    </svg>
  );
}
function Bayrak() {
  return (
    <svg className={ic} viewBox="0 0 24 24" {...ortak}>
      <path d="M5 21V4M5 4h11l-2 3.5L16 11H5" />
    </svg>
  );
}
function Balon() {
  return (
    <svg className={ic} viewBox="0 0 24 24" {...ortak}>
      <path d="M20 12a8 8 0 0 1-11.6 7.1L4 20l1-4.3A8 8 0 1 1 20 12Z" />
    </svg>
  );
}
function Zarf() {
  return (
    <svg className={ic} viewBox="0 0 24 24" {...ortak}>
      <rect x="3" y="5" width="18" height="14" rx="2" />
      <path d="m3.5 7 8.5 6 8.5-6" />
    </svg>
  );
}
function Megafon() {
  return (
    <svg className={ic} viewBox="0 0 24 24" {...ortak}>
      <path d="M4 10v4h3l7 4V6l-7 4H4Z" />
      <path d="M18 9.5a3.5 3.5 0 0 1 0 5" />
    </svg>
  );
}
function Cop() {
  return (
    <svg className={ic} viewBox="0 0 24 24" {...ortak}>
      <path d="M4 7h16M9 7V5h6v2M6 7l1 13h10l1-13" />
      <path d="M10 11v6M14 11v6" />
    </svg>
  );
}
function Liste() {
  return (
    <svg className={ic} viewBox="0 0 24 24" {...ortak}>
      <path d="M8 6h12M8 12h12M8 18h12M4 6h.01M4 12h.01M4 18h.01" />
    </svg>
  );
}
