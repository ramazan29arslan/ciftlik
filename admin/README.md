# Çiftlik Yönetim — Yönetim Paneli

Next.js tabanlı yönetim paneli. Vercel'e dağıtılır, Firebase Admin SDK ile
çalışır.

## Neden sunucu tarafı

Firestore güvenlik kuralları bir yöneticiye hiçbir şey göstermiyor:
`userProfiles` yalnızca kişinin kendisine, `farms` yalnızca sahibine ve
üyelerine açık. Panelin okuduğu verinin tamamı bu yüzden **Admin SDK**
üzerinden geliyor; Admin SDK kuralları atlar.

Bunun sonucu önemli: **yetki kontrolü tamamen bu kod tabanında.**
Firestore kuralları paneli korumuyor. Her sayfa `requireSession()`,
her yazma işlemi `requireSuper()` çağırmak zorunda.

Ayrıca şunlar sunucu olmadan zaten yapılamıyor: hesabı gerçekten silmek
(Firebase Auth), engellemek (Auth disable), toplu mail göndermek, yetki
vermek (custom claim).

## Yetki

Panel yetkisi Firebase **custom claim**'inde (`adminRole`) tutuluyor,
Firestore'da değil — kullanıcı kendi profiline yazabildiği için oradaki
bir bayrak yetki için güvenilir değil. Claim'i yalnızca Admin SDK yazar.

| Rol | Yetki |
|---|---|
| `super` | Her şey; silme ve yaptırımlar dahil |
| `support` | Yalnızca okuma ve destek cevabı |

Yetki vermek:

```bash
node scripts/yetki-ver.mjs ornek@eposta.com super
```

Almak için rol yerine `yok` yazın. Betik açık oturumları da düşürür.

## Üyelik denetimi

Eski güvenlik kuralları döneminden kalmış sahte sahipleri ve şüpheli davet
kodlarını listeler. Yalnızca okur, hiçbir şeyi değiştirmez.

```bash
node scripts/uyelik-denetimi.mjs
```

## İşlem günlüğü

Panelden yapılan her değişiklik `adminAuditLogs` koleksiyonuna yazılır:
kim, ne zaman, neyi, neden. Panelden silinemez. En baştan kurulu olması
bilinçli — sonradan eklenirse ilk haftaların kaydı hiç olmaz.

## Kurulum

```bash
npm install
cp .env.example .env.local   # değerleri doldurun
npm run dev
```

Yerel geliştirmede servis hesabı anahtarı için ortam değişkenleri yerine
şu da yeterli:

```
GOOGLE_APPLICATION_CREDENTIALS=../serviceAccount.json
```

## Vercel

- **Root Directory**: `admin`
- Ortam değişkenleri: `.env.example` içindekilerin hepsi
- `FIREBASE_PRIVATE_KEY` tırnak içinde, satır sonları `\n` olarak

Servis hesabı anahtarı tüm veritabanına tam yetkilidir; yalnızca Vercel
ortam değişkenlerinde durur, depoya asla girmez.

## Vercel'e çıkmak

Panel sunucu tarafında Firebase Admin SDK kullanıyor; bu yüzden Node
çalışma zamanı gerekiyor (Edge'de çalışmaz) ve servis hesabı anahtarı
yalnız ortam değişkeni olarak durmalı, asla depoda değil.

1. **Depoyu GitHub'a gönderin** (henüz gönderilmediyse).
2. Vercel'de **New Project** → depoyu seçin.
3. **Root Directory**'yi `admin` yapın. Bu adım atlanırsa Vercel kök
   dizindeki Flutter projesini derlemeye çalışır ve başarısız olur.
4. Ortam değişkenlerini hazırlayın:

   ```
   node scripts/vercel-degiskenleri.mjs https://panel-adresiniz.vercel.app
   ```

   Çıktıyı Settings → Environment Variables'a girin. `FIREBASE_PRIVATE_KEY`
   tek satır, `\n` kaçışlarıyla ve tırnaksız olmalı.
5. Deploy. İlk açılışta `/giris` gelir.

### jose neden 5'e sabitlenmiş

`package.json` içindeki `overrides.jose` değerini kaldırmayın.

`firebase-admin` 14 → `jwks-rsa` 4 → `jose` 6 zinciri var ve `jose` 6
yalnızca ESM. `jwks-rsa` onu `require()` ile çağırıyor. Modern Node bunu
hoş görüyor, Vercel'in çalıştırıcısı görmüyor:

    Error: require() of ES Module .../jose/dist/webapi/index.js
    from .../jwks-rsa/src/utils.js not supported.
    code: 'ERR_REQUIRE_ESM'

Sunucu işlevi daha ilk modülü yüklerken düşüyor; panelin her dinamik
sayfası 500 veriyor, yalnızca statik `/giris` ayakta kalıyor çünkü o
CDN'den geliyor. Hata yanıtta görünmüyor, yalnızca Runtime Logs'ta.

`jose` 5 hem CommonJS hem ESM sunuyor. `jwks-rsa` jose'dan yalnızca
`importJWK` ve `exportSPKI` kullanıyor; ikisi de 4, 5 ve 6'da aynı.

`jwks-rsa` bir gün `require` yerine dinamik `import()` kullanırsa
geçersiz kılma kaldırılabilir.

### Node sürümü neden sabit

`engines.node` değeri `22.x` — geliştirme ve testin yapıldığı sürüm.
Vercel yeni projelerde en son LTS'i seçiyor; sabitlemezsek canlı, hiç
denenmemiş bir Node sürümünde çalışır.

### Kayıt doğrulama kodu

Uygulama kodu üretmiyor ve görmüyor. İki uç var:

- `POST /api/otp/gonder` — `{ email, ad }`. Kodu panel üretir, özetini
  saklar, maili yollar.
- `POST /api/otp/dogrula` — `{ email, kod }`. Karşılaştırma panelde.

Önceden kod telefonda üretilip orada karşılaştırılıyordu; kodu bilen
taraf ile denetleyen taraf aynı olduğu için doğrulama gerçek bir engel
değildi. Brevo anahtarı da derlemeye gömülüydü.

İkisi de oturumsuz ve açık uç: kime mail gideceğini isteyen belirliyor.
Tek savunma hız sınırları (`src/lib/otp.ts`) — adres başına 15 dakikada
3 kod, iki kod arası 60 saniye, IP başına saatte 20. Bu sınırlar
kaldırılırsa uç, başkalarının adresine mail yağdırmak için bedava bir
boru olur.

Kod `OTP_SECRET` ile HMAC'lenip saklanıyor, düz metin hiçbir yerde
durmuyor. `mailLogs` kaydına da **bilerek** yazılmıyor: panele erişen
biri aktif kodları okuyup başkasının kaydını tamamlayabilirdi.

**Hâlâ eksik olan:** hesabı Firebase'de yine uygulama oluşturuyor
(`signUpWithEmail`). Yani değiştirilmiş bir istemci doğrulamayı tümden
atlayıp doğrudan kayıt olabilir. Bunu kapatmak için hesap oluşturmanın
da panele taşınması gerekir — ayrı bir iş.

### Çiftliğe katılma istekleri

İlk çiftliğine davet koduyla katılan kullanıcı doğrudan giriyor; ikinci
bir çiftlik için uygulama `multiFarmRequests` altına istek açıyor ve karar
`/istekler` sayfasında veriliyor. Yalnızca `super` onaylar ya da reddeder.

İsteği kullanıcının telefonu yazdığı için içindeki çiftlik ve role
güvenilmiyor: `src/lib/katilma.ts` rolü davet kodundan okuyor ve kodu
çiftliğin gerçekten bir yöneticisinin oluşturduğuna bakıyor. Uymayan
istekte "Onayla" çıkmıyor, nedeni kartta yazıyor.

Onay üyeliği yazıyor ama kullanıcının açık çiftliğini değiştirmiyor; geçişi
uygulamadaki Çiftlik Üyeleri sayfasından kendisi yapıyor. Ret gerekçesi
aynı sayfada ve bildirimlerde kullanıcıya gösteriliyor.

```
npm run katilma:kontrol                    # onay denetiminin kontrolleri
```

### Gece temizliği

`vercel.json` her gece 03:00'te `/api/temizlik` adresini çağırır: saklama
süresi dolmuş hesap ve çiftlikleri kalıcı olarak siler. Uç nokta
`CRON_SECRET` ister; değişken tanımlı değilse temizlik hiç çalışmaz —
korumasız bir silme ucu, açık bir silme düğmesidir.

Cron yalnızca Production dağıtımında çalışır; Preview dağıtımlarında
çalışmaz, dolayısıyla deneme ortamı canlı veriyi silmez.

### Yakıt fiyatları

`vercel.json` her gün 05:00 UTC'de `/api/yakit` adresini çağırır: Petrol
Ofisi'nin açık fiyat sayfasından 81 ilin benzin, motorin ve LPG fiyatını
alıp `yakitFiyatlari/guncel` belgesine yazar. Uygulama oradan okur.

`guncel` belgesi bir önceki günün fiyatlarını da taşıyor (`oncekiIller`,
`oncekiGun`). Uygulamanın ana sayfası "düne göre yüzde kaç" için yalnızca
bunu okuyor; geçmiş belgesinden hesaplasaydı ilin 10 yıllık serisini
(~260 KB) her açılışta indirmesi gerekirdi. Gün değişmediyse eldeki önceki
gün korunuyor: aynı gün ikinci çalıştırma farkı sıfırlardı.

Aynı çalışma günün fiyatını geçmişe de ekler:
`yakitFiyatlari/gecmis/iller/{IL}` → `{ gunler: { 'YYYY-MM-DD': {b,m,l} } }`.
İl başına tek belge, gün başına değil — uygulamanın iki sorusu da tek il
için ("düne göre ne değişti", "seçtiğim tarihten bugüne ne oldu"), bu yüzden
aralık ne kadar geniş olursa olsun tek okuma yetiyor. Gün başına belgede bir
yıllık aralık 365 okuma ederdi. On yıllık günlük kayıt ~150 KB, 1 MiB belge
sınırının çok altında.

#### Geriye dönük doldurma

PO'nun `/arsiv-fiyatlari` sayfası il + ilçe + tarih aralığı için **günlük**
geçmiş veriyor (`POST /Fuel/Search`, parametreler `template=3`, `cityId`,
`districtId`, `startDate`, `endDate`; tek istekte en fazla bir yıl). Veri
2010'a kadar gidiyor.

```
npm run yakit:doldur -- --yil 10          # 81 il, 10 yıl
npm run yakit:doldur -- --il KONYA --deneme
npm run yakit:kontrol                      # ayrıştırıcı kontrolleri
```

İki tuzak var, ikisi de sessizce yanlış veri kaydettirir:

1. **Sütun düzeni ana sayfadan farklı.** Arşivde fazladan bir "V/Pro Diesel"
   sütunu var, dolayısıyla motorin 2. değil 3. sırada.
2. **Motorin sütunu yıla göre değişiyor.** Bugün satılan "V/Max Diesel"
   2021'den önce boş; o dönemin motorini "V/Pro Diesel" sütununda. Ayrıştırıcı
   dolu olanı alıyor. Yalnızca yeni sütunu okumak 10 yıllık motorin geçmişini
   boş kaydediyordu.

Arşiv ilçe istiyor, ana sayfa il başına tek fiyat veriyor. İlin merkez
ilçesini seçiyoruz (kimlik düzeni `0` + cityId + `00`); Ankara'nın arşiv
kaydı ana sayfadaki güncel fiyatla birebir tutuyor.

Kapsam: **benzin ve motorin 10 yıl tam**, LPG ancak 2023 Haziran'dan
itibaren — PO daha eskisini arşivlemiyor.

Neden API değil de sayfa: Türkiye için il bazlı fiyat veren belgelenmiş
servislerin (CollectAPI vb.) kalıcı ücretsiz katmanı yok. PO'nun
sayfasında 81 ilin tamamı tek tabloda ve sunucuda üretiliyor, yani günde
tek istekle hepsi alınıyor.

Bunun bedeli kırılganlık. PO işaretlemeyi değiştirirse ayrıştırma çöker.
O yüzden yazma koşullu: 70'ten az il ayrıştırılırsa **yazmaz**, eldeki
veriyi korur ve sebebi yanıtta döndürür. Fiyatlar bayatlar ama yanlış
olmaz. Uç 200 döner — ayrıştırma bozulması beklenen bir durum, çökme
değil; cron'u kırmızıya boyamasın diye.

Tek belge kullanılıyor (82 il ≈ 4 KB): uygulama tek okumayla hepsini
alıyor. İstanbul kaynakta Avrupa/Anadolu diye ikiye ayrılıyor, sade
`ISTANBUL` anahtarına Avrupa yazılıyor — kullanıcı yaka seçmiyor.

Fiyatlar PO'nun **tavsiye fiyatı**; bayiler farklı satabiliyor. Uygulama
bunu kullanıcıya değiştirilebilir bir başlangıç değeri olarak sunmalı.

### Yetkilendirme nerede?

Firestore kuralları yöneticiye hiçbir ayrıcalık tanımıyor — kurallar
açısından yönetici hesabı sıradan bir kullanıcı. Panel verinin tamamını
Admin SDK ile okuyor ve Admin SDK kuralları tümüyle atlıyor.

Bunun anlamı: **yetki denetiminin tamamı panel kodunda.** `requireSession`
ve `requireSuper` atlanırsa veritabanında onu durduracak ikinci bir
savunma yok. Yeni sayfa eklerken ilk satır bu çağrılardan biri olmalı.
