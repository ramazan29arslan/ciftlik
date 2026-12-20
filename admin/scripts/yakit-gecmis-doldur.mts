/**
 * Yakit fiyati gecmisini Petrol Ofisi arsivinden geriye donuk doldurur.
 *
 * Gunluk guncelleme `/api/yakit` ile ana fiyat sayfasindan geliyor; bu betik
 * yalnizca bir kez (ya da bir bosluk olusursa tekrar) calistirilmak icin.
 *
 *   npx tsx scripts/yakit-gecmis-doldur.mts [--yil 10] [--il KONYA] [--deneme]
 *
 * --deneme  Firestore'a yazmaz, yalnizca ne yazacagini soyler.
 * --il      Tek il doldurur (uygulamadaki anahtar: KONYA, SANLIURFA...).
 *
 * Yeniden calistirilabilir: her il kendi belgesine merge ile yaziyor, ayni
 * gun tekrar gelirse uzerine ayni degeri yaziyor. Yarida kalirsa kaldigi
 * yerden degil bastan baslar ama tamamlananlari bozmaz.
 */
import { setTimeout as bekle } from 'node:timers/promises';
import { adminDb } from '../src/lib/firebase-admin';
import { ilBelgeAnahtari } from '../src/lib/yakit';
import { arsivCek, ilceleriGetir, merkezIlce } from '../src/lib/yakit-arsiv';

const FIYAT_SAYFASI = 'https://www.petrolofisi.com.tr/akaryakit-fiyatlari';

/** Kaynagi yormayalim: istekler arasi bekleme. */
const BEKLEME_MS = 700;

/** Panelin gunluk yazdigi yer ile ayni. */
const GECMIS = { koleksiyon: 'yakitFiyatlari', belge: 'gecmis', alt: 'iller' };

interface Secenekler {
  yil: number;
  il: string | null;
  deneme: boolean;
}

function secenekleriOku(argv: string[]): Secenekler {
  const al = (ad: string) => {
    const i = argv.indexOf(ad);
    return i >= 0 ? argv[i + 1] : null;
  };
  return {
    yil: Number.parseInt(al('--yil') ?? '10', 10),
    il: al('--il'),
    deneme: argv.includes('--deneme'),
  };
}

/** Fiyat sayfasindaki il listesi: { cityId -> ad }. */
async function illeriGetir(): Promise<[string, string][]> {
  const yanit = await fetch(FIYAT_SAYFASI, {
    headers: { 'User-Agent': 'ciftlik-yonetim/1.0 (fuel price backfill)' },
    cache: 'no-store',
  });
  if (!yanit.ok) throw new Error(`Fiyat sayfası HTTP ${yanit.status}`);

  const html = await yanit.text();
  const blok = /filter_CityId[\s\S]*?<\/select>/.exec(html);
  if (!blok) throw new Error('İl listesi bulunamadı; sayfa değişmiş olabilir.');

  const iller: [string, string][] = [];
  for (const m of blok[0].matchAll(/<option value="(\d+)"[^>]*>\s*([^<]+?)\s*</g)) {
    iller.push([m[1], m[2]]);
  }
  if (iller.length < 70) {
    throw new Error(`Yalnızca ${iller.length} il bulundu; sayfa değişmiş olabilir.`);
  }
  return iller;
}

/** [baslangic, bitis] cifti olarak yillik dilimler. */
function yilDilimleri(yilSayisi: number): [string, string][] {
  const bugun = new Date();
  const dilimler: [string, string][] = [];

  for (let i = 0; i < yilSayisi; i++) {
    const bitis = new Date(bugun);
    bitis.setFullYear(bitis.getFullYear() - i);
    const baslangic = new Date(bitis);
    baslangic.setFullYear(baslangic.getFullYear() - 1);
    baslangic.setDate(baslangic.getDate() + 1);
    dilimler.push([iso(baslangic), iso(bitis)]);
  }
  return dilimler;
}

const iso = (d: Date) => d.toISOString().slice(0, 10);

async function main() {
  const se = secenekleriOku(process.argv.slice(2));
  console.log(
    `Yakıt geçmişi dolduruluyor — ${se.yil} yıl` +
      (se.il ? `, yalnızca ${se.il}` : '') +
      (se.deneme ? ' (DENEME, yazılmayacak)' : ''),
  );

  const iller = await illeriGetir();
  const dilimler = yilDilimleri(se.yil);
  console.log(`${iller.length} il, ${dilimler.length} yıllık dilim\n`);

  const kok = adminDb
    .collection(GECMIS.koleksiyon)
    .doc(GECMIS.belge)
    .collection(GECMIS.alt);

  let yazilan = 0;
  const atlanan: string[] = [];

  for (const [cityId, ilAdi] of iller) {
    const anahtar = ilBelgeAnahtari(ilAdi);
    if (se.il && anahtar !== se.il.toUpperCase()) continue;

    try {
      const ilceler = await ilceleriGetir(cityId);
      await bekle(BEKLEME_MS);

      const districtId = merkezIlce(cityId, ilceler, ilAdi);
      if (!districtId) {
        atlanan.push(`${anahtar}: ilçe yok`);
        continue;
      }

      const gunler: Record<string, { b: number | null; m: number | null; l: number | null }> = {};
      for (const [bas, bit] of dilimler) {
        const kayitlar = await arsivCek(cityId, districtId, bas, bit);
        for (const g of kayitlar) {
          gunler[g.tarih] = { b: g.benzin, m: g.motorin, l: g.lpg };
        }
        await bekle(BEKLEME_MS);
      }

      const adet = Object.keys(gunler).length;
      if (adet === 0) {
        atlanan.push(`${anahtar}: kayıt gelmedi`);
        console.log(`  ${anahtar.padEnd(16)} — kayıt yok, atlandı`);
        continue;
      }

      if (!se.deneme) {
        await kok.doc(anahtar).set({ gunler }, { merge: true });
      }

      yazilan++;
      const tarihler = Object.keys(gunler).sort();
      console.log(
        `  ${anahtar.padEnd(16)} ${String(adet).padStart(5)} gün  ` +
          `${tarihler[0]} → ${tarihler[tarihler.length - 1]}  (ilçe ${ilceler[districtId]})`,
      );
    } catch (e) {
      // Tek bir il patlarsa butun doldurma durmasin; sonunda listeleniyor.
      atlanan.push(`${anahtar}: ${(e as Error).message}`);
      console.log(`  ${anahtar.padEnd(16)} — HATA: ${(e as Error).message}`);
    }
  }

  console.log(`\n${yazilan} il yazıldı.`);
  if (atlanan.length > 0) {
    console.log(`${atlanan.length} il atlandı:`);
    for (const a of atlanan) console.log(`  - ${a}`);
  }
  process.exit(atlanan.length > 0 ? 1 : 0);
}

main();
