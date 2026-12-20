import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../../core/di/settings_provider.dart';
import '../../../../core/di/yakit_gecmis_provider.dart';
import '../../../../core/services/yakit_fiyat_servisi.dart';

/// Yakit fiyatlari ve gunluk gecmis.
///
/// Kullanici bir baslangic tarihi seciyor, sayfa o tarihten bugune olan
/// degisimi hem lira hem yuzde olarak gosteriyor. Altinda gunluk kayitlar
/// listeleniyor.
///
/// Kayit panelin fiyat cekmeye basladigi gunden itibaren var; daha eskisi
/// yok. Takvim de o tarihten once acilmiyor, yoksa kullanici bos donen bir
/// tarih secip veriyi kayip saniyor.
class YakitFiyatlariPage extends ConsumerStatefulWidget {
  const YakitFiyatlariPage({super.key});

  @override
  ConsumerState<YakitFiyatlariPage> createState() => _YakitFiyatlariPageState();
}

class _YakitFiyatlariPageState extends ConsumerState<YakitFiyatlariPage> {
  DateTime? _baslangic;

  @override
  Widget build(BuildContext context) {
    final il = ref.watch(settingsProvider.select((a) => a.il));
    final gecmis = ref.watch(yakitGecmisiProvider);

    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        title: const Text('Yakıt Fiyatları'),
        backgroundColor: AppColors.primary,
        foregroundColor: Colors.white,
      ),
      body: gecmis.when(
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (e, _) => _Bilgi(
          ikon: Icons.cloud_off_rounded,
          baslik: 'Fiyatlar okunamadı',
          aciklama: 'İnternet bağlantınızı kontrol edip tekrar deneyin.',
        ),
        data: (liste) {
          if (il.trim().isEmpty) {
            return const _Bilgi(
              ikon: Icons.place_outlined,
              baslik: 'Önce il seçin',
              aciklama:
                  'Yakıt fiyatları ile göre değişiyor. Ayarlar sayfasından '
                  'ilinizi seçtiğinizde fiyatlar burada görünür.',
            );
          }
          if (liste.isEmpty) {
            return const _Bilgi(
              ikon: Icons.local_gas_station_outlined,
              baslik: 'Kayıt yok',
              aciklama: 'Bu il için henüz fiyat kaydı alınmamış.',
            );
          }
          return _Icerik(
            il: il,
            liste: liste,
            baslangic: _baslangic ?? liste.first.gun,
            onTarih: (t) => setState(() => _baslangic = t),
          );
        },
      ),
    );
  }
}

class _Icerik extends StatelessWidget {
  final String il;
  final List<GunlukYakit> liste;
  final DateTime baslangic;
  final ValueChanged<DateTime> onTarih;

  const _Icerik({
    required this.il,
    required this.liste,
    required this.baslangic,
    required this.onTarih,
  });

  @override
  Widget build(BuildContext context) {
    final ilk = liste.first.gun;
    final son = liste.last;
    final secilen = YakitGecmisServisi.guneEnYakin(liste, baslangic);

    // 10 yillik kayit ~3650 satir. Hepsini bir Column'da cizmek acilisi
    // kilitlerdi; satirlar tembel cizilsin diye sliver listesi.
    final gunler = liste.reversed.toList();

    return CustomScrollView(
      slivers: [
        SliverPadding(
          padding: const EdgeInsets.fromLTRB(16, 16, 16, 0),
          sliver: SliverList.list(
            children: [
        _TarihSecici(
          il: il,
          baslangic: baslangic,
          enEski: ilk,
          enYeni: son.gun,
          secilenKayit: secilen,
          onTarih: onTarih,
        ),
        const SizedBox(height: 16),

        Text(
          'Değişim',
          style: Theme.of(context).textTheme.titleSmall?.copyWith(
            fontWeight: FontWeight.w700,
          ),
        ),
        const SizedBox(height: 8),
        for (final tur in YakitTuru.values)
          _DegisimKarti(
            tur: tur,
            eski: secilen?.tur(tur),
            yeni: son.tur(tur),
            eskiGun: secilen?.gun,
            yeniGun: son.gun,
          ),

        const SizedBox(height: 24),
            ],
          ),
        ),

        SliverPadding(
          padding: const EdgeInsets.symmetric(horizontal: 16),
          sliver: SliverToBoxAdapter(child: _TabloBasligi(adet: gunler.length)),
        ),
        SliverPadding(
          padding: const EdgeInsets.symmetric(horizontal: 16),
          sliver: SliverList.builder(
            itemCount: gunler.length,
            itemBuilder: (_, i) => _TabloSatiri(gun: gunler[i], cift: i.isEven),
          ),
        ),

        SliverPadding(
          padding: const EdgeInsets.fromLTRB(16, 16, 16, 32),
          sliver: SliverToBoxAdapter(
            child: Text(
              'Fiyatlar Petrol Ofisi’nin tavsiye fiyatıdır; bayiler farklı '
              'satabilir. Kayıt ${_tarih(ilk)} tarihinde başladı.',
              style: TextStyle(fontSize: 12, color: Colors.grey.shade600),
            ),
          ),
        ),
      ],
    );
  }
}

class _TarihSecici extends StatelessWidget {
  final String il;
  final DateTime baslangic;
  final DateTime enEski;
  final DateTime enYeni;
  final GunlukYakit? secilenKayit;
  final ValueChanged<DateTime> onTarih;

  const _TarihSecici({
    required this.il,
    required this.baslangic,
    required this.enEski,
    required this.enYeni,
    required this.secilenKayit,
    required this.onTarih,
  });

  @override
  Widget build(BuildContext context) {
    // Secilen gunde kayit yoksa hangi kaydin kullanildigini soyluyoruz:
    // sessizce baska bir gunun fiyatini gostermek yaniltici olurdu.
    final kayitGunu = secilenKayit?.gun;
    final kaydirildi = kayitGunu != null && !_ayniGun(kayitGunu, baslangic);

    return Card(
      margin: EdgeInsets.zero,
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Icon(Icons.place_rounded, size: 16, color: AppColors.primary),
                const SizedBox(width: 4),
                Text(
                  il,
                  style: const TextStyle(fontWeight: FontWeight.w700),
                ),
              ],
            ),
            const SizedBox(height: 12),
            OutlinedButton.icon(
              onPressed: () async {
                final secim = await showDatePicker(
                  context: context,
                  initialDate: baslangic,
                  firstDate: enEski,
                  lastDate: enYeni,
                  locale: const Locale('tr', 'TR'),
                  helpText: 'Karşılaştırma tarihi',
                );
                if (secim != null) onTarih(secim);
              },
              icon: const Icon(Icons.calendar_today_rounded, size: 16),
              label: Text('Karşılaştır: ${_tarih(baslangic)}'),
            ),
            if (kaydirildi) ...[
              const SizedBox(height: 8),
              Text(
                'O gün kayıt yok; en yakın önceki kayıt '
                '(${_tarih(kayitGunu)}) kullanıldı.',
                style: TextStyle(fontSize: 12, color: Colors.grey.shade600),
              ),
            ],
          ],
        ),
      ),
    );
  }
}

class _DegisimKarti extends StatelessWidget {
  final YakitTuru tur;
  final double? eski;
  final double? yeni;
  final DateTime? eskiGun;
  final DateTime yeniGun;

  const _DegisimKarti({
    required this.tur,
    required this.eski,
    required this.yeni,
    required this.eskiGun,
    required this.yeniGun,
  });

  @override
  Widget build(BuildContext context) {
    final degisim = YakitDegisim.arasinda(eski, yeni);

    return Card(
      margin: const EdgeInsets.only(bottom: 8),
      child: Padding(
        padding: const EdgeInsets.all(14),
        child: Row(
          children: [
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    tur.uzun,
                    style: const TextStyle(
                      fontWeight: FontWeight.w700,
                      fontSize: 14,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    eski == null
                        ? 'Karşılaştırma için kayıt yok'
                        : '${_para(eski!)} → ${_para(yeni)}',
                    style: TextStyle(
                      fontSize: 13,
                      color: Colors.grey.shade700,
                    ),
                  ),
                ],
              ),
            ),
            if (degisim != null) _DegisimRozeti(degisim: degisim),
          ],
        ),
      ),
    );
  }
}

class _DegisimRozeti extends StatelessWidget {
  final YakitDegisim degisim;
  const _DegisimRozeti({required this.degisim});

  @override
  Widget build(BuildContext context) {
    if (degisim.degismedi) {
      return Text(
        'Değişmedi',
        style: TextStyle(fontSize: 13, color: Colors.grey.shade600),
      );
    }

    // Zam kirmizi, indirim yesil.
    final artti = degisim.artti;
    final renk = artti ? const Color(0xFFD32F2F) : const Color(0xFF2E7D32);
    final isaret = artti ? '+' : '−';
    final fark = degisim.fark.abs();
    final yuzde = degisim.yuzde.abs();

    return Column(
      crossAxisAlignment: CrossAxisAlignment.end,
      children: [
        Text(
          '$isaret${_sayiTr(yuzde, 1)}%',
          style: TextStyle(
            fontSize: 16,
            fontWeight: FontWeight.w800,
            color: renk,
          ),
        ),
        Text(
          '$isaret${_sayiTr(fark, 2)} ₺',
          style: TextStyle(fontSize: 12, color: renk),
        ),
      ],
    );
  }
}

/// Gunluk kayit tablosunun sutun basliklari.
class _TabloBasligi extends StatelessWidget {
  final int adet;
  const _TabloBasligi({required this.adet});

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Text(
              'Günlük kayıtlar',
              style: Theme.of(context).textTheme.titleSmall?.copyWith(
                fontWeight: FontWeight.w700,
              ),
            ),
            const Spacer(),
            Text(
              '$adet gün',
              style: TextStyle(fontSize: 12, color: Colors.grey.shade600),
            ),
          ],
        ),
        const SizedBox(height: 8),
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
          child: Row(
            children: [
              const Expanded(flex: 3, child: _Baslik('Tarih')),
              for (final t in YakitTuru.values)
                Expanded(flex: 2, child: _Baslik(t.kisa, sag: true)),
            ],
          ),
        ),
        const Divider(height: 1),
      ],
    );
  }
}

class _TabloSatiri extends StatelessWidget {
  final GunlukYakit gun;

  /// Zebra deseni: 3600 satirlik listede goz satiri kaybetmesin.
  final bool cift;

  const _TabloSatiri({required this.gun, required this.cift});

  @override
  Widget build(BuildContext context) {
    return Container(
      color: cift ? Colors.grey.withValues(alpha: 0.05) : null,
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
      child: Row(
        children: [
          Expanded(
            flex: 3,
            child: Text(
              _tarih(gun.gun),
              style: const TextStyle(fontSize: 13),
              maxLines: 1,
            ),
          ),
          for (final t in YakitTuru.values)
            Expanded(
              flex: 2,
              child: Text(
                _para(gun.tur(t)),
                textAlign: TextAlign.right,
                style: const TextStyle(
                  fontSize: 13,
                  fontWeight: FontWeight.w600,
                ),
                maxLines: 1,
              ),
            ),
        ],
      ),
    );
  }
}

class _Baslik extends StatelessWidget {
  final String metin;
  final bool sag;
  const _Baslik(this.metin, {this.sag = false});

  @override
  Widget build(BuildContext context) {
    return Text(
      metin,
      textAlign: sag ? TextAlign.right : TextAlign.left,
      style: TextStyle(
        fontSize: 12,
        fontWeight: FontWeight.w700,
        color: Colors.grey.shade600,
      ),
    );
  }
}

class _Bilgi extends StatelessWidget {
  final IconData ikon;
  final String baslik;
  final String aciklama;
  const _Bilgi({
    required this.ikon,
    required this.baslik,
    required this.aciklama,
  });

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(32),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(ikon, size: 48, color: Colors.grey.shade400),
            const SizedBox(height: 12),
            Text(
              baslik,
              style: const TextStyle(
                fontSize: 16,
                fontWeight: FontWeight.w700,
              ),
            ),
            const SizedBox(height: 6),
            Text(
              aciklama,
              textAlign: TextAlign.center,
              style: TextStyle(fontSize: 13, color: Colors.grey.shade600),
            ),
          ],
        ),
      ),
    );
  }
}

// ── Biçimlendirme ─────────────────────────────────────────

const _aylar = [
  'Oca', 'Şub', 'Mar', 'Nis', 'May', 'Haz',
  'Tem', 'Ağu', 'Eyl', 'Eki', 'Kas', 'Ara',
];

String _tarih(DateTime t) => '${t.day} ${_aylar[t.month - 1]} ${t.year}';

bool _ayniGun(DateTime a, DateTime b) =>
    a.year == b.year && a.month == b.month && a.day == b.day;

/// Turkce ondalik ayraci virgul.
String _sayiTr(double d, int basamak) =>
    d.toStringAsFixed(basamak).replaceAll('.', ',');

String _para(double? d) => d == null ? '—' : _sayiTr(d, 2);
