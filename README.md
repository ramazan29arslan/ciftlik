# 🌾 Çiftlik Yönetim Sistemi

Modern, mobil öncelikli çiftlik yönetim uygulaması. Flutter + Supabase ile geliştirilmiştir.

## 📱 Özellikler

| Modül | Özellikler |
|-------|-----------|
| 🐄 Hayvan Yönetimi | Küpe takibi, aşı, süt verimi, gebelik |
| 🚜 Araç & Makineler | Yakıt, bakım, evrak, zaman tüneli |
| 🏠 Yapılar | Ahır, depo, enerji tüketimi |
| ⚡ Enerji | Cihaz bazlı hesaplama, fatura tahmini |
| 📦 Stok | Giriş/çıkış, düşük stok uyarısı |
| 📄 Evraklar | PDF/fotoğraf yükleme, son kullanma takibi |
| 🔔 Bildirimler | Uygulama içi + uygulama kapalıyken telefon bildirimi ([ayrıntı](docs/bildirimler.md)) |
| 📊 Raporlar | Gider, enerji, hayvan, araç raporları |
| 🕐 Zaman Tüneli | Her varlık için kronolojik geçmiş |

## 🏗️ Mimari

```
lib/
├── core/
│   ├── constants/      # Sabitler
│   ├── theme/          # Tema, renkler, yazı stilleri
│   ├── router/         # GoRouter navigasyon
│   ├── utils/          # Tarih, para birimi yardımcıları
│   ├── errors/         # Hata tipleri
│   ├── network/        # Supabase servisi
│   └── di/             # Dependency injection (Riverpod)
│
├── features/
│   ├── auth/           # Giriş, splash
│   ├── dashboard/      # Ana sayfa
│   ├── animals/        # Hayvan yönetimi
│   ├── vehicles/       # Araç yönetimi
│   ├── buildings/      # Yapı yönetimi
│   ├── devices/        # Cihaz yönetimi
│   ├── energy/         # Enerji hesaplama
│   ├── stock/          # Stok yönetimi
│   ├── documents/      # Evrak yönetimi
│   ├── notifications/  # Bildirimler
│   ├── reports/        # Raporlar
│   ├── timeline/       # Zaman tüneli
│   └── expenses/       # Giderler
│
└── shared/
    ├── widgets/        # Ortak widget'lar
    ├── models/         # Ortak modeller
    └── utils/          # Ortak yardımcılar
```

Her feature klasörü Clean Architecture'a göre:
```
feature/
├── data/
│   ├── datasources/    # Supabase / local
│   ├── models/         # JSON serialization
│   └── repositories/   # Repository implementasyonu
├── domain/
│   ├── entities/       # Pure Dart sınıfları
│   ├── repositories/   # Abstract repository
│   └── usecases/       # İş mantığı
└── presentation/
    ├── pages/          # Ekranlar
    ├── widgets/        # Feature-specific widget'lar
    └── providers/      # Riverpod providers
```

## 🚀 Kurulum

### 1. Gereksinimler
- Flutter 3.x+
- Dart 3.x+
- Supabase hesabı
- Firebase projesi

### 2. Supabase Kurulumu

1. [supabase.com](https://supabase.com) üzerinde yeni proje oluşturun
2. `supabase/schema.sql` dosyasını SQL Editor'da çalıştırın
3. Storage'da bucket'lar oluşturun:
   - `animals`
   - `vehicles`
   - `documents`
   - `buildings`

### 3. Firebase Kurulumu

1. Firebase Console'da proje oluşturun
2. Android ve iOS uygulamalarını ekleyin
3. `google-services.json` ve `GoogleService-Info.plist` dosyalarını indirin

### 4. Konfigürasyon

`lib/core/constants/app_constants.dart` dosyasını güncelleyin:

```dart
static const String supabaseUrl = 'YOUR_SUPABASE_URL';
static const String supabaseAnonKey = 'YOUR_SUPABASE_ANON_KEY';
```

### 5. Bağımlılıkları Yükle

```bash
flutter pub get
```

### 6. Çalıştır

```bash
flutter run
```

## 🎨 Tasarım Sistemi

### Renkler
- **Primary**: `#1B5E20` (Koyu Yeşil)
- **Background**: `#F5F7F5`
- **Surface**: `#FFFFFF`
- **Text Primary**: `#1A1A1A`

### Tipografi
- Font: **Inter**
- Ağırlıklar: 400, 500, 600, 700

### Bileşenler
- `AppCard` — Kart bileşeni
- `AppButton` — Buton bileşeni
- `AppBadge` — Etiket bileşeni
- `AppSearchBar` — Arama çubuğu
- `AppEmptyState` — Boş durum
- `AppLoadingState` — Yükleme durumu
- `AppErrorState` — Hata durumu
- `TimelineWidget` — Zaman tüneli

## 🗄️ Veritabanı Şeması

### Ana Tablolar
| Tablo | Açıklama |
|-------|---------|
| `farms` | Çiftlik bilgileri |
| `farm_members` | Kullanıcı rolleri |
| `animals` | Hayvan kayıtları |
| `animal_vaccinations` | Aşı kayıtları |
| `milk_records` | Süt verimi |
| `vehicles` | Araç kayıtları |
| `fuel_records` | Yakıt kayıtları |
| `maintenance_records` | Bakım kayıtları |
| `buildings` | Yapı kayıtları |
| `devices` | Cihaz kayıtları |
| `stock_items` | Stok kalemleri |
| `stock_movements` | Stok hareketleri |
| `expenses` | Gider kayıtları |
| `documents` | Evrak kayıtları |
| `notifications` | Bildirimler |
| `timeline_events` | Zaman tüneli |

## ⛽ Yakıt Fiyatları ve Konum

### Fiyat geçmişi

Panel her gün o günün fiyatını `yakitFiyatlari/gecmis/iller/{IL}` altına da
yazıyor; 10 yıllık geçmiş Petrol Ofisi arşivinden geriye dönük dolduruldu
(benzin ve motorin tam, LPG 2023 Haziran'dan itibaren). Uygulamada iki
yerde kullanılıyor:

- **Ana sayfa başlığı** — dizel/benzin/LPG fiyatı ve bir önceki güne göre
  değişim (zam kırmızı, indirim yeşil). Veri `yakitFiyatlari/guncel`
  belgesinden geliyor: panel bir önceki günü de oraya yazıyor, yani
  uygulamanın zaten okuduğu ~9 KB'lık belge yetiyor. Geçmiş serisinden
  hesaplansaydı her açılışta ilin 10 yıllık kaydı (~260 KB) inecekti.
- **Yakıt Fiyatları sayfası** (başlıktaki ⓘ düğmesi) — tarih seçip o günden
  bugüne değişimi lira ve yüzde olarak gösterir, altında günlük kayıtlar.
  10 yıllık seriyi **yalnızca bu sayfa** okuyor ve ancak sayfa açıldığında:
  `yakitGecmisiProvider`'ı başka hiçbir yer izlemiyor, dolayısıyla açılışta
  inmiyor.

Başlıktaki karşılaştırma gerçek takvim gününe bağlı: `guncel` belgesinde
`gun` ve `oncekiGun` duruyor, devir takvim günü değişince yapılıyor. Cron
aynı gün iki kez çalışırsa `oncekiGun` korunuyor — yoksa bugünün fiyatları
"dün" yerine geçip farkı sıfırlardı.

Seçilen günde kayıt yoksa en yakın **önceki** kayıt kullanılıyor ve bu
kullanıcıya yazıyla söyleniyor — sessizce başka bir günün fiyatını
göstermek yanıltıcı olurdu.

Kullanıcı kayıt olurken **il ve ilçesini** seçiyor; bilgi hem cihazda
(SharedPreferences) hem profilde (`userProfiles/{uid}`) tutuluyor. Profil
cihazlar arası tek doğru kaynak, cihazdaki kopya çevrimdışı çalışmak için.

Motorin ve benzin fiyatı **kullanıcının iline göre kendiliğinden
güncelleniyor**. Fiyatı uygulama çekmiyor: panel her gün Petrol Ofisi'nin
açık fiyat sayfasından 81 ilin fiyatını alıp `yakitFiyatlari/guncel`
belgesine yazıyor, uygulama panodan her açılışta oradan okuyor. Böylece
81 il için günde tek istek yetiyor ve ayrıştırma mantığı tek yerde
duruyor. Ayrıntısı [admin/README.md](admin/README.md) içinde.

**İl anahtarı iki yerde üretiliyor ve aynı sonucu vermek zorunda:**
`TurkeyLocations.provinceKey` (Dart) ve `ilAnahtari` (panel,
`admin/src/lib/yakit.ts`). Eşleşmezse fiyat sessizce bulunamaz — bu yüzden
`test/yakit_il_anahtari_test.dart` gerçek veriden alınmış bir fikstüre
karşı 81 ilin tamamını kontrol ediyor. Birini değiştiren ötekini de
değiştirmeli.

Gelen fiyatlar Petrol Ofisi'nin **tavsiye fiyatı**; bayiler farklı
satabiliyor. Bu yüzden:

- Kullanıcı fiyatı elle değiştirirse otomatik güncelleme **kapanıyor** —
  yoksa girdiği değer bir sonraki açılışta sessizce ezilirdi.
- Ayarlardan açılıp kapatılabiliyor, "şimdi güncelle" ile elle de
  çekilebiliyor.
- Fiyat okunamazsa eldeki değer korunuyor, kullanıcıya hata
  gösterilmiyor: yardımcı bir bilgi bu, uygulamanın çalışma şartı değil.

İl bilgisi olmayan eski kullanıcılara panoda **bir kez** soruluyor
(`IlSorma.gerekirseSor`). "Daha sonra" denirse bir daha sorulmuyor; ayar
ekranından her zaman girilebiliyor.

İlçe şimdilik yalnız bilgi olarak duruyor — Petrol Ofisi ilçe bazlı fiyat
vermiyor, il bazlı veriyor.

## 🗺️ Haritadan Alan Seçme ve Konum Paylaşma

Tarla ve yapı formlarında köşeler haritada işaretleniyor, alan
kendiliğinden hesaplanıyor. Tek dokunuş yalnızca konum kaydediyor. İşaretli
kayıtların ayrıntı sayfasında **Paylaş** ve **Haritada aç** düğmeleri var.

- **iPhone:** Apple Haritalar. Anahtar gerekmiyor.
- **Android:** Google Haritalar. Uygulama içi harita için API anahtarı
  şart; anahtar yoksa "Haritadan seç" düğmesi görünmüyor.
- **Paylaşma ve haritada açma** düz bağlantı kullanıyor, iki platformda da
  anahtarsız çalışıyor. Alıcının telefonu bilinmediği için metne hem Google
  hem Apple bağlantısı yazılıyor.

### Android anahtarı

1. [Google Cloud Console](https://console.cloud.google.com/)'da proje açıp
   faturalandırmayı etkinleştirin. Map ID kullanılmadığı sürece Android
   haritası [ücretsiz ve sınırsız](https://developers.google.com/maps/billing-and-pricing/overview),
   ama Google faturalandırma hesabını yine de istiyor.
2. **Maps SDK for Android**'i etkinleştirip bir API anahtarı oluşturun.
3. Anahtarı kısıtlayın: uygulama kısıtlaması olarak paket adı
   `com.ciftlik.ciftlik_yonetim` ve imza sertifikasının SHA-1'i, API
   kısıtlaması olarak yalnızca Maps SDK for Android. Anahtar APK içinden
   okunabildiği için asıl koruma bu.
4. `env.json` içine `GOOGLE_MAPS_ANDROID_KEY` olarak yazın ve her zamanki
   gibi `--dart-define-from-file=env.json` ile derleyin. `env.json` depoya
   girmiyor.

Harita eklentileri yerel kod içerdiği için bu özellik Shorebird yamasıyla
gönderilemez, yeni bir mağaza sürümü gerekir.

Köşeler `mapPoints` alanında `[{lat, lng}, ...]` olarak duruyor.

## 👥 Roller

| Rol | Yetki |
|-----|-------|
| `admin` | Tam yetki |
| `manager` | Yönetici (silme hariç) |
| `worker` | Kayıt ekleme/görüntüleme |
| `vet` | Sağlık kayıtları |

Yukarıdaki tablo Supabase şemasına ait. Uygulamanın Firestore'da
kullandığı roller ve `firestore.rules` ile `storage.rules`'un uyguladığı
yetkiler:

| Rol | Kayıtları okur | Kayıt yazar | Davet ve üye yönetir | Çiftliği adlandırır, siler |
|-----|:-:|:-:|:-:|:-:|
| `owner` (Sahip) | ✓ | ✓ | ✓ | ✓ |
| `admin` (Yönetici) | ✓ | ✓ | ✓ | |
| `member` (Üye) | ✓ | ✓ | | |
| `viewer` (Görüntüleyici) | ✓ | | | |

Yetki yalnızca `farms/{farmId}/members/{uid}` belgesinden okunuyor.

### Güvenlik kurallarını test etme

Testler yerel emülatörde koşuyor, canlı projeye bağlanmıyor. Node ve
JDK 21 ya da üstü gerekiyor.

```bash
cd rules-tests
npm install
npm test
```

## 📊 Enerji Hesaplama

```
Günlük tüketim = (Watt / 1000) × Günlük kullanım saati
Aylık tüketim = Günlük tüketim × Çalışma günü
Tahmini fatura = Aylık tüketim × Birim fiyat (₺/kWh)
```

## 🔔 Bildirim Türleri

- `vaccination` — Aşı zamanı
- `insurance` — Sigorta bitiş
- `maintenance` — Bakım zamanı
- `lowStock` — Düşük stok
- `inspection` — Muayene tarihi
- `pregnancy` — Doğum yaklaşıyor

## 📱 Desteklenen Platformlar

- ✅ Android (API 21+)
- ✅ iOS (14+)

## 🔮 Gelecek Özellikler

- [ ] QR/Küpe okutma
- [ ] Barkod sistemi
- [ ] AI destekli analiz
- [ ] IoT sensör entegrasyonu
- [ ] GPS takibi
- [ ] Offline sync (tam)
- [ ] Web desteği

## 📄 Lisans

MIT License
