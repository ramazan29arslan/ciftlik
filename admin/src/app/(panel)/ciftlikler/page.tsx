import Link from 'next/link';
import { Baslik, Bos, sayi, tarih } from '@/components/ui';
import { requireSession } from '@/lib/auth';
import { ciftlikleriGetir } from '@/lib/data';

export const dynamic = 'force-dynamic';

export default async function CiftliklerSayfasi() {
  await requireSession();
  const ciftlikler = await ciftlikleriGetir();

  return (
    <>
      <Baslik baslik="Çiftlikler" alt={`${sayi(ciftlikler.length)} kayıtlı çiftlik`} />
      <div className="p-8">
        {ciftlikler.length === 0 ? (
          <Bos mesaj="Henüz çiftlik oluşturulmamış." />
        ) : (
          <div className="kart overflow-hidden">
            <div className="overflow-x-auto">
              <table className="tablo">
                <thead>
                  <tr>
                    <th>Çiftlik</th>
                    <th>Sahibi</th>
                    <th>Üye</th>
                    <th>Oluşturulma</th>
                  </tr>
                </thead>
                <tbody>
                  {ciftlikler.map((c) => (
                    <tr key={c.id}>
                      <td>
                        <Link
                          href={`/ciftlikler/${c.id}`}
                          className="font-medium hover:text-marka-700"
                        >
                          {c.name}
                        </Link>
                      </td>
                      <td>
                        {c.ownerId ? (
                          <Link
                            href={`/kullanicilar/${c.ownerId}`}
                            className="hover:text-marka-700"
                          >
                            <span className="block">{c.ownerName ?? '(isimsiz)'}</span>
                            <span className="block text-xs text-slate-500">
                              {c.ownerEmail ?? '—'}
                            </span>
                          </Link>
                        ) : (
                          <span className="text-slate-400">—</span>
                        )}
                      </td>
                      <td className="tabular-nums text-slate-600">{sayi(c.memberCount)}</td>
                      <td className="whitespace-nowrap text-slate-600">{tarih(c.createdAt)}</td>
                    </tr>
                  ))}
                </tbody>
              </table>
            </div>
          </div>
        )}
      </div>
    </>
  );
}
