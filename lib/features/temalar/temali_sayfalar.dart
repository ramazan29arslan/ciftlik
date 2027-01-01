import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/theme/uygulama_temasi.dart';
import '../../shared/widgets/main_scaffold.dart';
import '../animals/presentation/pages/animals_list_page.dart';
import '../buildings/presentation/pages/buildings_list_page.dart';
import '../dashboard/presentation/pages/dashboard_page.dart';
import '../fields/presentation/pages/fields_list_page.dart';
import '../stock/presentation/pages/stock_list_page.dart';
import '../vehicles/presentation/pages/vehicles_list_page.dart';
import 'harita/harita_ana_sayfa.dart';
import 'harita/harita_iskelet.dart';
import 'harita/harita_liste.dart';
import 'kupe/kupe_ana_sayfa.dart';
import 'kupe/kupe_iskelet.dart';
import 'kupe/kupe_liste.dart';
import 'ortak/bolumler.dart';

// Yonlendiricinin actigi sayfalar. Klasik temada eskisiyle ayni widget
// donuyor; ayrim yalniz burada, sayfalarin icinde tema kontrolu yok.

class TemaliIskelet extends ConsumerWidget {
  final Widget child;
  const TemaliIskelet({super.key, required this.child});

  @override
  Widget build(BuildContext context, WidgetRef ref) =>
      switch (ref.watch(uygulamaTemasiProvider)) {
        UygulamaTemasi.klasik => MainScaffold(child: child),
        UygulamaTemasi.kupe => KupeIskelet(child: child),
        UygulamaTemasi.harita => HaritaIskelet(child: child),
      };
}

class TemaliAnaSayfa extends ConsumerWidget {
  const TemaliAnaSayfa({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) =>
      switch (ref.watch(uygulamaTemasiProvider)) {
        UygulamaTemasi.klasik => const DashboardPage(),
        UygulamaTemasi.kupe => const KupeAnaSayfa(),
        UygulamaTemasi.harita => const HaritaAnaSayfa(),
      };
}

class TemaliListe extends ConsumerWidget {
  final Bolum bolum;
  const TemaliListe(this.bolum, {super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) =>
      switch (ref.watch(uygulamaTemasiProvider)) {
        UygulamaTemasi.klasik => switch (bolum) {
          Bolum.hayvan => const AnimalsListPage(),
          Bolum.arac => const VehiclesListPage(),
          Bolum.tarla => const FieldsListPage(),
          Bolum.stok => const StockListPage(),
          Bolum.yapi => const BuildingsListPage(),
        },
        UygulamaTemasi.kupe => KupeListe(bolum),
        UygulamaTemasi.harita => HaritaListe(bolum),
      };
}
