import 'server-only';
import { FieldValue } from 'firebase-admin/firestore';
import { adminDb } from './firebase-admin';

/**
 * Il bazli akaryakit fiyatlari — Petrol Ofisi'nin herkese acik fiyat
 * sayfasindan.
 *
 * Neden API degil de sayfa: Turkiye icin il bazli fiyat veren belgelenmis
 * servislerin kalici ucretsiz katmani yok. PO'nun sayfasinda 81 ilin
 * tamami tek tabloda ve sunucuda uretiliyor, yani gunde tek istekle
 * hepsi aliniyor.
 *
 * Bunun bedeli kirilganlik: PO isaretlemeyi degistirirse ayristirma
 * coker. O yuzden yazma kosullu — makul gorunmeyen bir sonuc eldeki
 * saglam veriyi EZMEZ. Fiyatlar bayatlar ama yanlis olmaz.
 *
 * Fiyatlar PO'nun tavsiye fiyati; bayiler farkli satabiliyor. Uygulamada
 * kullaniciya "degistirebilirsiniz" diye sunulmali, degismez gercek gibi
 * degil.
 */

const KAYNAK_URL = 'https://www.petrolofisi.com.tr/akaryakit-fiyatlari';
const KAYNAK_ADI = 'Petrol Ofisi';

/** Firestore'da tek belge: uygulama tek okumayla hepsini aliyor. */
export const BELGE_YOLU = { koleksiyon: 'yakitFiyatlari', belge: 'guncel' };

/**
 * Gecmis: yakitFiyatlari/gecmis/iller/{IL} -> { gunler: { 'YYYY-MM-DD': {b,m,l} } }
 *
 * Neden il basina tek belge de gun basina degil: uygulamanin iki sorusu var
 * ve ikisi de tek il icin — "dune gore ne degisti" ve "sectigim tarihten bugune
 * ne kadar artti". Gun basina belgede bir yillik aralik 365 okuma ederdi;
 * boyle tek okuma. 10 yillik gunluk kayit ~150 KB, belge sinirinin cok altinda.
 */
export const GECMIS_YOLU = { koleksiyon: 'yakitFiyatlari', belge: 'gecmis', altKoleksiyon: 'iller' };

/** Kisa anahtarlar: 3650 gunluk kayitta alan adlari da yer kapliyor. */
interface GunlukFiyat {
  b: number | null;
  m: number | null;
  l: number | null;
}

/**
 * Turkiye saatine gore tarih. Cron 05:00 UTC'de calisiyor, yani TSI 08:00 —
 * UTC tarihi de ayni cikardi, ama elle calistirildiginda gece yarisi
 * civarinda kayit bir onceki gune yazilmasin.
 */
export function bugununTarihi(simdi = new Date()): string {
  return new Intl.DateTimeFormat('en-CA', {
    timeZone: 'Europe/Istanbul',
    year: 'numeric',
    month: '2-digit',
    day: '2-digit',
  }).format(simdi);
}

/**
 * Bu sayidan az il ayristirilirsa sayfa degismis demektir.
 * 81 il + Istanbul'un iki yakasi = 82; biraz pay birakiyoruz.
 */
const EN_AZ_IL = 70;

/** Fiyat bu araligin disindaysa ayristirma yanlis sutunu okumus demektir. */
const EN_DUSUK_TL = 5;
const EN_YUKSEK_TL = 500;

export interface IlFiyati {
  benzin: number | null;
  motorin: number | null;
  lpg: number | null;
}

export interface YakitSonucu {
  ilSayisi: number;
  yazildi: boolean;
  sebep?: string;
  /** Gecmise hangi gune yazildi (YYYY-MM-DD). Yazilmadiysa yok. */
  gun?: string;
}

/**
 * Il adini anahtara cevirir: Turkce harfler duzlenir, bosluk ve
 * noktalama atilir. "Afyonkarahisar" ve PO'nun "AFYON"u ayri duser,
 * onu takma ad tablosu birlestiriyor.
 */
export function ilAnahtari(ad: string): string {
  return ad
    .replace(/İ/g, 'I')
    .replace(/ı/g, 'i')
    .replace(/Ş/g, 'S')
    .replace(/ş/g, 's')
    .replace(/Ğ/g, 'G')
    .replace(/ğ/g, 'g')
    .replace(/Ü/g, 'U')
    .replace(/ü/g, 'u')
    .replace(/Ö/g, 'O')
    .replace(/ö/g, 'o')
    .replace(/Ç/g, 'C')
    .replace(/ç/g, 'c')
    .normalize('NFKD')
    .replace(/[\u0300-\u036f]/g, '')
    .toUpperCase()
    .replace(/[^A-Z]/g, '');
}

/** PO'nun yazimi ile uygulamanin il listesi arasindaki farklar. */
const TAKMA_ADLAR: Record<string, string> = {
  AFYON: 'AFYONKARAHISAR',
};

/**
 * Ilin Firestore anahtari — takma ad eslemesi dahil.
 *
 * `ilAnahtari` yalnizca harfleri duzluyor; PO bazi illeri kisa adiyla
 * yaziyor (AFYON) ve uygulama uzun adi ariyor (AFYONKARAHISAR). Gunluk
 * guncelleme ile geriye donuk doldurma ayri ayri anahtar uretirse ayni
 * il iki belgeye bolunur — bir kez boyle oldu. Iki taraf da burayi
 * kullanmali.
 */
export function ilBelgeAnahtari(ad: string): string {
  const temel = ilAnahtari(ad);
  return TAKMA_ADLAR[temel] ?? temel;
}

/** PO tablosundaki sutun sirasi. */
const SUTUN = { benzin: 1, motorin: 2, lpg: 6 } as const;

function sayi(hucre: string): number | null {
  // Vergi dahil fiyat: pompada odenen tutar.
  const m = /class="with-tax">\s*([\d.,]+)\s*</.exec(hucre);
  if (!m) return null;
  const d = Number(m[1].replace(/\./g, '.').replace(',', '.'));
  if (!Number.isFinite(d) || d < EN_DUSUK_TL || d > EN_YUKSEK_TL) return null;
  return d;
}

/** Sayfayi ayristirir. Ag islemi yok: test edilebilir olsun diye ayri. */
export function tablodanOku(html: string): Record<string, IlFiyati> {
  const sonuc: Record<string, IlFiyati> = {};
  const satirlar = html.matchAll(
    /<tr class="price-row[^"]*"[^>]*data-disctrict-name="([^"]*)"[^>]*>([\s\S]*?)<\/tr>/g,
  );

  for (const [, ham, govde] of satirlar) {
    const hucreler = [...govde.matchAll(/<td>([\s\S]*?)<\/td>/g)].map((m) => m[1]);
    if (hucreler.length < 7) continue;

    const temel = ilAnahtari(ham.split('(')[0]);
    const anahtar = TAKMA_ADLAR[temel] ?? temel;
    if (!anahtar) continue;

    const fiyat: IlFiyati = {
      benzin: sayi(hucreler[SUTUN.benzin]),
      motorin: sayi(hucreler[SUTUN.motorin]),
      lpg: sayi(hucreler[SUTUN.lpg]),
    };
    if (fiyat.benzin === null && fiyat.motorin === null) continue;

    // Istanbul iki yaka olarak geliyor. Ilk gelen (Avrupa) sade
    // "ISTANBUL" anahtarini da dolduruyor: kullanici yaka secmiyor.
    if (!sonuc[anahtar]) sonuc[anahtar] = fiyat;
  }

  return sonuc;
}

/** Sayfayi ceker, ayristirir ve makul goruyorsa Firestore'a yazar. */
export async function yakitFiyatlariniGuncelle(): Promise<YakitSonucu> {
  const yanit = await fetch(KAYNAK_URL, {
    headers: {
      // Kim oldugumuzu durust soyluyoruz; tarayici taklit etmiyoruz.
      'User-Agent': 'ciftlik-yonetim/1.0 (fuel price updater)',
      Accept: 'text/html',
    },
    cache: 'no-store',
  });

  if (!yanit.ok) {
    return { ilSayisi: 0, yazildi: false, sebep: `Kaynak HTTP ${yanit.status}` };
  }

  const iller = tablodanOku(await yanit.text());
  const ilSayisi = Object.keys(iller).length;

  // Ayristirma bozulduysa eldeki saglam veriyi ezme.
  if (ilSayisi < EN_AZ_IL) {
    return {
      ilSayisi,
      yazildi: false,
      sebep: `Yalnızca ${ilSayisi} il ayrıştırıldı (en az ${EN_AZ_IL} bekleniyor); sayfa değişmiş olabilir. Eldeki fiyatlar korundu.`,
    };
  }

  const gun = bugununTarihi();
  const belge = adminDb.collection(BELGE_YOLU.koleksiyon).doc(BELGE_YOLU.belge);

  // Bir onceki gunun fiyatlari da ayni belgeye yaziliyor.
  //
  // Ana sayfadaki "dune gore yuzde kac" icin uygulamanin tek ihtiyaci bu.
  // Gecmis belgesinden hesaplasaydi ilin 10 yillik serisini (~260 KB) her
  // acilista indirmesi gerekirdi; buradan geliyor ve zaten okudugu belge
  // oldugu icin ek okuma yok.
  const oncekiVeri = await onceyiHazirla(belge, gun, iller);

  await belge.set({
    iller,
    ilSayisi,
    gun,
    ...oncekiVeri,
    kaynak: KAYNAK_ADI,
    kaynakUrl: KAYNAK_URL,
    guncellendi: FieldValue.serverTimestamp(),
  });

  await gecmiseYaz(iller, gun);

  return { ilSayisi, yazildi: true, gun };
}

/**
 * Belgeye yazilacak "onceki gun" alanlari.
 *
 * Gun degismediyse eldeki onceki gun korunuyor: cron ayni gun ikinci kez
 * calisirsa bugunun fiyatlari "dun" yerine gecip farki sifirlardi.
 */
async function onceyiHazirla(
  belge: FirebaseFirestore.DocumentReference,
  gun: string,
  iller: Record<string, IlFiyati>,
): Promise<{ oncekiIller?: Record<string, IlFiyati>; oncekiGun?: string }> {
  const mevcut = (await belge.get()).data();
  if (!mevcut) return {};

  const oncekiGun = mevcut.gun as string | undefined;

  // Ilk yazim: belgede henuz gun yok, karsilastirilacak bir sey de yok.
  if (!oncekiGun) return {};

  if (oncekiGun === gun) {
    return {
      oncekiIller: mevcut.oncekiIller as Record<string, IlFiyati> | undefined,
      oncekiGun: mevcut.oncekiGun as string | undefined,
    };
  }

  // Gun degisti: dunku "bugun" artik "dun".
  void iller;
  return {
    oncekiIller: mevcut.iller as Record<string, IlFiyati>,
    oncekiGun,
  };
}

/**
 * Gunun fiyatlarini her ilin gecmisine ekler.
 *
 * Ayni gun ikinci kez calisirsa ayni anahtari tazeliyor, kayit cogalmiyor.
 * Gecmis yazimi basarisiz olursa guncel fiyat yine de yazilmis oluyor:
 * uygulamanin bugunku isi gecmise bagli degil.
 */
async function gecmiseYaz(
  iller: Record<string, IlFiyati>,
  gun: string,
): Promise<string> {
  const kok = adminDb
    .collection(GECMIS_YOLU.koleksiyon)
    .doc(GECMIS_YOLU.belge)
    .collection(GECMIS_YOLU.altKoleksiyon);

  // 81 yazma; Firestore toplu yazmada 500 islem siniri var, rahat siginiyor.
  const toplu = adminDb.batch();
  for (const [il, fiyat] of Object.entries(iller)) {
    const gunluk: GunlukFiyat = { b: fiyat.benzin, m: fiyat.motorin, l: fiyat.lpg };
    toplu.set(kok.doc(il), { gunler: { [gun]: gunluk } }, { merge: true });
  }
  await toplu.commit();

  return gun;
}
