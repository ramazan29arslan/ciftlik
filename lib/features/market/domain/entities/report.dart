/// Kullanicinin bir ilani ya da satiçiyi sikayet etmesi.
///
/// Mevcut `feedback` koleksiyonu genel geri bildirim icin; orada sikayetin
/// neyle ilgili oldugu belli olmuyor. Sikayet belirli bir hedefe bagli
/// olmali ki yonetim paneli dogrudan o ilana ya da kullaniciya gidebilsin.
enum ReportReason {
  misleading,
  fraud,
  inappropriate,
  wrongCategory,
  animalWelfare,
  duplicate,
  other,
}

extension ReportReasonLabel on ReportReason {
  String get label {
    switch (this) {
      case ReportReason.misleading:
        return 'Yanıltıcı bilgi';
      case ReportReason.fraud:
        return 'Dolandırıcılık şüphesi';
      case ReportReason.inappropriate:
        return 'Uygunsuz içerik';
      case ReportReason.wrongCategory:
        return 'Yanlış kategori';
      case ReportReason.animalWelfare:
        return 'Hayvan sağlığı veya refahı';
      case ReportReason.duplicate:
        return 'Aynı ilan tekrar açılmış';
      case ReportReason.other:
        return 'Diğer';
    }
  }

  /// Serbest metni zorunlu kilanlar: "Diğer" denip bos birakilirsa
  /// yonetici elinde hicbir bilgi olmadan karar vermek zorunda kalir.
  bool get aciklamaZorunlu =>
      this == ReportReason.other || this == ReportReason.fraud;
}

enum ReportTargetType { listing, user }

class Report {
  final String id;
  final ReportTargetType targetType;
  final String targetId;

  /// Sikayet edilen icerigin sahibi. Ilan sikayetinde saticinin kimligi;
  /// panelde "bu kullaniciya kac sikayet gelmis" sorusunu cevaplar.
  final String? targetOwnerId;

  final ReportReason reason;
  final String? detail;

  final String reporterId;
  final String? reporterEmail;
  final String? reporterName;

  final DateTime createdAt;

  const Report({
    required this.id,
    required this.targetType,
    required this.targetId,
    this.targetOwnerId,
    required this.reason,
    this.detail,
    required this.reporterId,
    this.reporterEmail,
    this.reporterName,
    required this.createdAt,
  });

  Map<String, dynamic> toFirestore() => {
        'targetType': targetType.name,
        'targetId': targetId,
        'targetOwnerId': targetOwnerId,
        'reason': reason.name,
        'reasonLabel': reason.label,
        'detail': detail,
        'reporterId': reporterId,
        'reporterEmail': reporterEmail,
        'reporterName': reporterName,
        'status': 'pending',
        'createdAt': DateTime.now().toUtc(),
      };
}
