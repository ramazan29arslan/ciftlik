import 'package:ciftlik_yonetim/core/models/document_model.dart';
import 'package:ciftlik_yonetim/features/animals/domain/entities/animal.dart';
import 'package:ciftlik_yonetim/features/notifications/domain/hatirlatma_plani.dart';
import 'package:ciftlik_yonetim/features/stock/domain/entities/stock_item.dart';
import 'package:ciftlik_yonetim/features/vehicles/domain/entities/vehicle.dart';
import 'package:flutter_test/flutter_test.dart';

/// Yanlis planlanan bildirim sessizce kaybolur: kullanici asiyi kacirir
/// ama uygulama hicbir hata gostermez. Bu yuzden takvim burada sinaniyor.
void main() {
  // Cuma ogleden sonra; o gunun sabah bildirimi coktan gecmis.
  final simdi = DateTime(2027, 1, 1, 14, 30);

  Animal hayvan(
    String id, {
    String? ad,
    AnimalStatus durum = AnimalStatus.active,
    DateTime? tohumlama,
    String tur = 'Sığır',
    String? anne,
    DateTime? dogum,
  }) => Animal(
    id: id,
    farmId: 'c',
    tagNumber: 'TR-$id',
    name: ad,
    type: tur,
    status: durum,
    motherId: anne,
    birthDate: dogum,
    inseminationDate: tohumlama,
    createdAt: simdi,
    updatedAt: simdi,
  );

  AnimalVaccination asi(
    String hayvanId, {
    required DateTime? sonraki,
    String ad = 'Şap',
    DateTime? yapildi,
  }) => AnimalVaccination(
    id: 'asi-$hayvanId-$ad-$sonraki',
    animalId: hayvanId,
    vaccineName: ad,
    vaccinationDate: yapildi ?? DateTime(2026, 7, 1),
    nextVaccinationDate: sonraki,
  );

  Vehicle arac(String id, {VehicleStatus durum = VehicleStatus.active}) =>
      Vehicle(
        id: id,
        farmId: 'c',
        type: 'Traktör',
        brand: 'Massey',
        model: '240',
        plate: '42 ABC $id',
        status: durum,
        createdAt: simdi,
        updatedAt: simdi,
      );

  MaintenanceRecord bakim(String aracId, DateTime? sonraki) =>
      MaintenanceRecord(
        id: 'bakim-$aracId',
        vehicleId: aracId,
        maintenanceType: 'Yağ değişimi',
        maintenanceDate: DateTime(2026, 7, 1),
        nextMaintenanceDate: sonraki,
      );

  StockItem stok(
    String ad, {
    double miktar = 2,
    double enAz = 10,
    required DateTime degisti,
  }) => StockItem(
    id: ad,
    farmId: 'c',
    name: ad,
    category: 'Yem',
    unit: 'kg',
    currentQuantity: miktar,
    minimumQuantity: enAz,
    createdAt: degisti,
    updatedAt: degisti,
  );

  EntityDocument belge(DateTime? bitis, {String varlikId = '1'}) =>
      EntityDocument(
        id: 'belge-$bitis',
        farmId: 'c',
        entityId: varlikId,
        entityType: EntityType.vehicle,
        entityName: '42 ABC 1',
        title: 'Trafik Sigortası',
        docType: DocType.trafikSigortasi,
        expiryDate: bitis,
        createdAt: simdi,
        updatedAt: simdi,
      );

  List<PlanliBildirim> kur({
    DateTime? an,
    List<Animal> hayvanlar = const [],
    List<AnimalVaccination> asilar = const [],
    List<Vehicle> araclar = const [],
    List<MaintenanceRecord> bakimlar = const [],
    List<StockItem> stoklar = const [],
    List<EntityDocument> belgeler = const [],
  }) => hatirlatmaPlani(
    simdi: an ?? simdi,
    hayvanlar: hayvanlar,
    asilar: asilar,
    araclar: araclar,
    bakimlar: bakimlar,
    stoklar: stoklar,
    belgeler: belgeler,
  );

  List<DateTime> zamanlar(List<PlanliBildirim> plan) => [
    for (final b in plan) b.zaman,
  ];

  group('Aşı', () {
    test('7 gün önce, bir gün önce ve günü sabah 8 de haber verir', () {
      final plan = kur(
        hayvanlar: [hayvan('1', ad: 'Sarıkız')],
        asilar: [asi('1', sonraki: DateTime(2027, 1, 20))],
      );

      expect(zamanlar(plan), [
        DateTime(2027, 1, 13, 8),
        DateTime(2027, 1, 19, 8),
        DateTime(2027, 1, 20, 8),
      ]);
      expect(
        [for (final b in plan) b.baslik],
        ['7 gün sonra aşı zamanı', 'Yarın aşı zamanı', 'Bugün aşı zamanı'],
      );
      expect(plan.last.metin, 'Sarıkız — Şap');
    });

    test('geçmiş saate bildirim kurmaz', () {
      // Asi bugun ama saat 14:30; 08:00 bildirimi icin gec kalindi.
      final plan = kur(
        hayvanlar: [hayvan('1')],
        asilar: [asi('1', sonraki: DateTime(2027, 1, 1))],
      );
      expect(plan, isEmpty);
    });

    test('sabah 8 den önce bakılırsa bugünün bildirimi kurulur', () {
      final plan = kur(
        an: DateTime(2027, 1, 1, 6),
        hayvanlar: [hayvan('1')],
        asilar: [asi('1', sonraki: DateTime(2027, 1, 1))],
      );
      expect(zamanlar(plan), [DateTime(2027, 1, 1, 8)]);
    });

    test('tarihin saat kısmı günü kaydırmaz', () {
      final plan = kur(
        hayvanlar: [hayvan('1')],
        asilar: [asi('1', sonraki: DateTime(2027, 1, 3, 23, 59))],
      );
      expect(zamanlar(plan).last, DateTime(2027, 1, 3, 8));
    });

    test('satılan, ölen ve kaydı silinen hayvan için haber vermez', () {
      final gun = DateTime(2027, 1, 20);
      final plan = kur(
        hayvanlar: [
          hayvan('1', durum: AnimalStatus.sold),
          hayvan('2', durum: AnimalStatus.dead),
          hayvan('3', durum: AnimalStatus.transferred),
        ],
        asilar: [
          for (final id in ['1', '2', '3', 'silinmis']) asi(id, sonraki: gun),
        ],
      );
      expect(plan, isEmpty);
    });

    test('aşı erken yapıldıysa eski kaydın tarihi için haber vermez', () {
      final plan = kur(
        hayvanlar: [hayvan('1')],
        asilar: [
          asi(
            '1',
            sonraki: DateTime(2027, 1, 20),
            yapildi: DateTime(2026, 7, 1),
          ),
          // Ayni asi yilbasindan once yapilmis; yazimi farkli.
          asi('1', ad: ' ŞAP', sonraki: null, yapildi: DateTime(2026, 12, 30)),
        ],
      );
      expect(plan, isEmpty);
    });

    test('başka bir aşının yapılmış olması hatırlatmayı düşürmez', () {
      final plan = kur(
        hayvanlar: [hayvan('1')],
        asilar: [
          asi('1', sonraki: DateTime(2027, 1, 20)),
          asi(
            '1',
            ad: 'Brusella',
            sonraki: null,
            yapildi: DateTime(2026, 12, 30),
          ),
        ],
      );
      expect(plan, hasLength(3));
    });
  });

  group('Doğum', () {
    test('7, 3 ve 1 gün önce, bir de beklenen gün haber verir', () {
      // Sigirda 283 gun: 2026-04-12 + 283 = 2027-01-20.
      final plan = kur(
        hayvanlar: [
          hayvan('1', ad: 'Karakız', tohumlama: DateTime(2026, 4, 12)),
        ],
      );
      expect(zamanlar(plan), [
        DateTime(2027, 1, 13, 8),
        DateTime(2027, 1, 17, 8),
        DateTime(2027, 1, 19, 8),
        DateTime(2027, 1, 20, 8),
      ]);
      expect(plan.last.baslik, 'Bugün doğum bekleniyor');
      expect(plan.last.metin, 'Karakız');
    });

    test('yavrusu kaydedildiyse beklenen tarih için haber vermez', () {
      final plan = kur(
        hayvanlar: [
          hayvan('1', tohumlama: DateTime(2026, 4, 12)),
          hayvan('2', anne: '1', dogum: DateTime(2026, 12, 31)),
        ],
      );
      expect(plan, isEmpty);
    });

    test('önceki doğumdan olan yavru yeni gebeliği kapatmaz', () {
      final plan = kur(
        hayvanlar: [
          hayvan('1', tohumlama: DateTime(2026, 4, 12)),
          hayvan('2', anne: '1', dogum: DateTime(2025, 12, 31)),
        ],
      );
      expect(plan, hasLength(4));
    });
  });

  group('Bakım ve belge', () {
    test('bakım için araç plakası ve bakım türü yazılır', () {
      final plan = kur(
        araclar: [arac('1')],
        bakimlar: [bakim('1', DateTime(2027, 1, 20))],
      );
      expect(zamanlar(plan), [
        DateTime(2027, 1, 13, 8),
        DateTime(2027, 1, 19, 8),
        DateTime(2027, 1, 20, 8),
      ]);
      expect(plan.last.baslik, 'Bugün bakım zamanı');
      expect(plan.last.metin, '42 ABC 1 — Yağ değişimi');
    });

    test('satılan aracın bakımı ve belgesi için haber vermez', () {
      final plan = kur(
        araclar: [arac('1', durum: VehicleStatus.sold)],
        bakimlar: [bakim('1', DateTime(2027, 1, 20))],
        belgeler: [belge(DateTime(2027, 1, 20))],
      );
      expect(plan, isEmpty);
    });

    test('belge bitişi haber verilir', () {
      final plan = kur(
        araclar: [arac('1')],
        belgeler: [belge(DateTime(2027, 1, 20)), belge(null)],
      );
      expect(plan, hasLength(3));
      expect(plan.last.baslik, 'Belge bugün bitiyor');
      expect(plan.last.metin, '42 ABC 1 — Trafik Sigortası');
    });
  });

  group('Stok', () {
    test('ertesi sabah, sonra haftada bir hatırlatır', () {
      final plan = kur(stoklar: [stok('Yem', degisti: simdi)]);
      expect(zamanlar(plan), [
        DateTime(2027, 1, 2, 8),
        DateTime(2027, 1, 8, 8),
        DateTime(2027, 1, 15, 8),
        DateTime(2027, 1, 22, 8),
        DateTime(2027, 1, 29, 8),
      ]);
      expect(plan.first.baslik, 'Düşük stok');
      expect(plan.first.metin, 'Yem: 2 kg kaldı (en az 10 kg)');
    });

    test('aylardır düşük duran ürün de haftalık düzenini korur', () {
      final plan = kur(
        stoklar: [stok('Yem', degisti: DateTime(2026, 10, 1, 17))],
      );
      // 1 Ekim + 14 hafta = 7 Ocak.
      expect(plan.first.zaman, DateTime(2027, 1, 7, 8));
      expect(plan, hasLength(4));
    });

    test('yeterli stok için haber vermez', () {
      final plan = kur(stoklar: [stok('Yem', miktar: 10.5, degisti: simdi)]);
      expect(plan, isEmpty);
    });

    test('küsuratlı miktar Türkçe yazılır', () {
      final plan = kur(stoklar: [stok('Yem', miktar: 2.5, degisti: simdi)]);
      expect(plan.first.metin, 'Yem: 2,5 kg kaldı (en az 10 kg)');
    });
  });

  group('Aynı güne düşenler', () {
    final gun = DateTime(2027, 1, 20);

    test('tek bildirimde toplanır', () {
      final plan = kur(
        hayvanlar: [
          hayvan('1', ad: 'Sarıkız', tohumlama: DateTime(2026, 4, 12)),
        ],
        asilar: [asi('1', sonraki: gun)],
        araclar: [arac('1')],
        bakimlar: [bakim('1', DateTime(2027, 1, 21))],
      );
      final o = plan.singleWhere((b) => b.zaman == DateTime(2027, 1, 20, 8));
      expect(o.baslik, '3 hatırlatmanız var');
      expect(o.metin.split('\n'), [
        'Bugün doğum bekleniyor: Sarıkız',
        'Bugün aşı zamanı: Sarıkız — Şap',
        'Yarın bakım zamanı: 42 ABC 1 — Yağ değişimi',
      ]);
    });

    test('aynı aşı birkaç hayvandaysa adlar tek satırda', () {
      final plan = kur(
        hayvanlar: [
          hayvan('1', ad: 'Sarıkız'),
          hayvan('2'),
        ],
        asilar: [
          asi('1', sonraki: gun),
          asi('2', sonraki: gun),
        ],
      );
      expect(plan.last.baslik, 'Bugün aşı zamanı');
      expect(plan.last.metin, 'Sarıkız, TR-2 — Şap');
    });

    test('sürü aşısı ad dökmek yerine sayı söyler', () {
      final plan = kur(
        hayvanlar: [for (var i = 0; i < 50; i++) hayvan('$i')],
        asilar: [for (var i = 0; i < 50; i++) asi('$i', sonraki: gun)],
      );
      expect(plan, hasLength(3));
      expect(plan.last.metin, '50 hayvan — Şap');
    });

    test('çok satır kırpılır ve kaç tane kaldığı yazılır', () {
      final plan = kur(
        hayvanlar: [hayvan('1')],
        asilar: [
          for (var i = 0; i < 9; i++) asi('1', ad: 'Aşı $i', sonraki: gun),
        ],
      );
      final satirlar = plan.last.metin.split('\n');
      expect(plan.last.baslik, '9 hatırlatmanız var');
      expect(satirlar, hasLength(7));
      expect(satirlar.last, 've 3 hatırlatma daha');
    });
  });

  // iOS en yakin 64 bildirimi tutuyor, kalanini sessizce atiyor. Hangisinin
  // atilacagini biz secmeliyiz: en uzaktakiler.
  test('en fazla 60 bildirim kurar, en yakın olanları tutar', () {
    final plan = kur(
      hayvanlar: [hayvan('1')],
      asilar: [
        for (var i = 0; i < 100; i++)
          asi('1', ad: 'Aşı $i', sonraki: DateTime(2027, 1, 20 + i * 10)),
      ],
    );
    expect(plan, hasLength(60));
    expect(plan.first.zaman, DateTime(2027, 1, 13, 8));
    final sirali = [...zamanlar(plan)]..sort();
    expect(zamanlar(plan), sirali);
  });

  test('her günün kimliği ayrı ve sabit', () {
    List<int> kimlikler(DateTime an) => [
      for (final b in kur(
        an: an,
        hayvanlar: [hayvan('1')],
        asilar: [asi('1', sonraki: DateTime(2027, 1, 20))],
      ))
        b.kimlik,
    ];
    final ilk = kimlikler(simdi);
    expect(ilk, [20270113, 20270119, 20270120]);
    // Ertesi gun yeniden planlaninca ayni gunler ayni kimligi almali;
    // yoksa eskisinin uzerine yazilmaz, ikisi birden calar.
    expect(kimlikler(simdi.add(const Duration(days: 1))), ilk);
  });
}
