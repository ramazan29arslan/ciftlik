import 'package:equatable/equatable.dart';
import 'package:intl/intl.dart';

import '../../../core/models/document_model.dart';
import '../../../shared/utils/turkish_text.dart';
import '../../animals/domain/entities/animal.dart';
import '../../stock/domain/entities/stock_item.dart';
import '../../vehicles/domain/entities/vehicle.dart';

/// Bildirimlerin geldiği saat (telefonun yerel saati).
const bildirimSaati = 8;

/// Aynı anda kurulu durabilecek bildirim sayısı.
///
/// iOS uygulama başına en fazla 64 bekleyen bildirim tutuyor, fazlasını
/// sessizce atıyor. Sınıra dayanmadan en yakın olanları biz seçiyoruz.
const enFazlaBildirim = 60;

// Tarihten kaç gün önce haber verileceği. Hepsi uygulama içi listenin
// pencerelerinin içinde (aşı/bakım 30, doğum 15, belge 10 gün): bildirime
// dokunan kullanıcı aynı uyarıyı Bildirimler sayfasında da görüyor.
const _tarihGunleri = [7, 1, 0];
const _dogumGunleri = [7, 3, 1, 0];

/// Stok uyarısı haftada bir yineleniyor; uygulama hiç açılmazsa bu kadar
/// gün sonra susuyor.
const _stokUfku = 30;

const _enFazlaSatir = 6;
const _enFazlaAd = 3;

/// Telefonda belli bir güne kurulacak bildirim. Bir güne en fazla bir tane.
class PlanliBildirim extends Equatable {
  /// Güne sabit (20270120 gibi): plan yenilenince aynı günün bildirimi
  /// ikinci kez kurulmuyor, üzerine yazılıyor.
  final int kimlik;
  final DateTime zaman;
  final String baslik;
  final String metin;

  const PlanliBildirim({
    required this.kimlik,
    required this.zaman,
    required this.baslik,
    required this.metin,
  });

  @override
  List<Object?> get props => [kimlik, zaman, baslik, metin];
}

/// Çiftlik verisinden telefona kurulacak bildirimleri çıkarır.
///
/// Aynı güne düşen her şey TEK bildirimde toplanıyor. Ayrı ayrı kurulsaydı
/// sürü aşısında telefon 50 kez öterdi, iOS sınırı dolardı ve Android az
/// kullanılan uygulamaların alarmlarını saatlere yayardı.
List<PlanliBildirim> hatirlatmaPlani({
  required DateTime simdi,
  required List<Animal> hayvanlar,
  required List<AnimalVaccination> asilar,
  required List<Vehicle> araclar,
  required List<MaintenanceRecord> bakimlar,
  required List<StockItem> stoklar,
  required List<EntityDocument> belgeler,
}) {
  final gunler = <DateTime, List<_Kalem>>{};

  void ekle(DateTime gun, _Kalem kalem) {
    final zaman = DateTime(gun.year, gun.month, gun.day, bildirimSaati);
    if (!zaman.isAfter(simdi)) return;
    gunler.putIfAbsent(zaman, () => []).add(kalem);
  }

  void tariheGore(
    DateTime tarih,
    List<int> kacGunOnce,
    _Tur tur,
    String varlik, [
    String konu = '',
  ]) {
    for (final n in kacGunOnce) {
      ekle(
        DateTime(tarih.year, tarih.month, tarih.day - n),
        _Kalem(tur, n, varlik, konu),
      );
    }
  }

  final suruler = {
    for (final h in hayvanlar)
      if (h.status == AnimalStatus.active) h.id: h,
  };
  final filo = {
    for (final a in araclar)
      if (a.status != VehicleStatus.sold) a.id: a,
  };

  // ── Aşı ──
  // Aşı erken yapılıp yeni kayıt açıldıysa eski kaydın "sonraki tarih"i
  // hâlâ duruyor; hayvan başına her aşının yalnız son kaydı geçerli.
  final sonAsi = <(String, String), DateTime>{};
  for (final a in asilar) {
    final anahtar = (a.animalId, trNormalize(a.vaccineName));
    final onceki = sonAsi[anahtar];
    if (onceki == null || a.vaccinationDate.isAfter(onceki)) {
      sonAsi[anahtar] = a.vaccinationDate;
    }
  }
  for (final a in asilar) {
    final hayvan = suruler[a.animalId];
    final sonraki = a.nextVaccinationDate;
    if (hayvan == null || sonraki == null) continue;
    final son = sonAsi[(a.animalId, trNormalize(a.vaccineName))]!;
    if (a.vaccinationDate.isBefore(son)) continue;
    tariheGore(
      sonraki,
      _tarihGunleri,
      _Tur.asi,
      hayvan.displayName,
      a.vaccineName.trim(),
    );
  }

  // ── Doğum ──
  // Erken doğumda tohumlama tarihi hayvanın üstünde kalıyor; tohumlamadan
  // sonra doğmuş bir yavrusu varsa o gebelik bitmiş demektir.
  for (final h in suruler.values) {
    final beklenen = h.expectedBirthDate;
    if (beklenen == null) continue;
    final dogurdu = hayvanlar.any(
      (y) =>
          y.motherId == h.id &&
          (y.birthDate?.isAfter(h.inseminationDate!) ?? false),
    );
    if (dogurdu) continue;
    tariheGore(beklenen, _dogumGunleri, _Tur.dogum, h.displayName);
  }

  // ── Bakım ──
  for (final b in bakimlar) {
    final arac = filo[b.vehicleId];
    final sonraki = b.nextMaintenanceDate;
    if (arac == null || sonraki == null) continue;
    tariheGore(
      sonraki,
      _tarihGunleri,
      _Tur.bakim,
      arac.plate ?? arac.displayName,
      b.maintenanceType,
    );
  }

  // ── Belge (sigorta, muayene...) ──
  final elden = {
    for (final h in hayvanlar)
      if (!suruler.containsKey(h.id)) h.id,
    for (final a in araclar)
      if (!filo.containsKey(a.id)) a.id,
  };
  for (final d in belgeler) {
    final bitis = d.expiryDate;
    if (bitis == null || elden.contains(d.entityId)) continue;
    tariheGore(bitis, _tarihGunleri, _Tur.belge, d.entityName, d.title);
  }

  // ── Düşük stok ──
  // Tarihi yok: miktarın değiştiği günün ertesi sabahı, sonra haftada bir.
  for (final s in stoklar.where((s) => s.isLowStock)) {
    final t = s.updatedAt;
    final son = simdi.add(const Duration(days: _stokUfku));
    for (var gun = 1; ; gun = gun == 1 ? 7 : gun + 7) {
      final hedef = DateTime(t.year, t.month, t.day + gun);
      if (hedef.isAfter(son)) break;
      ekle(
        hedef,
        _Kalem(
          _Tur.stok,
          0,
          '${s.name}: ${_miktar(s.currentQuantity)} ${s.unit} kaldı '
              '(en az ${_miktar(s.minimumQuantity)} ${s.unit})',
          '',
        ),
      );
    }
  }

  final sirali = gunler.keys.toList()..sort();
  return [
    for (final zaman in sirali.take(enFazlaBildirim))
      _topla(zaman, gunler[zaman]!),
  ];
}

String _miktar(double m) => NumberFormat('#,##0.#', 'tr_TR').format(m);

// Sıra, bildirimdeki satır sırasını da belirliyor.
enum _Tur { dogum, asi, bakim, belge, stok }

class _Kalem {
  final _Tur tur;
  final int kalanGun;
  final String varlik;
  final String konu;
  const _Kalem(this.tur, this.kalanGun, this.varlik, this.konu);

  String get baslik {
    final nezaman = switch (kalanGun) {
      0 => 'Bugün',
      1 => 'Yarın',
      _ => '$kalanGun gün sonra',
    };
    return switch (tur) {
      _Tur.dogum => '$nezaman doğum bekleniyor',
      _Tur.asi => '$nezaman aşı zamanı',
      _Tur.bakim => '$nezaman bakım zamanı',
      _Tur.belge => 'Belge ${nezaman.toLowerCase()} bitiyor',
      _Tur.stok => 'Düşük stok',
    };
  }

  String get birim => switch (tur) {
    _Tur.dogum || _Tur.asi => 'hayvan',
    _Tur.bakim => 'araç',
    _Tur.belge => 'kayıt',
    _Tur.stok => 'ürün',
  };
}

PlanliBildirim _topla(DateTime zaman, List<_Kalem> kalemler) {
  // Aynı işi bekleyenler tek satır: "Sarıkız, Karakız — Şap".
  final gruplar = <(_Tur, int, String), List<_Kalem>>{};
  for (final k in kalemler) {
    gruplar.putIfAbsent((k.tur, k.kalanGun, k.konu), () => []).add(k);
  }
  final sirali = gruplar.values.toList()
    ..sort((a, b) {
      // Stok bir güne bağlı değil; tarihli işlerin altında dursun.
      int sira(_Kalem k) => k.tur == _Tur.stok ? 1000 : k.kalanGun * 10;
      return (sira(a.first) + a.first.tur.index).compareTo(
        sira(b.first) + b.first.tur.index,
      );
    });

  String icerik(List<_Kalem> grup) {
    final adlar = {for (final k in grup) k.varlik};
    final kim = adlar.length > _enFazlaAd
        ? '${adlar.length} ${grup.first.birim}'
        : adlar.join(', ');
    final konu = grup.first.konu;
    return konu.isEmpty ? kim : '$kim — $konu';
  }

  final tek = sirali.length == 1;
  final satirlar = [
    for (final g in sirali.take(_enFazlaSatir))
      '${g.first.baslik}: ${icerik(g)}',
    if (sirali.length > _enFazlaSatir)
      've ${sirali.length - _enFazlaSatir} hatırlatma daha',
  ];
  return PlanliBildirim(
    kimlik: zaman.year * 10000 + zaman.month * 100 + zaman.day,
    zaman: zaman,
    baslik: tek
        ? sirali.single.first.baslik
        : '${sirali.length} hatırlatmanız var',
    metin: tek ? icerik(sirali.single) : satirlar.join('\n'),
  );
}
