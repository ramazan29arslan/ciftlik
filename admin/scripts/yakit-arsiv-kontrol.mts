/**
 * Arsiv ayristiricisinin kontrolleri.
 *
 *   npx tsx scripts/yakit-arsiv-kontrol.mts
 *
 * Fikstur gercek bir `/Fuel/Search` yanitindan alindi (Ankara, Aralik 2026).
 * Ag erisimi yok: PO sayfasini degistirirse bu kontroller gecmeye devam
 * eder ama `yakit-gecmis-doldur` bos doner — kirilma oradan anlasilir.
 */
import { readFileSync } from 'node:fs';
import { fileURLToPath } from 'node:url';
import { dirname, join } from 'node:path';
import { arsivOku, merkezIlce } from '../src/lib/yakit-arsiv';

const burasi = dirname(fileURLToPath(import.meta.url));

let hata = 0;
function kontrol(ad: string, kosul: boolean, ek = '') {
  console.log(`${kosul ? '  ok  ' : 'KALDI'} ${ad}${ek ? ` — ${ek}` : ''}`);
  if (!kosul) hata++;
}

const html = readFileSync(
  join(burasi, 'fixtures', 'yakit-arsiv-ankara.html'),
  'utf8',
);
const gunler = arsivOku(html);

kontrol('19 satır ayrıştırıldı', gunler.length === 19, `${gunler.length}`);
kontrol('en yeni gün 2026-12-19', gunler[0]?.tarih === '2026-12-19');
kontrol(
  'tarihler ISO biçimde',
  gunler.every((g) => /^\d{4}-\d{2}-\d{2}$/.test(g.tarih)),
);

// Ana fiyat sayfasındaki Ankara değerleriyle birebir aynı olmalı:
// benzin 76,00 / motorin 87,10 / LPG 46,59. Tutmazsa yanlış sütun okunuyor.
const ilk = gunler[0];
kontrol('benzin 76,00', ilk.benzin === 76, `${ilk.benzin}`);
kontrol('motorin 87,10 — V/Pro Diesel değil', ilk.motorin === 87.1, `${ilk.motorin}`);
kontrol('LPG 46,59', ilk.lpg === 46.59, `${ilk.lpg}`);

kontrol('motorin hiçbir günde boş değil', gunler.every((g) => g.motorin !== null));
kontrol(
  'fiyatlar makul aralıkta',
  gunler.every((g) =>
    [g.benzin, g.motorin, g.lpg].every((d) => d === null || (d > 0.5 && d < 500)),
  ),
);

// 2016'da satılan motorin "V/Pro Diesel" sütunundaydı; V/Max boştu.
const eskiSatir = `<tr><td>25.12.2016</td>
  <td><span class="with-tax">5.23</span></td>
  <td><span class="with-tax">4.50</span></td>
  <td><span class="with-tax">-</span></td>
  <td><span class="with-tax">3.74</span></td>
  <td><span class="with-tax">2.67</span></td>
  <td><span class="with-tax">2.51</span></td>
  <td><span class="with-tax">-</span></td></tr>`;
const eski = arsivOku(eskiSatir)[0];
kontrol('eski kayıtta motorin V/Pro sütunundan okunur', eski?.motorin === 4.5, `${eski?.motorin}`);
kontrol('eski kayıtta benzin doğru', eski?.benzin === 5.23);
kontrol('eski kayıtta LPG boş', eski?.lpg === null);

kontrol('boş html boş sonuç', arsivOku('').length === 0);
kontrol('alakasız html boş sonuç', arsivOku('<table><tr><td>selam</td></tr></table>').length === 0);

kontrol('merkez ilçe kimlik düzeninden bulunur',
  merkezIlce('06', { '00617': 'AKYURT', '00600': 'ANKARA' }, 'Ankara') === '00600');
kontrol('düzen tutmazsa ada göre bulunur',
  merkezIlce('99', { '09912': 'KONYA', '09913': 'EREGLI' }, 'Konya') === '09912');
kontrol('hiçbiri tutmazsa ilk ilçe',
  merkezIlce('99', { '09977': 'BILINMEYEN' }, 'Konya') === '09977');
kontrol('ilçe yoksa null', merkezIlce('99', {}, 'Konya') === null);

console.log(hata === 0 ? '\nHepsi geçti.' : `\n${hata} kontrol kaldı.`);
process.exit(hata === 0 ? 0 : 1);
