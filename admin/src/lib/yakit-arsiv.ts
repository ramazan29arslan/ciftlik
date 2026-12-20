import 'server-only';

/**
 * Petrol Ofisi arsiv fiyatlari — gunluk gecmis.
 *
 * `/arsiv-fiyatlari` sayfasinin arkasindaki `POST /Fuel/Search` ucu, il +
 * ilce + tarih araligi icin gunluk fiyat tablosu donduruyor. 2010'a kadar
 * veri var ve bir istekte bir yillik aralik alinabiliyor.
 *
 * Bu modul yalnizca **geriye donuk doldurma** icin. Gunluk guncelleme
 * `yakit.ts` uzerinden ana fiyat sayfasindan geliyor; o tek istekte 81 ilin
 * tamamini veriyor, bu uc ise il basina ayri istek istiyor.
 *
 * DIKKAT — sutun duzeni ana sayfadan FARKLI. Arsivde fazladan bir
 * "V/Pro Diesel" sutunu var, dolayisiyla motorin 2. degil 3. sirada.
 * Ana sayfanin eslemesini buraya kopyalamak sessizce yanlis yakiti
 * kaydederdi.
 */

const ARSIV_URL = 'https://www.petrolofisi.com.tr/Fuel/Search';
const ILCE_URL = 'https://www.petrolofisi.com.tr/District/Search';

/** Arsiv sorgusunun sablon kimligi; sayfanin kendi betiginden. */
const SABLON = '3';

/**
 * Arsiv tablosunda hangi sutun hangi yakit.
 *
 * Motorin icin iki sutun var ve hangisinin dolu oldugu yila gore degisiyor:
 * bugun satilan "V/Max Diesel" (3), 2016'da ise "V/Pro Diesel" (2) — o
 * tarihte V/Max Diesel sutunu bos. Ikisi de donemin standart motorini,
 * dolayisiyla dolu olani aliyoruz. Yalnizca 3'u okumak 10 yillik motorin
 * gecmisini bos kaydediyordu.
 */
const SUTUN = { tarih: 0, benzin: 1, motorinYeni: 3, motorinEski: 2, lpg: 7 } as const;

/** Fiyat bu araligin disindaysa ayristirma yanlis sutunu okumus demektir. */
const EN_DUSUK_TL = 0.5;
const EN_YUKSEK_TL = 500;

const BASLIKLAR = {
  'User-Agent': 'ciftlik-yonetim/1.0 (fuel price backfill)',
  'X-Requested-With': 'XMLHttpRequest',
  'Content-Type': 'application/x-www-form-urlencoded',
};

export interface ArsivGunu {
  /** YYYY-MM-DD */
  tarih: string;
  benzin: number | null;
  motorin: number | null;
  lpg: number | null;
}

/**
 * Arsiv tablosunu ayristirir. Ag erisimi yok — test edilebilsin diye ayri.
 */
export function arsivOku(html: string): ArsivGunu[] {
  const sonuc: ArsivGunu[] = [];

  for (const satir of html.split('<tr').slice(1)) {
    const hucreler = [...satir.matchAll(/<td[^>]*>([\s\S]*?)<\/td>/g)].map(
      (m) => m[1],
    );
    if (hucreler.length <= SUTUN.lpg) continue;

    const tarih = gunCevir(hucreler[SUTUN.tarih]);
    if (!tarih) continue;

    const gun: ArsivGunu = {
      tarih,
      benzin: sayi(hucreler[SUTUN.benzin]),
      motorin:
        sayi(hucreler[SUTUN.motorinYeni]) ?? sayi(hucreler[SUTUN.motorinEski]),
      lpg: sayi(hucreler[SUTUN.lpg]),
    };
    // Uc yakit da bossa satirin bilgi degeri yok.
    if (gun.benzin === null && gun.motorin === null && gun.lpg === null) {
      continue;
    }
    sonuc.push(gun);
  }

  return sonuc;
}

/** "19.12.2026" -> "2026-12-19". Tanimadigi bicimde null. */
function gunCevir(hucre: string | undefined): string | null {
  const m = /(\d{2})\.(\d{2})\.(\d{4})/.exec(hucre ?? '');
  if (!m) return null;
  return `${m[3]}-${m[2]}-${m[1]}`;
}

/**
 * Hucredeki KDV dahil fiyat. Fiyat yoksa "-" geliyor.
 *
 * Ondalik ayraci nokta; binlik ayrac yok. Virgullu bir bicim gelirse
 * tahmin etmek yerine null donuyoruz: yanlis okunan bir fiyat,
 * okunamayan bir fiyattan kotu.
 */
function sayi(hucre: string | undefined): number | null {
  const m = /class="with-tax">\s*([\d.]+)\s*</.exec(hucre ?? '');
  if (!m) return null;
  const d = Number.parseFloat(m[1]);
  if (!Number.isFinite(d) || d < EN_DUSUK_TL || d > EN_YUKSEK_TL) return null;
  return d;
}

/** Bir ilin ilceleri: { districtId -> ad }. */
export async function ilceleriGetir(
  cityId: string,
): Promise<Record<string, string>> {
  const yanit = await fetch(ILCE_URL, {
    method: 'POST',
    headers: BASLIKLAR,
    body: new URLSearchParams({ cityId }).toString(),
    cache: 'no-store',
  });
  if (!yanit.ok) throw new Error(`İlçe listesi HTTP ${yanit.status}`);

  const html = await yanit.text();
  const sonuc: Record<string, string> = {};
  for (const m of html.matchAll(/<option value="(\d+)"[^>]*>\s*([^<]+?)\s*</g)) {
    sonuc[m[1]] = m[2];
  }
  return sonuc;
}

/**
 * Ilin fiyatini temsil eden ilce.
 *
 * Ana fiyat sayfasi il basina tek fiyat veriyor; arsiv ise ilce istiyor.
 * Ikisinin tutmasi icin ilin merkez ilcesini seciyoruz — kimlik duzeni
 * "0" + cityId + iki haneli ilce numarasi ve merkez "00" oluyor
 * (Ankara 06 -> 00600). Dogrulandi: Ankara'nin 19.12.2026 arsiv kaydi
 * ana sayfadaki guncel fiyatla birebir ayni.
 *
 * Duzen tutmazsa adi ile adina en cok benzeyen ilceye duser; o da yoksa
 * ilk ilce. Tahmin etmek yerine hangi ilcenin secildigini cagiran taraf
 * gorebiliyor.
 */
export function merkezIlce(
  cityId: string,
  ilceler: Record<string, string>,
  ilAdi: string,
): string | null {
  const beklenen = `0${cityId}00`;
  if (ilceler[beklenen]) return beklenen;

  const hedef = ilAdi.toLocaleUpperCase('tr').replace(/[^A-ZÇĞİÖŞÜ]/g, '');
  for (const [id, ad] of Object.entries(ilceler)) {
    if (ad.toLocaleUpperCase('tr').replace(/[^A-ZÇĞİÖŞÜ]/g, '') === hedef) {
      return id;
    }
  }

  const ilk = Object.keys(ilceler)[0];
  return ilk ?? null;
}

/**
 * Bir ilce icin tarih araligindaki gunluk fiyatlar.
 *
 * Tek istekte bir yillik aralik alinabiliyor; daha genisini cagiran taraf
 * yila bolmeli. Aralik veri baslangicindan oncesini kapsarsa bos doner,
 * hata degil.
 */
export async function arsivCek(
  cityId: string,
  districtId: string,
  baslangic: string,
  bitis: string,
): Promise<ArsivGunu[]> {
  const yanit = await fetch(ARSIV_URL, {
    method: 'POST',
    headers: BASLIKLAR,
    body: new URLSearchParams({
      template: SABLON,
      cityId,
      districtId,
      startDate: baslangic,
      endDate: bitis,
    }).toString(),
    cache: 'no-store',
  });
  if (!yanit.ok) throw new Error(`Arşiv HTTP ${yanit.status}`);

  return arsivOku(await yanit.text());
}
