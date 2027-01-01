import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:hive_flutter/hive_flutter.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_core/firebase_core.dart';
import 'firebase_options.dart';

import 'core/services/hesap_yasam_dongusu.dart';
import 'core/services/platform_kaydi.dart';
import 'core/theme/app_theme.dart';
import 'core/theme/tema_verisi.dart';
import 'core/theme/uygulama_temasi.dart';
import 'core/router/app_router.dart';
import 'core/di/providers.dart';
import 'features/notifications/presentation/widgets/bildirim_kapisi.dart';
import 'shared/widgets/update_gate.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();

  SystemChrome.setSystemUIOverlayStyle(
    const SystemUiOverlayStyle(
      statusBarColor: Colors.transparent,
      statusBarIconBrightness: Brightness.dark,
    ),
  );

  await SystemChrome.setPreferredOrientations([
    DeviceOrientation.portraitUp,
    DeviceOrientation.portraitDown,
  ]);

  await Firebase.initializeApp(options: DefaultFirebaseOptions.currentPlatform);

  // Giriste ve oturum geri yuklendiginde platformu kaydet; yonetim paneli
  // kullanicinin hangi isletim sisteminden geldigini buradan okuyor.
  FirebaseAuth.instance.authStateChanges().listen((kullanici) {
    if (kullanici == null) return;
    PlatformKaydi.yaz();
    // Bekleyen silme/dondurma isteği varsa giriş onu geri alır.
    HesapYasamDongusu().giristeGeriAl(kullanici.uid);
  });
  await initializeDateFormatting('tr_TR', null);
  await Hive.initFlutter();

  // Supabase geliştirme aşamasında devre dışı
  // await SupabaseService.initialize();

  final prefs = await SharedPreferences.getInstance();

  runApp(
    ProviderScope(
      overrides: [sharedPreferencesProvider.overrideWithValue(prefs)],
      child: const CiftlikApp(),
    ),
  );
}

class CiftlikApp extends ConsumerWidget {
  const CiftlikApp({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final router = ref.watch(routerProvider);
    final isDarkMode = ref.watch(themeModeProvider);

    return MaterialApp.router(
      title: 'Çiftlik Yönetim',
      debugShowCheckedModeBanner: false,
      theme: temaVerisi(ref.watch(uygulamaTemasiProvider)),
      darkTheme: AppTheme.darkTheme,
      themeMode: isDarkMode ? ThemeMode.dark : ThemeMode.light,
      routerConfig: router,
      locale: const Locale('tr', 'TR'),
      localizationsDelegates: const [
        GlobalMaterialLocalizations.delegate,
        GlobalWidgetsLocalizations.delegate,
        GlobalCupertinoLocalizations.delegate,
      ],
      supportedLocales: const [Locale('tr', 'TR'), Locale('en', 'US')],
      builder: (context, child) {
        return MediaQuery(
          data: MediaQuery.of(
            context,
          ).copyWith(textScaler: TextScaler.noScaling),
          // Bos bir alana dokunulunca klavye kapansin.
          child: GestureDetector(
            behavior: HitTestBehavior.translucent,
            onTap: () => FocusManager.instance.primaryFocus?.unfocus(),
            child: BildirimKapisi(child: UpdateGate(child: child!)),
          ),
        );
      },
    );
  }
}
