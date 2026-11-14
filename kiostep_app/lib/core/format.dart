/// 12345 → "12,345원"
String won(int v) {
  final s = v.toString().replaceAllMapped(
      RegExp(r'(\d)(?=(\d{3})+$)'), (m) => '${m[1]},');
  return '$s원';
}
