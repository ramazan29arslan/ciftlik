/**
 * Katilma istegi denetiminin kontrolleri (src/lib/katilma.ts).
 *
 *   npm run katilma:kontrol
 *
 * Veritabanina dokunmaz. Bu denetim gevserse baskasinin ciftligine
 * yonetici olarak girilebilir, bu yuzden her engel ayri ayri deneniyor.
 */
import { istekDenetle, kimlik } from '../src/lib/katilma';

let hata = 0;
function kontrol(ad: string, kosul: boolean, ek = '') {
  console.log(`${kosul ? '  ok  ' : 'KALDI'} ${ad}${ek ? ` — ${ek}` : ''}`);
  if (!kosul) hata++;
}

const gun = (n: number) => ({ toDate: () => new Date(Date.now() + n * 864e5) });
const gecerli = {
  istek: { farmId: 'c1', role: 'admin', requestedAt: gun(-3) } as Record<string, unknown>,
  davet: {
    farmId: 'c1',
    role: 'member',
    status: 'active',
    usedCount: 0,
    maxUses: 10,
    expiresAt: gun(4),
  } as Record<string, unknown> | undefined,
  ciftlik: { name: 'Örnek' } as Record<string, unknown> | undefined,
  davetEden: { role: 'owner' } as Record<string, unknown> | undefined,
  hesapAcik: true,
};
const engel = (degisen: Partial<typeof gecerli>) => istekDenetle({ ...gecerli, ...degisen }).engel;
const davet = (d: Record<string, unknown>) => ({ davet: { ...gecerli.davet, ...d } });

const s = istekDenetle(gecerli);
kontrol('geçerli istek onaylanabilir', s.engel === null);
kontrol('rol istekten değil davetten', s.rol === 'member', `${s.rol}`);
kontrol('onay beklerken dolan süre engel değil', engel(davet({ expiresAt: gun(-1) })) === null);
kontrol('süresiz ve sınırsız davet geçerli', engel(davet({ expiresAt: null, maxUses: null })) === null);
kontrol('yönetici daveti geçerli', engel({ davetEden: { role: 'admin' } }) === null);

for (const [ad, degisen] of [
  ['kapalı hesap', { hesapAcik: false }],
  ['olmayan çiftlik', { ciftlik: undefined }],
  ['silme kuyruğundaki çiftlik', { ciftlik: { deletedAt: gun(-1) } }],
  ['olmayan davet', { davet: undefined }],
  ['başka çiftliğin daveti', davet({ farmId: 'c2' })],
  ['iptal edilmiş davet', davet({ status: 'expired' })],
  ['süre dolduktan sonra açılmış istek', davet({ expiresAt: gun(-5) })],
  ['tarihi olmayan istek', { istek: { farmId: 'c1' } }],
  ['hakkı dolmuş davet', davet({ usedCount: 10 })],
  ['sahiplik veren davet', davet({ role: 'owner' })],
  ['yabancının oluşturduğu davet', { davetEden: undefined }],
  ['sıradan üyenin oluşturduğu davet', { davetEden: { role: 'member' } }],
] as [string, Partial<typeof gecerli>][]) {
  const e = engel(degisen);
  kontrol(`${ad} engelleniyor`, e !== null, e ?? '');
}

kontrol(
  'bozuk kimlikler eleniyor',
  ['', ' ', 'a/b', '..', 42, null, {}].every((v) => kimlik(v) === null) && kimlik('abc') === 'abc',
);

if (hata > 0) {
  console.error(`\n${hata} kontrol kaldı.`);
  process.exit(1);
}
console.log('\nHepsi geçti.');
