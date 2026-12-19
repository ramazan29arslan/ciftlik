import Kenar from '@/components/Kenar';
import { requireSession } from '@/lib/auth';

export default async function PanelLayout({ children }: { children: React.ReactNode }) {
  const oturum = await requireSession();

  return (
    <div className="flex min-h-screen">
      <Kenar oturum={oturum} />
      <main className="min-w-0 flex-1">{children}</main>
    </div>
  );
}
