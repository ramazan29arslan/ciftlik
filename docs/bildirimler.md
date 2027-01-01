# Telefon bildirimleri

Aşı, doğum, bakım, belge ve düşük stok hatırlatmaları uygulama kapalıyken de
telefona bildirim olarak geliyor. Bildirimler sunucudan gönderilmiyor;
uygulama açıkken telefonun kendi zamanlayıcısına kuruluyor.

## Ne zaman gelir

Sabah 08:00 civarında, **günde en fazla bir** bildirim. Aynı güne düşen işler
tek bildirimde toplanır.

| Uyarı | Günler |
|-------|--------|
| Aşı, bakım | 7 gün önce, 1 gün önce, günü |
| Doğum | 7, 3 ve 1 gün önce, beklenen gün |
| Belge bitişi | 7 gün önce, 1 gün önce, günü |
| Düşük stok | Miktar değiştikten sonraki sabah, sonra haftada bir |

Satılan/ölen hayvan, satılan araç, yenisi yapılmış aşı ve yavrusu kaydedilmiş
gebelik için bildirim kurulmaz. Günler ve saat
`lib/features/notifications/domain/hatirlatma_plani.dart` içinde.

## Neden yerel bildirim

| | Telefonda zamanlanan (seçilen) | Sunucudan gönderilen (push) |
|---|---|---|
| Ek maliyet | Yok | FCM ücretsiz; zamanlayıcı için Cloud Functions ücretli plan (Blaze) ister ya da paneldeki günlük Vercel görevine eklenir. Her gün bütün çiftlikler okunur |
| Kurulum | Yok, paket zaten projedeydi | Apple'dan APNs anahtarı, iOS'ta push yetkisi, cihaz kayıtlarını saklama, gönderen sunucu kodu |
| İnternet yokken | Gelir | Gelmez |
| Başka üyenin yaptığı değişiklik | Bu telefonda uygulama açılınca hesaba katılır | Hemen bilinir |

Aşı, doğum, bakım ve belge uyarılarının günü önceden belli; telefon bunları
tek başına zamanında verebiliyor. **Sınırı stokta:** bir işçi kendi
telefonundan stoğu düşürürse, sizin telefonunuz bunu ancak uygulamayı
açtığınızda öğrenir. Bu önemliyse push sonradan yalnızca stok için
eklenebilir; buradaki plan olduğu gibi kalır.

## Bilinmesi gerekenler

- **Yeni sürüm gerekiyor, yama (Shorebird) ile gönderilemez:** Android
  manifesti ve iOS `AppDelegate` değişti.
- Android'de kesin alarm izni istenmiyor; bildirim 08:00'den sonra gecikebilir
  (Android 12+ genelde bir saat içinde, pil tasarrufunda daha geç). Kesin
  alarm iznini Play yalnızca alarm/takvim uygulamalarına veriyor.
- iOS uygulama başına en fazla 64 bekleyen bildirim tutuyor; en yakın 60'ı
  kuruluyor.
- Telefonda yalnızca aktif çiftliğin bildirimleri kurulur.
- Android'de "Uygulamayı durdur" kurulu bildirimleri siler; uygulama bir
  sonraki açılışta yeniden kurar.
- İzin, hatırlatılacak ilk iş oluşunca ana sayfada bir kez sorulur. Sonradan
  Ayarlar > Bildirimler'den açılır.

## Gerçek cihazda denenecekler

Testler takvimi, metinleri ve telefona giden istekleri sınıyor; bildirimin
gerçekten çıktığını yalnızca cihaz gösterir. Sabahı beklememek için
telefonun saatini elle ertesi gün 07:58'e alabilirsiniz.

Her iki telefonda:

- [ ] Yarına aşı tarihi girin, ana sayfaya dönün: izin sorusu çıkıyor mu?
- [ ] İzin verin, uygulamayı **tamamen kapatın**: 08:00 civarında bildirim
      geliyor mu, Türkçe harfler doğru mu?
- [ ] Uygulama kapalıyken bildirime dokunun: Bildirimler sayfası açılıyor mu?
      Arka plandayken de deneyin.
- [ ] Saat geldiğinde uygulama açıksa bildirim yine görünüyor mu?
- [ ] Aşı kaydını silin ya da tarihini değiştirin: eski bildirim gelmemeli.
- [ ] Çıkış yapın: bildirim gelmemeli.
- [ ] Ayarlar > Bildirimler'i kapatın: gelmemeli. Açın: gelmeli.
- [ ] İzni reddedin: ayar kartı uyarıyor ve "Ayarları aç" telefon ayarına
      götürüyor mu?

Yalnızca Android:

- [ ] **Yayın (release) derlemesiyle** deneyin; kod küçültme yalnızca orada
      çalışıyor ve eksik bir kural bildirimleri sessizce bozar.
- [ ] Bildirim kurulduktan sonra telefonu yeniden başlatın, uygulamayı
      açmadan bekleyin: geliyor mu?
- [ ] Durum çubuğundaki simge zil mi (beyaz kare olmamalı)?
- [ ] Xiaomi, Samsung, Huawei gibi pil tasarrufu sert telefonlarda gece
      boyunca kapalı bekletip sabah bakın.

Yalnızca iOS:

- [ ] Uygulama kapalıyken dokunma ayrıca denenmeli: proje yeni iOS açılış
      düzenini (UIScene) kullanıyor ve bu yol burada derlenip denenemedi.
