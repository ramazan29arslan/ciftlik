import 'dart:async' show TimeoutException;

import 'package:firebase_core/firebase_core.dart' show FirebaseException;

/// Yakalanan bir hatayı kullanıcıya gösterilecek Türkçe cümleye çevirir.
///
/// [ne] işlemin sonucunu söyleyen tam cümle olmalı ("Üye çıkarılamadı.");
/// arkasına sebep ekleniyor. Ham hata metni bilerek gösterilmiyor:
/// Firebase'in mesajları İngilizce ve kullanıcıya bir şey anlatmıyor.
String hataMesaji(String ne, Object hata) => '$ne ${_sebep(hata)}';

String _sebep(Object hata) {
  if (hata is TimeoutException) return _baglanti;
  if (hata is FirebaseException) {
    switch (hata.code) {
      case 'permission-denied':
        return 'Bu işlem için yetkiniz yok.';
      case 'unauthenticated':
        return 'Oturumunuz kapanmış, tekrar giriş yapın.';
      case 'unavailable':
      case 'deadline-exceeded':
      case 'network-request-failed':
        return _baglanti;
    }
  }
  return 'Lütfen biraz sonra tekrar deneyin.';
}

const _baglanti = 'İnternet bağlantınızı kontrol edip tekrar deneyin.';
