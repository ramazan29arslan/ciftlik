import 'package:flutter/material.dart';
import 'package:geolocator/geolocator.dart';
import '../../../core/models/harita_alani.dart';
import '../../../core/services/konum_paylasimi.dart';
import '../../../core/theme/app_colors.dart';
import '../app_button.dart';
import 'harita_gorunumu.dart';

/// Haritada köşelere dokunarak alan, tek dokunuşla konum seçtirir.
///
/// Kaydedilirse seçilen [HaritaAlani], vazgeçilirse null döner.
class HaritaAlanSeciciPage extends StatefulWidget {
  /// Düzenlenen mevcut işaret.
  final HaritaAlani? baslangic;

  /// Henüz işaret yokken haritanın açılacağı yer (çiftliğin başka bir
  /// kaydı); yoksa Türkiye'nin tamamı görünür.
  final HaritaNoktasi? yakinNokta;

  const HaritaAlanSeciciPage({super.key, this.baslangic, this.yakinNokta});

  static Future<HaritaAlani?> ac(
    BuildContext context, {
    HaritaAlani? baslangic,
    HaritaNoktasi? yakinNokta,
  }) => Navigator.of(context, rootNavigator: true).push<HaritaAlani>(
    MaterialPageRoute(
      // iPhone'da kenardan kaydırıp geri dönmeyi kapatıyor: haritayı
      // kaydırırken sayfa kapanıp işaretler kaybolmasın.
      fullscreenDialog: true,
      builder: (_) =>
          HaritaAlanSeciciPage(baslangic: baslangic, yakinNokta: yakinNokta),
    ),
  );

  @override
  State<HaritaAlanSeciciPage> createState() => _HaritaAlanSeciciPageState();
}

class _HaritaAlanSeciciPageState extends State<HaritaAlanSeciciPage> {
  static const _turkiye = HaritaNoktasi(39.0, 35.2);

  /// Köşe dairesinin ve bir köşeye dokunmuş sayılmanın ekrandaki yarıçapı.
  static const _koseBoyu = 8.0;
  static const _dokunmaPayi = 20.0;

  /// Bundan uzakta tek bir piksel onlarca metre: köşe işaretlenemez.
  static const _enUzakIsaretleme = 13;

  late List<HaritaNoktasi> _koseler = [...?widget.baslangic?.noktalar];
  final _gecmis = <List<HaritaNoktasi>>[];
  int? _secili;

  /// Mevcut bir işaret ekrana sığdırılacaksa ekran boyu belli olana dek null.
  late double? _yakinlik = widget.baslangic != null
      ? null
      : (widget.yakinNokta != null ? 16 : 5);
  bool _uydu = true;
  bool _izinVar = false;
  bool _konumAraniyor = false;
  HaritayiGotur? _gotur;

  HaritaAlani? get _alan => _koseler.isEmpty ? null : HaritaAlani(_koseler);

  bool get _yerAraniyor => _koseler.isEmpty && _yakinlik! < _enUzakIsaretleme;

  double _metre(double piksel, double enlem) =>
      piksel * pikselBasinaMetre(enlem, _yakinlik!);

  // ── Köşeler ─────────────────────────────────────────────
  void _degistir(List<HaritaNoktasi> yeni) => setState(() {
    _gecmis.add(_koseler);
    _koseler = yeni;
    _secili = null;
  });

  void _dokunuldu(HaritaNoktasi nokta) {
    if (_yerAraniyor) {
      _gotur?.call(nokta, _yakinlik! + 4);
      return;
    }
    final secili = _secili;
    if (secili != null) {
      _degistir([..._koseler]..[secili] = nokta);
      return;
    }
    final yakin = _enYakinKose(nokta);
    if (yakin != null) {
      setState(() => _secili = yakin);
    } else {
      _degistir([..._koseler, nokta]);
    }
  }

  int? _enYakinKose(HaritaNoktasi nokta) {
    int? kose;
    var enAz = _metre(_dokunmaPayi, nokta.enlem);
    for (final (i, k) in _koseler.indexed) {
      final m = nokta.uzaklik(k);
      if (m <= enAz) {
        enAz = m;
        kose = i;
      }
    }
    return kose;
  }

  void _geriAl() => setState(() {
    _koseler = _gecmis.removeLast();
    _secili = null;
  });

  // ── Telefonun konumu ────────────────────────────────────
  void _haritaHazir(HaritayiGotur gotur) {
    _gotur = gotur;
    _izniVarsaKullan();
  }

  /// Açılışta izin İSTENMİYOR, yalnızca daha önce verilmişse kullanılıyor.
  Future<void> _izniVarsaKullan() async {
    try {
      final izin = await Geolocator.checkPermission();
      if (!mounted || !_verildi(izin)) return;
      setState(() => _izinVar = true);
      if (widget.baslangic == null && widget.yakinNokta == null) {
        final p = await Geolocator.getLastKnownPosition();
        // Bu arada işaretlemeye başladıysa haritayı altından çekme.
        if (p != null && mounted && _koseler.isEmpty) {
          await _gotur?.call(HaritaNoktasi(p.latitude, p.longitude), 16);
        }
      }
    } catch (_) {
      // Yardımcı bir kolaylık; olmazsa harita olduğu yerde açılır.
    }
  }

  bool _verildi(LocationPermission izin) =>
      izin == LocationPermission.always ||
      izin == LocationPermission.whileInUse;

  Future<void> _yerimeGit() async {
    setState(() => _konumAraniyor = true);
    try {
      if (!await Geolocator.isLocationServiceEnabled()) {
        _uyar('Telefonun konum servisi kapalı. Açıp tekrar deneyin.');
        return;
      }
      var izin = await Geolocator.checkPermission();
      if (izin == LocationPermission.denied) {
        izin = await Geolocator.requestPermission();
      }
      if (!_verildi(izin)) {
        _uyar(
          'Konum izni verilmedi.',
          ayarlar: izin == LocationPermission.deniedForever,
        );
        return;
      }
      if (mounted) setState(() => _izinVar = true);
      final p = await Geolocator.getCurrentPosition(
        locationSettings: const LocationSettings(
          accuracy: LocationAccuracy.high,
          timeLimit: Duration(seconds: 15),
        ),
      );
      await _gotur?.call(HaritaNoktasi(p.latitude, p.longitude), 17);
    } catch (_) {
      _uyar('Konumunuz alınamadı. Açık alanda tekrar deneyin.');
    } finally {
      if (mounted) setState(() => _konumAraniyor = false);
    }
  }

  void _uyar(String mesaj, {bool ayarlar = false}) {
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(mesaj),
        backgroundColor: AppColors.error,
        action: ayarlar
            ? SnackBarAction(
                label: 'Ayarlar',
                textColor: AppColors.white,
                onPressed: Geolocator.openAppSettings,
              )
            : null,
      ),
    );
  }

  // ── Görünüm ─────────────────────────────────────────────
  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Haritadan Seç'),
        actions: [
          IconButton(
            tooltip: 'Geri al',
            icon: const Icon(Icons.undo_rounded),
            onPressed: _gecmis.isEmpty ? null : _geriAl,
          ),
          IconButton(
            tooltip: 'Hepsini sil',
            icon: const Icon(Icons.delete_outline_rounded),
            onPressed: _koseler.isEmpty ? null : () => _degistir([]),
          ),
        ],
      ),
      body: Column(
        children: [
          Expanded(
            child: LayoutBuilder(
              builder: (context, sinir) => _harita(sinir.biggest),
            ),
          ),
          _panel(),
        ],
      ),
    );
  }

  Widget _harita(Size boyut) {
    final baslangic = widget.baslangic;
    final merkez = baslangic?.merkez ?? widget.yakinNokta ?? _turkiye;
    final yakinlik = _yakinlik ??= sigdiranYakinlik(
      baslangic!,
      genislik: boyut.width,
      yukseklik: boyut.height,
    );

    return Stack(
      children: [
        Positioned.fill(
          child: HaritaGorunumu(
            merkez: merkez,
            yakinlik: yakinlik,
            koseler: _koseler,
            seciliKose: _secili,
            koseYaricapi: _metre(
              _koseBoyu,
              _koseler.isEmpty ? merkez.enlem : _koseler.first.enlem,
            ),
            uydu: _uydu,
            yerimiGoster: _izinVar,
            onDokun: _dokunuldu,
            onYakinlik: (y) => setState(() => _yakinlik = y),
            onHazir: _haritaHazir,
          ),
        ),
        Positioned(
          right: 12,
          bottom: 28,
          child: Column(
            children: [
              _HaritaDugmesi(
                ipucu: _uydu ? 'Yol haritası' : 'Uydu görüntüsü',
                onPressed: () => setState(() => _uydu = !_uydu),
                child: Icon(
                  _uydu ? Icons.map_rounded : Icons.satellite_alt_rounded,
                ),
              ),
              const SizedBox(height: 10),
              _HaritaDugmesi(
                ipucu: 'Bulunduğum yere git',
                onPressed: _konumAraniyor ? null : _yerimeGit,
                child: _konumAraniyor
                    ? const SizedBox(
                        width: 20,
                        height: 20,
                        child: CircularProgressIndicator(strokeWidth: 2),
                      )
                    : const Icon(Icons.my_location_rounded),
              ),
            ],
          ),
        ),
      ],
    );
  }

  Widget _panel() {
    final alan = _alan;
    final m2 = alan?.metrekare;
    final kesisiyor = alan?.kenarlarKesisiyor ?? false;

    final (baslik, aciklama) = switch (_koseler.length) {
      _ when _secili != null => (
        'Köşe seçildi',
        'Taşımak için yeni yerine dokunun.',
      ),
      0 when _yerAraniyor => (
        'Önce yerinizi bulun',
        'Yaklaşmak için haritaya dokunun ya da konum düğmesini kullanın.',
      ),
      0 => (
        'Köşelere sırayla dokunun',
        'Yalnızca konum kaydetmek için tek dokunuş yeterli.',
      ),
      1 => (
        'Konum işaretlendi',
        'Alanı da çizmek için diğer köşelere dokunun.',
      ),
      2 => ('Bir köşe daha gerekli', 'Alan en az üç köşeyle oluşur.'),
      _ when kesisiyor => (
        'Kenarlar birbirini kesiyor',
        'Köşeler sırayla gitmeli. Yanlış köşeye dokunup taşıyın ya da silin.',
      ),
      final n => (
        KonumPaylasimi.alanMetni(m2!),
        '$n köşe. Düzeltmek için bir köşeye dokunun.',
      ),
    };

    return Material(
      color: AppColors.white,
      elevation: 8,
      child: SafeArea(
        top: false,
        child: Padding(
          padding: const EdgeInsets.fromLTRB(16, 14, 16, 14),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // Başlık hep bir, açıklama hep iki satır: panel boyu değişirse
              // harita yeniden boyutlanıyor ve iPhone'da seçilen görünüm
              // (uydu/yol) başa dönüyor.
              Text(
                baslik,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(
                  fontSize: 18,
                  fontWeight: FontWeight.w700,
                  color: kesisiyor && _secili == null
                      ? AppColors.error
                      : AppColors.textPrimary,
                ),
              ),
              const SizedBox(height: 2),
              Text(
                '$aciklama\n',
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(
                  fontSize: 13,
                  color: AppColors.textSecondary,
                ),
              ),
              const SizedBox(height: 12),
              if (_secili case final secili?)
                Row(
                  children: [
                    Expanded(
                      child: AppButton.outlined(
                        label: 'Köşeyi sil',
                        color: AppColors.error,
                        onPressed: () =>
                            _degistir([..._koseler]..removeAt(secili)),
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: AppButton.outlined(
                        label: 'Vazgeç',
                        onPressed: () => setState(() => _secili = null),
                      ),
                    ),
                  ],
                )
              else
                AppButton(
                  label: 'Kaydet',
                  icon: Icons.check_rounded,
                  onPressed: alan == null || _koseler.length == 2 || kesisiyor
                      ? null
                      : () => Navigator.of(context).pop(alan),
                ),
            ],
          ),
        ),
      ),
    );
  }
}

class _HaritaDugmesi extends StatelessWidget {
  final String ipucu;
  final VoidCallback? onPressed;
  final Widget child;
  const _HaritaDugmesi({
    required this.ipucu,
    required this.onPressed,
    required this.child,
  });

  @override
  Widget build(BuildContext context) => Material(
    color: AppColors.white,
    elevation: 3,
    shape: const CircleBorder(),
    child: IconButton(
      tooltip: ipucu,
      onPressed: onPressed,
      color: AppColors.primary,
      icon: child,
    ),
  );
}
