/// Turkce metinleri arama/karsilastirma icin sadelestirir.
///
/// `toLowerCase()` tek basina yetmiyor: 'İ' kucultuldugunde 'i' + birlesik
/// nokta (iki kod birimi) uretir ve 'I' → 'i' olur, Turkce'de ise 'ı'
/// olmalidir. Ayrica kullanici 'sigir' yazip 'Sığır' bulabilsin diye
/// sapkali/noktali harfler ASCII karsiliklarina indirilir.
String trNormalize(String input) {
  const upper = {
    'İ': 'i',
    'I': 'i',
    'Ş': 's',
    'Ğ': 'g',
    'Ü': 'u',
    'Ö': 'o',
    'Ç': 'c',
    'Â': 'a',
    'Î': 'i',
    'Û': 'u',
  };
  const lower = {
    'ı': 'i',
    'ş': 's',
    'ğ': 'g',
    'ü': 'u',
    'ö': 'o',
    'ç': 'c',
    'â': 'a',
    'î': 'i',
    'û': 'u',
  };

  var out = input;
  upper.forEach((k, v) => out = out.replaceAll(k, v));
  out = out.toLowerCase();
  lower.forEach((k, v) => out = out.replaceAll(k, v));
  return out.trim();
}

/// `needle`, `haystack` icinde (Turkce duyarsiz) geciyor mu.
bool trContains(String? haystack, String needle) {
  if (haystack == null) return false;
  return trNormalize(haystack).contains(trNormalize(needle));
}

/// Iki metin (Turkce duyarsiz) ayni mi.
bool trEquals(String? a, String? b) {
  if (a == null || b == null) return false;
  return trNormalize(a) == trNormalize(b);
}
