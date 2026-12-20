import 'package:flutter/material.dart';

import '../../features/animals/domain/entities/animal.dart';

/// Uygulamadaki gercek ikon gorselleri.
///
/// Dosyalar `assets/icons/<slug>.webp`, her biri 320x320 saydam WebP.
/// Bir deger icin gorsel yoksa [path] null doner; cagiran taraf o zaman
/// eski Material ikonuna duser, boylece katalogda yeni bir deger
/// acildiginda ekran bozulmaz.
class FarmIcons {
  const FarmIcons._();

  static const _dizin = 'assets/icons/';

  /// Elde gorseli olan butun slug'lar. Yeni ikon eklenince buraya da eklenir.
  static const Set<String> _mevcut = {
    'inek',
    'boga',
    'buzagi',
    'koyun',
    'koc',
    'kuzu',
    'keci',
    'teke',
    'oglak',
    'manda',
    'manda_erkek',
    'malak',
    'at',
    'tay',
    'horoz',
    'tavuk',
    'civciv',
    'hindi',
    'ordek',
    'kaz',
    'kedi',
    'kopek',
    'domuz',
    'deve',
    'traktor',
    'bicerdover',
    'kamyon',
    'otomobil',
    'pikap',
    'suv',
    'minivan',
    'motosiklet',
    'jenerator',
    'sulama_pompasi',
    'kepce',
    'romork',
    'damperli_romork',
    'su_tankeri',
    'yem_karma_romorku',
    'pulluk',
    'dipkazan',
    'kultivator',
    'diskaro',
    'tirmik',
    'merdane',
    'toprak_frezesi',
    'mibzer',
    'gubre_dagitma_makinesi',
    'ilaclama_makinesi',
    'cayir_bicme_makinesi',
    'balya_makinesi',
    'silaj_makinesi',
    'sap_parcalama_makinesi',
    'capa_makinesi',
    'patates_sokme_makinesi',
    'pancar_sokme_makinesi',
    'tas_toplama_makinesi',
    'ahir',
    'ev',
    'samanlik',
    'depo',
    'sagimhane',
    'atolye',
    'kumes',
    'sera',
    'yem',
    'saman',
    'ilac',
    'yakit',
    'gubre',
    'tohum',
    'yedek_parca',
    'ekipman',
    'balya',
    'tarla',
    'tahil',
    'baklagil',
    'endustri_bitkisi',
    'sebze',
    'meyve',
    'bugday',
    'arpa',
    'misir',
    'cavdar',
    'yulaf',
    'tritikale',
    'pirinc',
    'dari',
    'nohut',
    'mercimek',
    'fasulye',
    'bakla',
    'bezelye',
    'soya',
    'yonca',
    'korunga',
    'fig_bitkisi',
    'silajlik_misir',
    'sorgum',
    'aycicegi',
    'pamuk',
    'seker_pancari',
    'kanola',
    'tutun',
    'susam',
    'domates',
    'biber',
    'patlican',
    'salatalik',
    'kabak',
    'sogan',
    'sarimsak',
    'patates',
    'havuc',
    'lahana',
    'marul',
    'ispanak',
    'karpuz',
    'kavun',
    'elma',
    'armut',
    'kiraz',
    'visne',
    'seftali',
    'kayisi',
    'erik',
    'uzum',
    'incir',
    'ceviz',
    'badem',
    'findik',
    'zeytin',
    'nar',
    'adet',
    'kg',
    'ton',
    'cuval',
    'teneke',
    'litre',
    'donum',
    'diger_hayvan',
    'diger_arac',
    'diger_stok',
    'diger_urun',
  };

  /// Slug'dan varlik yolu. Gorsel yoksa null.
  static String? path(String? slug) =>
      (slug != null && _mevcut.contains(slug)) ? '$_dizin$slug.webp' : null;

  // ── Yas esikleri (ay) ────────────────────────────────────
  // Yavru sayilma siniri. Cesitlilik icin tur bazinda ayri tutuldu.
  static const int yavruSigir = 12; // buzagi
  static const int yavruManda = 12; // malak
  static const int yavruKoyun = 6; // kuzu
  static const int yavruKeci = 6; // oglak
  static const int yavruAt = 36; // tay
  static const int yavruTavuk = 2; // civciv

  static int? _ayFarki(DateTime? dogum) {
    if (dogum == null) return null;
    final now = DateTime.now();
    return (now.year - dogum.year) * 12 + now.month - dogum.month;
  }

  /// Hayvan ikonu, ham degerlerle: tur + erkek mi + ay cinsinden yas.
  ///
  /// Pazar ilanlari Animal varligini kullanmadigi icin cekirdek mantik
  /// burada duruyor; [animal] bunun Animal icin ince sarmalayicisi.
  /// Yas bilinmiyorsa yetiskin kabul edilir — envanterdeki hayvanlarin
  /// cogu yetiskin, ve yavru ikonu yanlis gostermek daha kotu olur.
  static String? animalBy(String tur, {bool? erkek, int? ayYas}) {
    final e = erkek == true;
    bool yavru(int esik) => ayYas != null && ayYas < esik;

    switch (tur) {
      case 'Sığır':
        return path(yavru(yavruSigir) ? 'buzagi' : (e ? 'boga' : 'inek'));
      case 'Manda':
        return path(
          yavru(yavruManda) ? 'malak' : (e ? 'manda_erkek' : 'manda'),
        );
      case 'Koyun':
        return path(yavru(yavruKoyun) ? 'kuzu' : (e ? 'koc' : 'koyun'));
      case 'Keçi':
        return path(yavru(yavruKeci) ? 'oglak' : (e ? 'teke' : 'keci'));
      case 'At':
        return path(yavru(yavruAt) ? 'tay' : 'at');
      case 'Tavuk':
        return path(yavru(yavruTavuk) ? 'civciv' : (e ? 'horoz' : 'tavuk'));
      case 'Hindi':
        return path('hindi');
      case 'Ördek':
        return path('ordek');
      case 'Kaz':
        return path('kaz');
      case 'Kedi':
        return path('kedi');
      case 'Köpek':
        return path('kopek');
      case 'Domuz':
        return path('domuz');
      case 'Deve':
        return path('deve');
      default:
        return path('diger_hayvan');
    }
  }

  /// Hayvan ikonu: envanterdeki Animal kaydindan.
  static String? animal(
    String tur, {
    AnimalGender? cinsiyet,
    DateTime? dogum,
  }) => animalBy(
    tur,
    erkek: cinsiyet == null ? null : cinsiyet == AnimalGender.male,
    ayYas: _ayFarki(dogum),
  );

  /// Arac ikonu. Binek araclarda ve traktor ekipmanlarinda cins/model
  /// adindan anahtar kelimeyle secilir.
  static String? vehicle(String tip, {String? model}) {
    switch (tip) {
      case 'Traktör':
        return path('traktor');
      case 'Biçerdöver':
        return path('bicerdover');
      case 'Kamyon':
        return path('kamyon');
      case 'Jeneratör':
        return path('jenerator');
      case 'Sulama Pompası':
        return path('sulama_pompasi');
      case 'İş Makinesi':
      case 'İş Makinası':
        return path('kepce');
      case 'Araç':
        return path(_binekSlug(model));
      case 'Traktör Ekipmanı':
        return path(_ekipmanSlug(model));
      default:
        return path('diger_arac');
    }
  }

  static String _binekSlug(String? model) {
    final m = (model ?? '').toLowerCase();
    if (_iceriyor(m, [
      'navara',
      'ranger',
      'hilux',
      'l200',
      'amarok',
      'd-max',
      'triton',
      'frontier',
      'tacoma',
      'tundra',
      'colorado',
      'maverick',
      'pikap',
      'pick-up',
    ]))
      return 'pikap';
    if (_iceriyor(m, [
      'vito',
      'transit',
      'sprinter',
      'connect',
      'berlingo',
      'partner',
      'trafic',
      'vivaro',
      'transporter',
      'caddy',
      'doblo',
      'kangoo',
      'combo',
      'minivan',
      'panelvan',
      'van',
    ]))
      return 'minivan';
    if (_iceriyor(m, [
      'tucson',
      'santa fe',
      'kona',
      'creta',
      'sportage',
      'duster',
      'qashqai',
      'juke',
      'x-trail',
      'rav4',
      'cr-v',
      'tiguan',
      'touareg',
      't-roc',
      'captur',
      'kadjar',
      'koleos',
      'outlander',
      'asx',
      'cx-5',
      'cx-3',
      'land cruiser',
      'wrangler',
      'cherokee',
      'compass',
      'renegade',
      'defender',
      'discovery',
      'evoque',
      'suv',
      'arazi',
      'jeep',
    ]))
      return 'suv';
    if (_iceriyor(m, ['motosiklet', 'motor', 'atv'])) return 'motosiklet';
    return 'otomobil';
  }

  static String _ekipmanSlug(String? cins) {
    final k = (cins ?? '').toLowerCase();
    if (_iceriyor(k, ['damperli'])) return 'damperli_romork';
    if (_iceriyor(k, ['su tankeri', 'tanker'])) return 'su_tankeri';
    if (_iceriyor(k, ['yem karma'])) return 'yem_karma_romorku';
    if (_iceriyor(k, ['römork', 'romork'])) return 'romork';
    if (_iceriyor(k, ['pulluk'])) return 'pulluk';
    if (_iceriyor(k, ['dipkazan'])) return 'dipkazan';
    if (_iceriyor(k, ['kültivatör', 'kultivator'])) return 'kultivator';
    if (_iceriyor(k, ['diskaro', 'goble'])) return 'diskaro';
    if (_iceriyor(k, ['tırmık', 'tirmik'])) return 'tirmik';
    if (_iceriyor(k, ['merdane'])) return 'merdane';
    if (_iceriyor(k, ['freze'])) return 'toprak_frezesi';
    if (_iceriyor(k, ['mibzer', 'ekim'])) return 'mibzer';
    if (_iceriyor(k, ['gübre', 'gubre'])) return 'gubre_dagitma_makinesi';
    if (_iceriyor(k, ['ilaçlama', 'ilaclama', 'pülverizatör', 'pulverizator']))
      return 'ilaclama_makinesi';
    if (_iceriyor(k, ['çayır', 'cayir', 'biçme', 'bicme']))
      return 'cayir_bicme_makinesi';
    if (_iceriyor(k, ['balya'])) return 'balya_makinesi';
    if (_iceriyor(k, ['silaj'])) return 'silaj_makinesi';
    if (_iceriyor(k, ['sap parçalama', 'sap parcalama']))
      return 'sap_parcalama_makinesi';
    if (_iceriyor(k, ['çapa', 'capa'])) return 'capa_makinesi';
    if (_iceriyor(k, ['patates sökme', 'patates sokme']))
      return 'patates_sokme_makinesi';
    if (_iceriyor(k, ['pancar sökme', 'pancar sokme']))
      return 'pancar_sokme_makinesi';
    if (_iceriyor(k, ['taş toplama', 'tas toplama']))
      return 'tas_toplama_makinesi';
    if (_iceriyor(k, ['yükleyici', 'yukleyici', 'kepçe', 'kepce']))
      return 'kepce';
    return 'ekipman';
  }

  /// Yapi ikonu.
  static String? building(String tip) => path(
    const {
          'Ahır': 'ahir',
          'Ev': 'ev',
          'Samanlık': 'samanlik',
          'Depo': 'depo',
          'Sağımhane': 'sagimhane',
          'Atölye': 'atolye',
          'Kümes': 'kumes',
          'Sera': 'sera',
        }[tip] ??
        'depo',
  );

  /// Stok kategorisi ikonu.
  static String? stock(String kategori) => path(
    const {
          'Yem': 'yem',
          'Saman': 'saman',
          'İlaç': 'ilac',
          'Yakıt': 'yakit',
          'Gübre': 'gubre',
          'Tohum': 'tohum',
          'Yedek Parça': 'yedek_parca',
          'Ekipman': 'ekipman',
        }[kategori] ??
        'diger_stok',
  );

  /// Urun ikonu. Urun adi katalogda yoksa kategorisine duser.
  static String? crop(String? urun, {String? kategori}) {
    final s = _urunSlug[urun];
    if (s != null) return path(s);
    return path(
      const {
            'Tahıl': 'tahil',
            'Baklagil': 'baklagil',
            'Yem Bitkisi': 'yonca',
            'Endüstri Bitkisi': 'endustri_bitkisi',
            'Sebze': 'sebze',
            'Meyve': 'meyve',
          }[kategori] ??
          'diger_urun',
    );
  }

  /// Urun adi tam olarak katalogda varsa onun ikonu, yoksa null.
  /// [stockItem] ve serbest metin alanlari icin.
  static String? cropExact(String? urun) => path(_urunSlug[urun]);

  /// Stok kalemi: once urun adina bakar (Bugday stogu bugday ikonu alsin),
  /// bulamazsa kategorisine duser.
  static String? stockItem(String? ad, String? kategori) =>
      cropExact(ad) ?? (kategori == null ? null : stock(kategori));

  /// Birim ikonu (pazar ilanlarinda miktar birimi).
  static String? unit(String? birim) => path(
    const {
      'adet': 'adet',
      'kg': 'kg',
      'ton': 'ton',
      'çuval': 'cuval',
      'teneke': 'teneke',
      'litre': 'litre',
      'dönüm': 'donum',
      'balya': 'balya',
      'römork': 'romork',
    }[birim?.toLowerCase()],
  );

  static const Map<String, String> _urunSlug = {
    'Buğday': 'bugday',
    'Arpa': 'arpa',
    'Mısır': 'misir',
    'Çavdar': 'cavdar',
    'Yulaf': 'yulaf',
    'Tritikale': 'tritikale',
    'Pirinç': 'pirinc',
    'Darı': 'dari',
    'Nohut': 'nohut',
    'Mercimek': 'mercimek',
    'Fasulye': 'fasulye',
    'Bakla': 'bakla',
    'Bezelye': 'bezelye',
    'Soya': 'soya',
    'Yonca': 'yonca',
    'Korunga': 'korunga',
    'Fiğ': 'fig_bitkisi',
    'Silajlık Mısır': 'silajlik_misir',
    'Sorgum': 'sorgum',
    'Ayçiçeği': 'aycicegi',
    'Pamuk': 'pamuk',
    'Şeker Pancarı': 'seker_pancari',
    'Kanola': 'kanola',
    'Tütün': 'tutun',
    'Susam': 'susam',
    'Domates': 'domates',
    'Biber': 'biber',
    'Patlıcan': 'patlican',
    'Salatalık': 'salatalik',
    'Kabak': 'kabak',
    'Soğan': 'sogan',
    'Sarımsak': 'sarimsak',
    'Patates': 'patates',
    'Havuç': 'havuc',
    'Lahana': 'lahana',
    'Marul': 'marul',
    'Ispanak': 'ispanak',
    'Karpuz': 'karpuz',
    'Kavun': 'kavun',
    'Elma': 'elma',
    'Armut': 'armut',
    'Kiraz': 'kiraz',
    'Vişne': 'visne',
    'Şeftali': 'seftali',
    'Kayısı': 'kayisi',
    'Erik': 'erik',
    'Üzüm': 'uzum',
    'İncir': 'incir',
    'Ceviz': 'ceviz',
    'Badem': 'badem',
    'Fındık': 'findik',
    'Zeytin': 'zeytin',
    'Nar': 'nar',
  };

  static bool _iceriyor(String metin, List<String> anahtarlar) {
    for (final a in anahtarlar) {
      if (metin.contains(a)) return true;
    }
    return false;
  }
}

/// Ikon gorselini gosterir; gorsel yoksa [yedek] ikonunu cizer.
///
/// `cacheWidth` veriliyor: 320'lik gorsel listede 52 punto gosterilirken
/// tam boyutta cozulup bellegi doldurmasin.
class FarmIconImage extends StatelessWidget {
  final String? asset;
  final IconData yedek;
  final double size;
  final Color? yedekRenk;

  const FarmIconImage({
    super.key,
    required this.asset,
    required this.yedek,
    this.size = 40,
    this.yedekRenk,
  });

  @override
  Widget build(BuildContext context) {
    if (asset == null) {
      return Icon(yedek, size: size, color: yedekRenk);
    }
    final px = (size * MediaQuery.of(context).devicePixelRatio).round();
    return Image.asset(
      asset!,
      width: size,
      height: size,
      cacheWidth: px,
      filterQuality: FilterQuality.medium,
      errorBuilder: (_, __, ___) => Icon(yedek, size: size, color: yedekRenk),
    );
  }
}
