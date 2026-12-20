import 'package:flutter/material.dart';

import '../../../../core/theme/app_colors.dart';
import '../../data/services/report_service.dart';
import '../../domain/entities/report.dart';

/// Sikayet formu. Alttan acilan sayfa olarak gosterilir.
///
/// Sikayet edenin kimligi sikayet edilene hicbir zaman gosterilmiyor;
/// kullanici bunu bilmezse sikayet etmekten cekinir, bu yuzden formda
/// aciklikla yaziyor.
class ReportSheet extends StatefulWidget {
  const ReportSheet({
    super.key,
    required this.targetType,
    required this.targetId,
    this.targetOwnerId,
    required this.baslik,
  });

  final ReportTargetType targetType;
  final String targetId;
  final String? targetOwnerId;

  /// Kullaniciya neyi sikayet ettigini hatirlatmak icin.
  final String baslik;

  static Future<void> goster(
    BuildContext context, {
    required ReportTargetType targetType,
    required String targetId,
    String? targetOwnerId,
    required String baslik,
  }) {
    return showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (_) => ReportSheet(
        targetType: targetType,
        targetId: targetId,
        targetOwnerId: targetOwnerId,
        baslik: baslik,
      ),
    );
  }

  @override
  State<ReportSheet> createState() => _ReportSheetState();
}

class _ReportSheetState extends State<ReportSheet> {
  ReportReason? _sebep;
  final _detayCtrl = TextEditingController();
  bool _gonderiliyor = false;
  String? _hata;

  @override
  void dispose() {
    _detayCtrl.dispose();
    super.dispose();
  }

  bool get _gonderilebilir {
    if (_sebep == null || _gonderiliyor) return false;
    if (_sebep!.aciklamaZorunlu && _detayCtrl.text.trim().length < 10) {
      return false;
    }
    return true;
  }

  Future<void> _gonder() async {
    setState(() {
      _gonderiliyor = true;
      _hata = null;
    });
    try {
      await ReportService().gonder(
        targetType: widget.targetType,
        targetId: widget.targetId,
        targetOwnerId: widget.targetOwnerId,
        reason: _sebep!,
        detail: _detayCtrl.text,
      );
      if (!mounted) return;
      Navigator.of(context).pop();
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Şikayetiniz iletildi. İnceleyeceğiz.'),
          backgroundColor: AppColors.primary,
        ),
      );
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _gonderiliyor = false;
        _hata = e is ArgumentError
            ? e.message.toString()
            : 'Gönderilemedi. İnternet bağlantınızı kontrol edin.';
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final altBosluk = MediaQuery.of(context).viewInsets.bottom;

    return Padding(
      padding: EdgeInsets.only(bottom: altBosluk),
      child: Container(
        decoration: const BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
        ),
        child: SafeArea(
          top: false,
          child: SingleChildScrollView(
            padding: const EdgeInsets.fromLTRB(20, 12, 20, 20),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Center(
                  child: Container(
                    width: 36,
                    height: 4,
                    decoration: BoxDecoration(
                      color: Colors.black12,
                      borderRadius: BorderRadius.circular(2),
                    ),
                  ),
                ),
                const SizedBox(height: 16),
                const Text(
                  'Şikayet et',
                  style: TextStyle(fontSize: 18, fontWeight: FontWeight.w700),
                ),
                const SizedBox(height: 4),
                Text(
                  widget.baslik,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(fontSize: 13, color: Colors.black54),
                ),
                const SizedBox(height: 16),

                const Text(
                  'Sebep',
                  style: TextStyle(fontSize: 13, fontWeight: FontWeight.w600),
                ),
                const SizedBox(height: 8),
                ...ReportReason.values.map(
                  (r) => RadioListTile<ReportReason>(
                    value: r,
                    groupValue: _sebep,
                    onChanged: (v) => setState(() => _sebep = v),
                    title: Text(r.label, style: const TextStyle(fontSize: 14)),
                    contentPadding: EdgeInsets.zero,
                    dense: true,
                    activeColor: AppColors.primary,
                  ),
                ),

                const SizedBox(height: 8),
                TextField(
                  controller: _detayCtrl,
                  maxLines: 3,
                  maxLength: 500,
                  onChanged: (_) => setState(() {}),
                  decoration: InputDecoration(
                    labelText: _sebep?.aciklamaZorunlu ?? false
                        ? 'Açıklama (zorunlu)'
                        : 'Açıklama (isteğe bağlı)',
                    hintText: 'Ne olduğunu kısaca anlatın',
                    border: const OutlineInputBorder(),
                  ),
                ),

                if (_hata != null) ...[
                  const SizedBox(height: 4),
                  Text(
                    _hata!,
                    style: const TextStyle(
                      color: AppColors.error,
                      fontSize: 13,
                    ),
                  ),
                ],

                const SizedBox(height: 8),
                const Text(
                  'Kimliğiniz şikayet ettiğiniz kişiye gösterilmez.',
                  style: TextStyle(fontSize: 12, color: Colors.black45),
                ),
                const SizedBox(height: 16),

                SizedBox(
                  width: double.infinity,
                  child: FilledButton(
                    onPressed: _gonderilebilir ? _gonder : null,
                    style: FilledButton.styleFrom(
                      backgroundColor: AppColors.primary,
                      padding: const EdgeInsets.symmetric(vertical: 14),
                    ),
                    child: Text(
                      _gonderiliyor ? 'Gönderiliyor…' : 'Şikayeti gönder',
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
