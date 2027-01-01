import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../../core/models/harita_alani.dart';
import '../../../buildings/presentation/providers/buildings_provider.dart';
import '../../../fields/presentation/providers/fields_provider.dart';

/// Çiftliğin haritadaki yaklaşık yeri: konumu işaretli ilk kayıt.
///
/// Yeni kayıt eklerken harita bütün Türkiye yerine buradan açılsın diye;
/// hiç işaretli kayıt yoksa null.
final ciftlikKonumuProvider = Provider<HaritaNoktasi?>((ref) {
  for (final f in ref.watch(fieldsNotifierProvider)) {
    if (f.mapArea != null) return f.mapArea!.merkez;
  }
  for (final b in ref.watch(buildingsNotifierProvider)) {
    if (b.mapArea != null) return b.mapArea!.merkez;
  }
  return null;
});
