import { Baslik, Bos, Rozet, tarih } from '@/components/ui';
import { requireSession } from '@/lib/auth';
import { gunlugeBak } from '@/lib/data';

export const dynamic = 'force-dynamic';

const ISLEM_ADI: Record<string, string> = {
  'user.disable': 'Hesap engellendi',
  'user.enable': 'Engel kaldırıldı',
  'user.delete': 'Hesap silindi',
  'user.restore': 'Hesap geri alındı',
  'user.warn': 'Uyarı gönderildi',
  'user.restrict': 'Kısıtlama kondu',
  'user.suspend': 'Hesap askıya alındı',
  'user.role': 'Panel yetkisi değişti',
  'listing.hide': 'İlan yayından kaldırıldı',
  'listing.restore': 'İlan geri alındı',
  'listing.delete': 'İlan silindi',
  'farm.delete': 'Çiftlik silindi',
  'farm.join.approve': 'Katılma isteği onaylandı',
  'farm.join.reject': 'Katılma isteği reddedildi',
  'mail.send': 'Toplu mail gönderildi',
  'announcement.publish': 'Duyuru yayınlandı',
  'feedback.reply': 'Destek mesajı cevaplandı',
  'report.resolve': 'Şikayet sonuçlandırıldı',
};

function renk(islem: string): 'kirmizi' | 'sari' | 'mavi' | 'gri' {
  if (islem.endsWith('.delete') || islem.endsWith('.disable') || islem.endsWith('.suspend'))
    return 'kirmizi';
  if (islem.endsWith('.warn') || islem.endsWith('.restrict') || islem.endsWith('.hide'))
    return 'sari';
  if (islem.startsWith('mail.') || islem.startsWith('announcement.')) return 'mavi';
  return 'gri';
}

export default async function GunlukSayfasi() {
  await requireSession();
  const kayitlar = await gunlugeBak();

  return (
    <>
      <Baslik
        baslik="İşlem günlüğü"
        alt="Panelden yapılan her değişiklik burada; kayıtlar silinemez"
      />
      <div className="p-4 sm:p-6 lg:p-8">
        {kayitlar.length === 0 ? (
          <Bos mesaj="Henüz panelden bir işlem yapılmamış." />
        ) : (
          <div className="kart overflow-hidden">
            <div className="overflow-x-auto">
              <table className="tablo">
                <thead>
                  <tr>
                    <th>Zaman</th>
                    <th>İşlem</th>
                    <th>Hedef</th>
                    <th>Gerekçe</th>
                    <th>Yönetici</th>
                  </tr>
                </thead>
                <tbody>
                  {kayitlar.map((g) => (
                    <tr key={g.id}>
                      <td className="whitespace-nowrap text-slate-300">{tarih(g.at, true)}</td>
                      <td>
                        <Rozet renk={renk(g.action)}>{ISLEM_ADI[g.action] ?? g.action}</Rozet>
                      </td>
                      <td>
                        <code className="rounded bg-white/10 px-1.5 py-0.5 text-xs">
                          {g.targetType}/{g.targetId}
                        </code>
                      </td>
                      <td className="max-w-xs text-slate-300">{g.reason ?? '—'}</td>
                      <td className="whitespace-nowrap text-slate-300">
                        {g.adminEmail ?? '—'}
                      </td>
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
