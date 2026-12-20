import Kenar from '@/components/Kenar';
import { requireSession } from '@/lib/auth';

export default async function PanelLayout({ children }: { children: React.ReactNode }) {
  const oturum = await requireSession();

  return (
    <div className="relative flex min-h-screen">
      {/* Zeminde yavasca suzulen renk bulutlari. Sabit ve etkilesimsiz. */}
      <div aria-hidden className="pointer-events-none fixed inset-0 -z-10 overflow-hidden">
        <div className="aurora absolute -left-40 -top-40 h-[34rem] w-[34rem] rounded-full bg-marka-500/25 blur-[120px]" />
        <div
          className="aurora absolute -right-32 top-1/4 h-[28rem] w-[28rem] rounded-full bg-cyan-500/20 blur-[120px]"
          style={{ animationDelay: '-8s' }}
        />
        <div
          className="aurora absolute bottom-0 left-1/3 h-[26rem] w-[26rem] rounded-full bg-vurgu-500/15 blur-[130px]"
          style={{ animationDelay: '-16s' }}
        />
      </div>

      <Kenar oturum={oturum} />
      <main className="min-w-0 flex-1">{children}</main>
    </div>
  );
}
