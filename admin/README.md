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

### Node sürümü neden sabit

`package.json` içindeki `engines.node` değeri `22.x`. Bunu kaldırmayın.

Vercel yeni projelerde en son LTS'i (şu an 26.x) seçiyor. Node 26
çalıştırıcısı bir CommonJS modülünün ESM modülü `require()` etmesine izin
vermiyor. `firebase-admin` → `jwks-rsa` → `jose` zincirinde tam olarak bu
oluyor: `jose` 6 yalnızca ESM, `jwks-rsa` 4 onu `require()` ile çağırıyor.

Sonuç `ERR_REQUIRE_ESM` ve sunucu işlevi daha ilk modül yüklenirken
düşüyor. Panelin her dinamik sayfası 500 veriyor; yalnızca statik
`/giris` ayakta kalıyor, çünkü o CDN'den geliyor. Hata mesajı yanıtta
görünmüyor, yalnızca Runtime Logs'ta.

Bu zincir CommonJS'e dönene kadar 24.x ve 26.x kullanılamaz.

### Gece temizliği

`vercel.json` her gece 03:00'te `/api/temizlik` adresini çağırır: saklama
süresi dolmuş hesap ve çiftlikleri kalıcı olarak siler. Uç nokta
`CRON_SECRET` ister; değişken tanımlı değilse temizlik hiç çalışmaz —
korumasız bir silme ucu, açık bir silme düğmesidir.

Cron yalnızca Production dağıtımında çalışır; Preview dağıtımlarında
çalışmaz, dolayısıyla deneme ortamı canlı veriyi silmez.

### Yetkilendirme nerede?

Firestore kuralları yöneticiye hiçbir ayrıcalık tanımıyor — kurallar
açısından yönetici hesabı sıradan bir kullanıcı. Panel verinin tamamını
Admin SDK ile okuyor ve Admin SDK kuralları tümüyle atlıyor.

Bunun anlamı: **yetki denetiminin tamamı panel kodunda.** `requireSession`
ve `requireSuper` atlanırsa veritabanında onu durduracak ikinci bir
savunma yok. Yeni sayfa eklerken ilk satır bu çağrılardan biri olmalı.
