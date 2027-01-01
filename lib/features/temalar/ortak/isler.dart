import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/router/app_router.dart';
import '../../../core/utils/farm_icons.dart';
import '../../../shared/utils/turkish_text.dart';
import '../../animals/domain/entities/animal.dart';
import '../../animals/presentation/providers/animals_provider.dart';
import '../../notifications/domain/entities/app_notification.dart';
import '../../notifications/presentation/providers/notifications_provider.dart';
import '../../stock/presentation/pages/stock_list_page.dart'
    show stokHareketiEkle;
import '../../stock/presentation/providers/stock_provider.dart';
import '../../vehicles/presentation/pages/vehicle_detail_page.dart'
    show showMaintenanceCompleteSheet;
import '../../vehicles/presentation/providers/vehicles_provider.dart';
import 'asi_tamamla.dart';

enum IsTuru { asi, dogum, bakim, ariza, stok, belge }

/// Bildirimden uretilen, ekranda gosterilecek is.
///
/// Klasik ana sayfa bildirimi oldugu gibi yaziyor ("Bugün Aşı Zamanı" +
/// uzun cumle). Yeni temalar isi hayvanin ya da aracin adiyla
/// gosterdigi icin ayni bilgi burada parcalara ayriliyor.
class CiftlikIsi {
  final AppNotification bildirim;
  final IsTuru tur;

  /// Isin sahibi: hayvanin adi, aracin plakasi, stok kalemi.
  final String baslik;

  /// Ne yapilacagi, tam cumle: "Bugün şap aşısı yapılacak".
  final String aciklama;

  /// Liste kartindaki kisa etiket: "Bugün aşı".
  final String rozet;

  /// Isi bitiren dugmenin yazisi.
  final String dugme;

  /// Kac gun kaldigi. Dusuk stok ve ariza beklemez: 0.
  final int gun;

  final String? gorsel;

  const CiftlikIsi({
    required this.bildirim,
    required this.tur,
    required this.baslik,
    required this.aciklama,
    required this.rozet,
    required this.dugme,
    required this.gun,
    this.gorsel,
  });

  bool get bugun => gun <= 0;
  String? get varlikId => bildirim.entityId;
}

int _gunFarki(DateTime t) {
  final simdi = DateTime.now();
  return DateTime(
    t.year,
    t.month,
    t.day,
  ).difference(DateTime(simdi.year, simdi.month, simdi.day)).inDays;
}

/// 4.0 → "4", 2.5 → "2,5".
String sade(double sayi) => sayi == sayi.roundToDouble()
    ? sayi.toInt().toString()
    : sayi.toStringAsFixed(1).replaceAll('.', ',');

String _neZaman(int gun) =>
    gun <= 0 ? 'Bugün' : (gun == 1 ? 'Yarın' : '$gun gün sonra');

String _kucukBasla(String s) => s.isEmpty
    ? s
    : (s[0] == 'İ' ? 'i' : (s[0] == 'I' ? 'ı' : s[0].toLowerCase())) +
          s.substring(1);

/// "Şap" → "şap aşısı". Kullanici adin icine "aşı" yazdiysa tekrar etmez.
String _asiAdi(String ad) {
  final sade = ad.trim();
  final kucuk = _kucukBasla(sade);
  return trNormalize(sade).contains('asi') ? kucuk : '$kucuk aşısı';
}

const _belgeOnEki = 'doc_';
const _isOnEkleri = [
  'vacc_',
  'birth_',
  'maint_',
  'broken_',
  'stock_',
  _belgeOnEki,
];

/// Yapilacak isler, en acil olan basta.
///
/// Kaynak [notificationsProvider]: yeni bir hatirlatma kurali eklenince iki
/// yerde birden yazmak gerekmesin. Siralama farkli — bildirim listesi en
/// ileri tarihi basa koyuyor, burada once bugunun isi gelmeli.
final ciftlikIsleriProvider = Provider<List<CiftlikIsi>>((ref) {
  final bildirimler = ref.watch(notificationsProvider);
  final hayvanlar = ref.watch(animalsNotifierProvider);
  final asilar = ref.watch(vaccinationsNotifierProvider);
  final araclar = ref.watch(vehiclesNotifierProvider);
  final bakimlar = ref.watch(maintenanceNotifierProvider);
  final stoklar = ref.watch(stockNotifierProvider);

  String? hayvanGorseli(Animal? h) => h == null
      ? null
      : FarmIcons.animal(h.type, cinsiyet: h.gender, dogum: h.birthDate);

  CiftlikIsi? cevir(AppNotification b) {
    if (b.id.startsWith('vacc_')) {
      final hayvan = hayvanlar.where((h) => h.id == b.entityId).firstOrNull;
      final asi = asilar.where((a) => 'vacc_${a.id}' == b.id).firstOrNull;
      if (asi == null) return null;
      final gun = _gunFarki(b.scheduledAt);
      return CiftlikIsi(
        bildirim: b,
        tur: IsTuru.asi,
        baslik: hayvan?.displayName ?? 'Hayvan',
        aciklama: '${_neZaman(gun)} ${_asiAdi(asi.vaccineName)} yapılacak',
        rozet: gun <= 0 ? 'Bugün aşı' : 'Aşıya $gun gün',
        dugme: 'Aşıyı yaptım',
        gun: gun,
        gorsel: hayvanGorseli(hayvan),
      );
    }
    if (b.id.startsWith('birth_')) {
      final hayvan = hayvanlar.where((h) => h.id == b.entityId).firstOrNull;
      final gun = _gunFarki(b.scheduledAt);
      return CiftlikIsi(
        bildirim: b,
        tur: IsTuru.dogum,
        baslik: hayvan?.displayName ?? 'Hayvan',
        aciklama: '${_neZaman(gun)} doğum bekleniyor',
        rozet: gun <= 0 ? 'Bugün doğum' : 'Doğuma $gun gün',
        dugme: 'Yavruyu kaydet',
        gun: gun,
        gorsel: hayvanGorseli(hayvan),
      );
    }
    if (b.id.startsWith('maint_')) {
      final bakim = bakimlar.where((m) => m.id == b.entityId).firstOrNull;
      if (bakim == null) return null;
      final arac = araclar.where((a) => a.id == bakim.vehicleId).firstOrNull;
      final gun = _gunFarki(b.scheduledAt);
      return CiftlikIsi(
        bildirim: b,
        tur: IsTuru.bakim,
        baslik: arac?.plate ?? arac?.displayName.trim() ?? 'Araç',
        aciklama: '${_neZaman(gun)} ${_kucukBasla(bakim.maintenanceType)}',
        rozet: gun <= 0 ? 'Bugün bakım' : 'Bakıma $gun gün',
        dugme: 'Bakımı yaptım',
        gun: gun,
        gorsel: arac == null
            ? null
            : FarmIcons.vehicle(arac.type, model: arac.model),
      );
    }
    if (b.id.startsWith('broken_')) {
      final arac = araclar.where((a) => a.id == b.entityId).firstOrNull;
      return CiftlikIsi(
        bildirim: b,
        tur: IsTuru.ariza,
        baslik: arac?.plate ?? arac?.displayName.trim() ?? 'Araç',
        aciklama: 'Arızalı, tamir bekliyor',
        rozet: 'Arızalı',
        dugme: 'Aracı aç',
        gun: 0,
        gorsel: arac == null
            ? null
            : FarmIcons.vehicle(arac.type, model: arac.model),
      );
    }
    if (b.id.startsWith('stock_')) {
      final kalem = stoklar.where((s) => s.id == b.entityId).firstOrNull;
      if (kalem == null) return null;
      final bitti = kalem.currentQuantity <= 0;
      return CiftlikIsi(
        bildirim: b,
        tur: IsTuru.stok,
        baslik: kalem.name,
        aciklama: bitti
            ? 'Bitti, en az ${sade(kalem.minimumQuantity)} ${kalem.unit} olmalı'
            : '${sade(kalem.currentQuantity)} ${kalem.unit} kaldı, '
                  'en az ${sade(kalem.minimumQuantity)} olmalı',
        rozet: bitti ? 'Bitti' : 'Azaldı',
        dugme: 'Stok gir',
        gun: 0,
        gorsel: FarmIcons.stock(kalem.category),
      );
    }
    // Gerisi is degil haber; digerBildirimlerProvider'da.
    if (!b.id.startsWith(_belgeOnEki)) return null;
    final gun = _gunFarki(b.scheduledAt);
    return CiftlikIsi(
      bildirim: b,
      tur: IsTuru.belge,
      baslik: b.body.split(' — ').first,
      aciklama:
          '${b.body.split(' — ').last}, ${_kucukBasla(_neZaman(gun))} '
          'bitiyor',
      rozet: gun <= 0 ? 'Belge bitiyor' : 'Belgeye $gun gün',
      dugme: 'Belgelere bak',
      gun: gun,
    );
  }

  final isler = [for (final b in bildirimler) ?cevir(b)];
  // Ayni gun icinde once canli, sonra arac, sonra stok: enum sirasi.
  isler.sort((a, b) {
    final gun = a.gun.compareTo(b.gun);
    return gun != 0 ? gun : a.tur.index.compareTo(b.tur.index);
  });
  return isler;
});

/// Yapilacak is olmayan bildirimler. Kupeye ya da is satirina cevrilemiyor
/// ama ana sayfada gorunmeli; yeni bir bildirim turu eklenince sessizce
/// kaybolmasin diye "is olmayan her sey" olarak tanimli.
final digerBildirimlerProvider = Provider<List<AppNotification>>(
  (ref) => [
    for (final b in ref.watch(notificationsProvider))
      if (!_isOnEkleri.any(b.id.startsWith)) b,
  ],
);

/// Haberin sayfasi: katilma isteginin sonucu uyelere, gerisi bildirimlere.
void haberiAc(BuildContext context, AppNotification b) => context.push(
  b.entityType == 'farmRequest'
      ? AppRoutes.farmMembers
      : AppRoutes.notifications,
);

/// "Bugün 2 iş var" / "Bugün iş yok".
String islerBasligi(List<CiftlikIsi> isler) {
  final bugun = isler.where((i) => i.bugun).length;
  if (bugun > 0) return 'Bugün $bugun iş var';
  return isler.isEmpty ? 'Bugün iş yok' : 'Bugün iş yok, sırada olanlar';
}

/// Isin dugmesi: isi bitiren formu acar.
void isiBitir(BuildContext context, WidgetRef ref, CiftlikIsi isi) {
  switch (isi.tur) {
    case IsTuru.asi:
      final asi = ref
          .read(vaccinationsNotifierProvider)
          .where((a) => 'vacc_${a.id}' == isi.bildirim.id)
          .firstOrNull;
      if (asi != null) asiTamamlaAc(context, ref, asi, isi.baslik);
    case IsTuru.dogum:
      final anne = ref
          .read(animalsNotifierProvider)
          .where((h) => h.id == isi.varlikId)
          .firstOrNull;
      if (anne != null) context.push(yavruKaydiYolu(anne));
    case IsTuru.bakim:
      final bakim = ref
          .read(maintenanceNotifierProvider)
          .where((m) => m.id == isi.varlikId)
          .firstOrNull;
      if (bakim != null) {
        showMaintenanceCompleteSheet(context, ref, bakim, isi.baslik);
      }
    case IsTuru.stok:
      final kalem = ref
          .read(stockNotifierProvider)
          .where((s) => s.id == isi.varlikId)
          .firstOrNull;
      if (kalem != null) {
        stokHareketiEkle(
          context,
          ref,
          id: kalem.id,
          ad: kalem.name,
          birim: kalem.unit,
        );
      }
    case IsTuru.ariza || IsTuru.belge:
      isinSahibiniAc(context, isi);
  }
}

/// Isin kendisine dokununca: hayvanin, aracin ya da kalemin sayfasi.
void isinSahibiniAc(BuildContext context, CiftlikIsi isi) {
  final id = isi.varlikId;
  final yol = switch (isi.tur) {
    _ when id == null => AppRoutes.notifications,
    IsTuru.asi || IsTuru.dogum => '${AppRoutes.animals}/detail/$id',
    // Bakim bildiriminde farmId alani aracin kimligini tasiyor.
    IsTuru.bakim => '${AppRoutes.vehicles}/detail/${isi.bildirim.farmId}',
    IsTuru.ariza => '${AppRoutes.vehicles}/detail/$id',
    IsTuru.stok => '${AppRoutes.stock}/detail/$id',
    IsTuru.belge => AppRoutes.documents,
  };
  context.push(yol);
}

/// Dogum isinden acilan yavru formu; anne ve baba bilgisi dolu gelir.
/// Klasik ana sayfadaki dogum bildirimiyle ayni sonucu vermeli.
String yavruKaydiYolu(Animal anne) {
  final sorgu = <String, String>{'motherId': anne.id};
  final es = anne.inseminationMateId;
  final notlar = <String>[];
  if (es != null && es != '__other__') {
    sorgu['fatherId'] = es;
  } else if (es == '__other__') {
    void ekle(String ad, String? deger) {
      if (deger?.isNotEmpty ?? false) notlar.add('$ad: $deger');
    }

    ekle('Baba', anne.otherMateName);
    ekle('Yaş', anne.otherMateAge);
    ekle('Sahibi', anne.otherMateOwner);
  } else if (anne.inseminationType == InseminationType.artificial) {
    notlar.add('Suni tohumlama');
    if (anne.semenBrand?.isNotEmpty ?? false) {
      notlar.add('Marka: ${anne.semenBrand}');
    }
    if (anne.inseminationVet?.isNotEmpty ?? false) {
      notlar.add('Veteriner: ${anne.inseminationVet}');
    }
  }
  if (notlar.isNotEmpty) sorgu['notes'] = notlar.join(', ');
  return Uri(
    path: '${AppRoutes.animals}/add',
    queryParameters: sorgu,
  ).toString();
}
