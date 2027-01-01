import 'dart:async';
import 'package:apple_maps_flutter/apple_maps_flutter.dart' as apple;
import 'package:flutter/foundation.dart';
import 'package:flutter/gestures.dart';
import 'package:flutter/material.dart';
import 'package:google_maps_flutter_platform_interface/google_maps_flutter_platform_interface.dart'
    as google;
import '../../../core/models/harita_alani.dart';
import '../../../core/theme/app_colors.dart';

/// Android'deki Google Haritalar anahtarı; `env.json` içinden geliyor.
/// Aynı değeri `android/app/build.gradle.kts` manifest'e yazıyor.
const _googleAnahtari = String.fromEnvironment('GOOGLE_MAPS_ANDROID_KEY');

/// Uygulama içi harita bu telefonda açılabiliyor mu?
///
/// Apple Haritalar anahtar istemiyor. Google Haritalar anahtarsız derlemede
/// boş gri bir ekran gösterdiği için o durumda harita hiç sunulmuyor.
bool get haritaKullanilabilir => switch (defaultTargetPlatform) {
  TargetPlatform.iOS => true,
  TargetPlatform.android => _googleAnahtari.isNotEmpty,
  _ => false,
};

/// Hazır olan haritayı başka bir yere götürür.
typedef HaritayiGotur =
    Future<void> Function(HaritaNoktasi nokta, double yakinlik);

/// Köşeleri ve alanı gösteren harita: iPhone'da Apple, Android'de Google.
///
/// Köşeler bilerek işaretçi (marker/annotation) değil daire olarak
/// çiziliyor: `apple_maps_flutter` işaretçi sürüklemeyi Dart'a hiç
/// bildirmiyor. Daireler dokunmayı yutmadığı için bütün dokunuşlar
/// [onDokun]'a geliyor ve hangi köşeye denk geldiğine iki platformda da
/// aynı kod karar veriyor.
class HaritaGorunumu extends StatelessWidget {
  final HaritaNoktasi merkez;
  final double yakinlik;
  final List<HaritaNoktasi> koseler;
  final int? seciliKose;

  /// Dairelerin yarıçapı metre cinsinden; ekranda sabit boyda görünmeleri
  /// için yakınlığa göre çağıran taraf hesaplıyor.
  final double koseYaricapi;
  final bool uydu;

  /// Telefonun yerini mavi noktayla gösterir; izin alınmış olmalı.
  final bool yerimiGoster;
  final ValueChanged<HaritaNoktasi> onDokun;
  final ValueChanged<double> onYakinlik;
  final ValueChanged<HaritayiGotur> onHazir;

  const HaritaGorunumu({
    super.key,
    required this.merkez,
    required this.yakinlik,
    required this.koseler,
    required this.koseYaricapi,
    required this.onDokun,
    required this.onYakinlik,
    required this.onHazir,
    this.seciliKose,
    this.uydu = true,
    this.yerimiGoster = false,
  });

  static const _cizgi = AppColors.white;
  static final _dolgu = AppColors.primaryAccent.withValues(alpha: 0.35);

  Color _koseRengi(int i) =>
      i == seciliKose ? AppColors.accentLight : AppColors.primary;

  double _yaricap(int i) => i == seciliKose ? koseYaricapi * 1.5 : koseYaricapi;

  @override
  Widget build(BuildContext context) =>
      defaultTargetPlatform == TargetPlatform.iOS
      ? _AppleHarita(this)
      : _GoogleHarita(this);
}

/// Harita bütün parmak hareketlerini kendi alsın.
final _hareketler = {
  Factory<OneSequenceGestureRecognizer>(() => EagerGestureRecognizer()),
};

// ── Apple ─────────────────────────────────────────────────
class _AppleHarita extends StatefulWidget {
  final HaritaGorunumu g;
  const _AppleHarita(this.g);

  @override
  State<_AppleHarita> createState() => _AppleHaritaState();
}

class _AppleHaritaState extends State<_AppleHarita> {
  late double _yakinlik = widget.g.yakinlik;

  apple.LatLng _ll(HaritaNoktasi n) => apple.LatLng(n.enlem, n.boylam);

  @override
  Widget build(BuildContext context) {
    final g = widget.g;
    return apple.AppleMap(
      initialCameraPosition: apple.CameraPosition(
        target: _ll(g.merkez),
        zoom: g.yakinlik,
      ),
      mapType: g.uydu ? apple.MapType.hybrid : apple.MapType.standard,
      myLocationEnabled: g.yerimiGoster,
      pitchGesturesEnabled: false,
      gestureRecognizers: _hareketler,
      onMapCreated: (c) => g.onHazir(
        (n, y) => c.animateCamera(apple.CameraUpdate.newLatLngZoom(_ll(n), y)),
      ),
      onTap: (p) => g.onDokun(HaritaNoktasi(p.latitude, p.longitude)),
      onCameraMove: (k) => _yakinlik = k.zoom,
      onCameraIdle: () => g.onYakinlik(_yakinlik),
      polygons: {
        if (g.koseler.length >= 3)
          apple.Polygon(
            // Köşeler kimliğin parçası: eklentinin iOS tarafı iki alanı
            // yalnızca orta noktasından karşılaştırıyor, ortası aynı kalan
            // bir değişikliği ekrana yansıtmıyor.
            polygonId: apple.PolygonId('${Object.hashAll(g.koseler)}'),
            points: g.koseler.map(_ll).toList(),
            strokeColor: HaritaGorunumu._cizgi,
            strokeWidth: 3,
            fillColor: HaritaGorunumu._dolgu,
            // Dairelerin altında kalsın.
            zIndex: 0,
          ),
      },
      circles: {
        for (final (i, n) in g.koseler.indexed)
          apple.Circle(
            // Yarıçap da aynı nedenle kimlikte: yalnız yarıçapı değişen
            // daire güncellenmiyor.
            circleId: apple.CircleId(
              '$i/${g._yaricap(i).toStringAsPrecision(4)}',
            ),
            center: _ll(n),
            radius: g._yaricap(i),
            strokeColor: HaritaGorunumu._cizgi,
            strokeWidth: 2,
            fillColor: g._koseRengi(i),
          ),
      },
    );
  }
}

// ── Google ────────────────────────────────────────────────
/// `google_maps_flutter` yerine yalnız Android eklentisi kullanılıyor:
/// üst paket, iPhone'da hiç kullanılmayacak Google Haritalar SDK'sını da
/// iOS uygulamasına gömüyor. Onun yaptığı işin bize gereken kısmı burada.
class _GoogleHarita extends StatefulWidget {
  final HaritaGorunumu g;
  const _GoogleHarita(this.g);

  @override
  State<_GoogleHarita> createState() => _GoogleHaritaState();
}

class _GoogleHaritaState extends State<_GoogleHarita> {
  static int _sonrakiNo = 0;
  final int _no = _sonrakiNo++;

  final _harita = google.GoogleMapsFlutterPlatform.instance;
  final _abonelikler = <StreamSubscription<void>>[];
  int? _id;
  late double _yakinlik = widget.g.yakinlik;

  // Haritanın şu an gösterdiği hâl. Harita ilk hâliyle açılıyor, sonraki
  // değişiklikler buna göre fark olarak gönderiliyor.
  late final _ilkAyar = _ayar();
  late final _ilkNesneler = google.MapObjects(
    polygons: _alanlar(),
    circles: _daireler(),
  );
  late google.MapConfiguration _sonAyar = _ilkAyar;
  late Set<google.Polygon> _sonAlanlar = _ilkNesneler.polygons;
  late Set<google.Circle> _sonDaireler = _ilkNesneler.circles;

  google.LatLng _ll(HaritaNoktasi n) => google.LatLng(n.enlem, n.boylam);

  google.MapConfiguration _ayar() => google.MapConfiguration(
    mapType: widget.g.uydu ? google.MapType.hybrid : google.MapType.normal,
    myLocationEnabled: widget.g.yerimiGoster,
    myLocationButtonEnabled: false,
    zoomControlsEnabled: false,
    mapToolbarEnabled: false,
    compassEnabled: true,
    tiltGesturesEnabled: false,
    rotateGesturesEnabled: true,
    scrollGesturesEnabled: true,
    zoomGesturesEnabled: true,
    trackCameraPosition: true,
  );

  Set<google.Polygon> _alanlar() => {
    if (widget.g.koseler.length >= 3)
      google.Polygon(
        polygonId: const google.PolygonId('alan'),
        points: widget.g.koseler.map(_ll).toList(),
        strokeColor: HaritaGorunumu._cizgi,
        strokeWidth: 3,
        fillColor: HaritaGorunumu._dolgu,
      ),
  };

  Set<google.Circle> _daireler() => {
    for (final (i, n) in widget.g.koseler.indexed)
      google.Circle(
        circleId: google.CircleId('$i'),
        center: _ll(n),
        radius: widget.g._yaricap(i),
        strokeColor: HaritaGorunumu._cizgi,
        strokeWidth: 2,
        fillColor: widget.g._koseRengi(i),
        zIndex: 1,
      ),
  };

  Future<void> _olustu(int id) async {
    await _harita.init(id);
    if (!mounted) return;
    _id = id;
    _abonelikler.addAll([
      _harita
          .onTap(mapId: id)
          .listen(
            (e) => widget.g.onDokun(
              HaritaNoktasi(e.position.latitude, e.position.longitude),
            ),
          ),
      _harita.onCameraMove(mapId: id).listen((e) => _yakinlik = e.value.zoom),
      _harita
          .onCameraIdle(mapId: id)
          .listen((_) => widget.g.onYakinlik(_yakinlik)),
    ]);
    widget.g.onHazir(
      (n, y) => _harita.animateCamera(
        google.CameraUpdate.newLatLngZoom(_ll(n), y),
        mapId: id,
      ),
    );
    // Harita açılırken değişen bir şey olduysa şimdi yetiş.
    _esitle();
  }

  void _esitle() {
    final id = _id;
    if (id == null) return;
    final ayar = _ayar(), alanlar = _alanlar(), daireler = _daireler();
    if (ayar != _sonAyar) {
      _harita.updateMapConfiguration(ayar, mapId: id);
      _sonAyar = ayar;
    }
    if (!setEquals(alanlar, _sonAlanlar)) {
      _harita.updatePolygons(
        google.PolygonUpdates.from(_sonAlanlar, alanlar),
        mapId: id,
      );
      _sonAlanlar = alanlar;
    }
    if (!setEquals(daireler, _sonDaireler)) {
      _harita.updateCircles(
        google.CircleUpdates.from(_sonDaireler, daireler),
        mapId: id,
      );
      _sonDaireler = daireler;
    }
  }

  @override
  void didUpdateWidget(_GoogleHarita eski) {
    super.didUpdateWidget(eski);
    _esitle();
  }

  @override
  void dispose() {
    for (final a in _abonelikler) {
      a.cancel();
    }
    final id = _id;
    if (id != null) _harita.dispose(mapId: id);
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => _harita.buildViewWithConfiguration(
    _no,
    _olustu,
    widgetConfiguration: google.MapWidgetConfiguration(
      initialCameraPosition: google.CameraPosition(
        target: _ll(widget.g.merkez),
        zoom: widget.g.yakinlik,
      ),
      textDirection: Directionality.of(context),
      gestureRecognizers: _hareketler,
    ),
    mapConfiguration: _ilkAyar,
    mapObjects: _ilkNesneler,
  );
}
