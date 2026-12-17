/// Türkçe karakterlere duyarsız arama için metni sadeleştirir:
/// ı/İ/I -> i, ş -> s, ğ -> g, ü -> u, ö -> o, ç -> c, küçük harf.
/// Dart'ın `toLowerCase()` işlemi 'İ' için birleşik nokta (U+0307) ürettiğinden
/// önce kendi eşlememizi uygularız.
String foldTr(String input) {
  final sb = StringBuffer();
  for (final rune in input.runes) {
    final c = String.fromCharCode(rune);
    switch (c) {
      case 'ı' || 'İ' || 'I' || 'î' || 'Î':
        sb.write('i');
      case 'ş' || 'Ş':
        sb.write('s');
      case 'ğ' || 'Ğ':
        sb.write('g');
      case 'ü' || 'Ü' || 'û' || 'Û':
        sb.write('u');
      case 'ö' || 'Ö':
        sb.write('o');
      case 'ç' || 'Ç':
        sb.write('c');
      case 'â' || 'Â':
        sb.write('a');
      case '̇':
        break; // birleşik nokta işareti
      default:
        sb.write(c.toLowerCase());
    }
  }
  return sb.toString();
}
