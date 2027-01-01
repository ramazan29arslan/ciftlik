import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../providers/hatirlatma_provider.dart';

/// Uygulama açıkken telefondaki hatırlatmaları güncel tutar ve bildirime
/// dokunulunca Bildirimler sayfasını açar.
///
/// [UpdateGate] gibi `MaterialApp.builder` içine sarılıyor: hangi sayfada
/// olunduğundan bağımsız çalışsın.
class BildirimKapisi extends ConsumerStatefulWidget {
  const BildirimKapisi({super.key, required this.child});

  final Widget child;

  @override
  ConsumerState<BildirimKapisi> createState() => _BildirimKapisiState();
}

class _BildirimKapisiState extends ConsumerState<BildirimKapisi> {
  @override
  void initState() {
    super.initState();
    // İlk kareden sonra: uygulamayı bir bildirim açtıysa hemen sayfa
    // açılacak ve o an yönlendirici hazır olmalı.
    WidgetsBinding.instance.addPostFrameCallback((_) {
      unawaited(
        ref
            .read(telefonBildirimleriProvider)
            .hazir
            .catchError((Object e) => debugPrint('Bildirimler açılamadı: $e')),
      );
    });
  }

  @override
  Widget build(BuildContext context) {
    ref.watch(bildirimEsitleyiciProvider);
    return widget.child;
  }
}
