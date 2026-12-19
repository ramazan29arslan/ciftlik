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
