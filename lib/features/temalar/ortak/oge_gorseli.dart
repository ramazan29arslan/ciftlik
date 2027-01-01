import 'dart:io';

import 'package:flutter/material.dart';

import '../../../core/utils/farm_icons.dart';
import 'bolumler.dart';

/// Kaydin fotografi; yoksa ya da yuklenmezse cizimi.
class OgeGorseli extends StatelessWidget {
  final ListeOgesi oge;
  final double boyut;
  const OgeGorseli(this.oge, {super.key, required this.boyut});

  @override
  Widget build(BuildContext context) {
    final cizim = FarmIconImage(
      asset: oge.gorsel,
      yedek: oge.yedekIkon,
      size: boyut,
    );
    final foto = oge.foto;
    if (foto == null || foto.isEmpty) return cizim;

    Widget hata(BuildContext _, Object _, StackTrace? _) => cizim;
    final yerel = foto.startsWith('/') || foto.startsWith('file://');
    return ClipRRect(
      borderRadius: BorderRadius.circular(boyut * 0.18),
      child: yerel
          ? Image.file(
              File(foto.replaceFirst('file://', '')),
              width: boyut,
              height: boyut,
              fit: BoxFit.cover,
              errorBuilder: hata,
            )
          : Image.network(
              foto,
              width: boyut,
              height: boyut,
              fit: BoxFit.cover,
              errorBuilder: hata,
            ),
    );
  }
}
