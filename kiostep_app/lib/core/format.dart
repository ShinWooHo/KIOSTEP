/// 12345 → "12,345원"
String won(int v) {
  final s = v.toString().replaceAllMapped(
      RegExp(r'(\d)(?=(\d{3})+$)'), (m) => '${m[1]},');
  return '$s원';
}

/// 1000 → "1,000 크레딧"
String credits(int v) {
  final s = won(v);
  return '${s.substring(0, s.length - 1)} 크레딧';
}
