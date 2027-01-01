import 'package:flutter/material.dart';

/// Yeni temalarin arama alani; gorunumu cagiran tema veriyor.
class AramaKutusu extends StatefulWidget {
  final String ipucu;
  final ValueChanged<String> onDegisti;
  final TextStyle yazi;
  final Color ipucuRengi;
  final InputBorder kenar;
  final Color dolgu;

  const AramaKutusu({
    super.key,
    required this.ipucu,
    required this.onDegisti,
    required this.yazi,
    required this.ipucuRengi,
    required this.kenar,
    required this.dolgu,
  });

  @override
  State<AramaKutusu> createState() => _AramaKutusuState();
}

class _AramaKutusuState extends State<AramaKutusu> {
  final _metin = TextEditingController();

  @override
  void dispose() {
    _metin.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return TextField(
      controller: _metin,
      onChanged: (s) => setState(() => widget.onDegisti(s)),
      textInputAction: TextInputAction.search,
      style: widget.yazi,
      decoration: InputDecoration(
        hintText: widget.ipucu,
        hintStyle: widget.yazi.copyWith(color: widget.ipucuRengi),
        filled: true,
        fillColor: widget.dolgu,
        contentPadding: const EdgeInsets.symmetric(vertical: 14),
        prefixIcon: Icon(
          Icons.search_rounded,
          size: 27,
          color: widget.yazi.color,
        ),
        suffixIcon: _metin.text.isEmpty
            ? null
            : IconButton(
                tooltip: 'Aramayı sil',
                icon: const Icon(Icons.close_rounded),
                onPressed: () => setState(() {
                  _metin.clear();
                  widget.onDegisti('');
                }),
              ),
        border: widget.kenar,
        enabledBorder: widget.kenar,
        focusedBorder: widget.kenar,
      ),
    );
  }
}
