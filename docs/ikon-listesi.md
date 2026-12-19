# İkon Listesi

Uygulamadaki her katalog tarandı. **✅** = elinizdeki sette var, **➕** = üretilmesi
gerekiyor.

Elinizdeki sette 38 ikon var; bunların 30'u bir yere oturuyor, 8'i yeni alan
açılmasını gerektiriyordu (römork ve ekipmanlar artık eklendi).

---

## 1. Hayvanlar — tür

`AppConstants.animalTypes` · 14 değer

| Değer | İkon |
|---|---|
| Sığır | ✅ (İnek/Boğa/Buzağı olarak, aşağıya bakın) |
| Koyun | ✅ |
| Keçi | ✅ |
| At | ✅ |
| Domuz | ✅ |
| Manda | ✅ (sette "Mansa" yazıyor, yazım hatası) |
| Deve | ✅ |
| Tavuk | ✅ |
| Hindi | ✅ |
| Ördek | ✅ |
| Kaz | ✅ |
| Kedi | ✅ |
| Köpek | ✅ |
| Diğer | ➕ genel hayvan ikonu (pati vb.) |

## 2. Hayvanlar — cinsiyet ve yaşa göre

Uygulama her hayvanın **cinsiyetini** ve **doğum tarihini** tutuyor, yani bunlar
tür + cinsiyet + yaştan hesaplanabilir. Türkçede bunların ayrı adları var ve
çiftçi listede onları görmek ister.

### Sığır
| Ad | Kural | İkon |
|---|---|---|
| Buzağı | 0-12 ay | ✅ |
| Dana | 12-24 ay, cinsiyet farketmez | ➕ |
| Düve | dişi, 12 ay+, hiç doğurmamış | ➕ |
| İnek | dişi, doğurmuş | ✅ |
| Tosun | erkek, 12-24 ay | ➕ |
| Boğa | erkek, yetişkin | ✅ |
| Öküz | erkek, kısırlaştırılmış | ➕ |

### Manda
| Ad | Kural | İkon |
|---|---|---|
| Malak | manda yavrusu | ➕ |
| Manda (dişi) | dişi | ✅ ortak ikon var |
| Manda boğası | erkek | ➕ |

### Koyun
| Ad | Kural | İkon |
|---|---|---|
| Kuzu | 0-6 ay | ✅ |
| Toklu | 6-12 ay | ➕ |
| Koyun | dişi, yetişkin | ✅ |
| Koç | erkek, yetişkin | ✅ |

### Keçi
| Ad | Kural | İkon |
|---|---|---|
| Oğlak | 0-6 ay | ➕ |
| Çebiç | 6-12 ay | ➕ |
| Keçi | dişi, yetişkin | ✅ |
| Teke | erkek, yetişkin | ✅ |

### At
| Ad | Kural | İkon |
|---|---|---|
| Tay | 0-3 yaş | ➕ |
| Kısrak | dişi, yetişkin | ✅ ortak ikon var |
| Aygır | erkek, yetişkin | ➕ |

### Kümes
| Ad | Kural | İkon |
|---|---|---|
| Civciv | 0-2 ay | ✅ |
| Piliç | 2-5 ay | ➕ |
| Tavuk | dişi, yetişkin | ✅ |
| **Horoz** | erkek, yetişkin | ➕ **öncelikli** |
| Hindi (dişi) / Baba hindi (erkek) | | ✅ ortak ikon var |
| Ördek / Suna (erkek) | | ✅ ortak ikon var |
| Kaz / Erkek kaz | | ✅ ortak ikon var |

**Yaş eşiklerini onaylamanız gerekiyor** — yukarıdakiler benim önerim, siz
bilirsiniz.

---

## 3. Araçlar — tip

`VehicleBrands` tip anahtarları · 9 değer

| Değer | İkon |
|---|---|
| Traktör | ✅ |
| Biçerdöver | ✅ |
| Kamyon | ✅ |
| Araç | ✅ (Otomobil) |
| Jeneratör | ✅ |
| İş Makinesi | ✅ (Kepçe) |
| Sulama Pompası | ✅ |
| **Traktör Ekipmanı** | ✅ (genel) — *bu oturumda eklendi* |
| Diğer | ➕ genel araç ikonu |

### "Araç" alt türleri
Model adından ayırt ediliyor (`getModelIcon`):

| Alt tür | İkon |
|---|---|
| Otomobil (sedan) | ✅ |
| Pikap | ✅ |
| SUV / Arazi aracı | ➕ |
| Minivan / Panelvan | ➕ |
| Motosiklet / ATV | ➕ |

---

## 4. Traktör ekipmanları — 24 cins

*Bu oturumda eklendi.* Hepsi ayrı ikon hak ediyor; şu an sadece römork var.

| Cins | İkon |
|---|---|
| Römork | ✅ |
| Damperli Römork | ➕ |
| Su Tankeri | ➕ |
| Yem Karma Römorku | ➕ |
| Pulluk | ➕ |
| Dipkazan | ➕ |
| Kültivatör | ➕ |
| Diskaro (Goble) | ➕ |
| Tırmık | ➕ |
| Merdane | ➕ |
| Toprak Frezesi | ➕ |
| Mibzer (Ekim Makinesi) | ➕ |
| Gübre Dağıtma Makinesi | ➕ |
| İlaçlama Makinesi (Pülverizatör) | ➕ |
| Çayır Biçme Makinesi | ➕ |
| Balya Makinesi | ➕ |
| Silaj Makinesi | ➕ |
| Sap Parçalama Makinesi | ➕ |
| Çapa Makinesi | ➕ |
| Patates Sökme Makinesi | ➕ |
| Pancar Sökme Makinesi | ➕ |
| Taş Toplama Makinesi | ➕ |
| Ön Yükleyici (Kepçe) | ✅ |
| Diğer | ✅ (genel ekipman) |

---

## 5. Yapılar — 9 değer

`AppConstants.buildingTypes` · sette sadece 1 tanesi var

| Değer | İkon |
|---|---|
| Ahır | ✅ |
| Ev | ➕ |
| Samanlık | ➕ |
| Depo | ➕ |
| Sağımhane | ➕ |
| Atölye | ➕ |
| Kümes | ➕ |
| Sera | ➕ |
| Diğer | ➕ |

**En büyük boşluk burası** — 9 yapıdan 8'i ikonsuz.

---

## 6. Stok kategorileri — 9 değer

| Değer | İkon |
|---|---|
| Saman | ✅ |
| İlaç | ✅ |
| Yakıt | ✅ |
| Yem | ➕ |
| Ekipman | ✅ (Traktör Ekipmanları) |
| Yedek Parça | ➕ |
| Gübre | ➕ |
| Tohum | ➕ |
| Diğer | ➕ |

---

## 7. Ürünler — 53 ürün, 6 kategori

`CropCatalog` · sette 3 ürün + 1 genel ikon var

### Kategori ikonları (6) — en verimli yol
| Kategori | İkon |
|---|---|
| Tahıl | ✅ (Diğer Tahıllar) |
| Baklagil | ➕ |
| Yem Bitkisi | ✅ (Yonca) |
| Endüstri Bitkisi | ➕ |
| Sebze | ➕ |
| Meyve | ➕ |

### Tahıl (8)
Buğday ✅ · Arpa ✅ · Mısır ➕ · Çavdar ➕ · Yulaf ➕ · Tritikale ➕ · Pirinç ➕ · Darı ➕

### Baklagil (6)
Nohut ➕ · Mercimek ➕ · Fasulye ➕ · Bakla ➕ · Bezelye ➕ · Soya ➕

### Yem Bitkisi (5)
Yonca ✅ · Korunga ➕ · Fiğ ➕ · Silajlık Mısır ➕ · Sorgum ➕

### Endüstri Bitkisi (6)
Ayçiçeği ➕ · Pamuk ➕ · Şeker Pancarı ➕ · Kanola ➕ · Tütün ➕ · Susam ➕

### Sebze (14)
Domates ➕ · Biber ➕ · Patlıcan ➕ · Salatalık ➕ · Kabak ➕ · Soğan ➕ · Sarımsak ➕ ·
Patates ➕ · Havuç ➕ · Lahana ➕ · Marul ➕ · Ispanak ➕ · Karpuz ➕ · Kavun ➕

### Meyve (14)
Elma ➕ · Armut ➕ · Kiraz ➕ · Vişne ➕ · Şeftali ➕ · Kayısı ➕ · Erik ➕ · Üzüm ➕ ·
İncir ➕ · Ceviz ➕ · Badem ➕ · Fındık ➕ · Zeytin ➕ · Nar ➕

---

## 8. Pazar kategorileri — 5 değer

| Değer | İkon |
|---|---|
| Hayvan | ✅ (tür ikonlarından) |
| Araç | ✅ |
| Tarla | ➕ tarla/arazi ikonu |
| Ürün | ✅ (tahıl) |
| Diğer | ➕ |

---

## 9. Birimler — 9 değer

Pazar ilanlarında miktar birimi (`kListingUnits`). Küçük ikon işe yarar ama
zorunlu değil.

Adet ➕ · Kg ➕ · Ton ➕ · **Balya ✅** · Çuval ➕ · Teneke ➕ · Römork ✅ · Litre ➕ · Dönüm ➕

---

## Öncelik sırası

Sette olmayan toplam **~130 ikon** var. Hepsini birden üretmek gerekmez; etkiye
göre sıra:

1. **Yapılar (8 ikon)** — tam boşluk, her yapı listesi şu an genel ikonla
   görünüyor.
2. **Horoz, Oğlak, Düve, Tosun, Dana, Tay (6 ikon)** — çiftçinin günlük
   kullandığı ayrımlar.
3. **Stok: Yem, Gübre, Tohum, Yedek Parça (4 ikon)** — sık kullanılan kategoriler.
4. **Ürün kategorileri (4 ikon)** — Baklagil, Endüstri Bitkisi, Sebze, Meyve.
   53 ürünün tamamı yerine 6 kategori ikonu çoğu yeri kapatır.
5. **Traktör ekipmanları (20 ikon)** — yeni eklendiği için şu an hepsi aynı
   genel ikonu kullanıyor.
6. **Ürünlerin tamamı (49 ikon)** — en çok emek isteyen, en az acil olan.

İlk dört madde **22 ikon** ve uygulamadaki boşlukların neredeyse tamamını kapatır.

---

## Üretim notları

**Saydam PNG isteyin.** Elinizdeki set JPEG ve krem zeminli; uygulamaya böyle
konursa her ikonun arkasında krem bir kare görünür, koyu temada iyice belli olur.

**Çözünürlük.** Mevcut set 1344×756, ikon başına ~168×151 piksel. Listelerde
44-56 punto gösterimde 3x ekrana tam oturuyor, daha büyüğü bulanıklaşır. Yeni
setleri ikon başına **256×256** isterseniz her yerde rahat ederiz.

**Aynı üslup.** Yeni setleri üretirken mevcut setin üslubunu tarif edin:
beyaz/krem zeminde, yumuşak gölgeli, hafif üç boyutlu, gerçekçi ama sade.
