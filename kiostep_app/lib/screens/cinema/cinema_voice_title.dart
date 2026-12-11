final _nonTitleCharacters = RegExp(r'[^\p{L}\p{N}]+', unicode: true);

String _compactTitle(String text) =>
    text.toLowerCase().replaceAll(_nonTitleCharacters, '');

// 한국어 음성 인식기는 한 제목 안에서도 영어 단어와 한글 발음을 섞어 돌려준다.
const _spokenEnglish = {
  'you': '유',
  'can': '캔',
  'see': '씨',
  'c': '씨',
  'every': '에브리',
  'thing': '씽',
  'everything': '에브리씽',
};

String _spokenTitle(String text) {
  final words = text.toLowerCase().replaceAllMapped(
    RegExp(r'[a-z]+'),
    (match) => _spokenEnglish[match[0]] ?? match[0]!,
  );
  return _compactTitle(words)
      .replaceAll(RegExp(r'유[캔켄][씨시]'), '유캔씨')
      .replaceAll(RegExp(r'에[브버]리[씽싱띵팅]'), '에브리씽');
}

/// 현재 목록의 제목을 찾아 위치를 반환한다. 여러 작품이 같은 정도로 맞으면 -1.
int matchCinemaMovieTitle(String heard, List<String> titles) {
  final literal = _compactTitle(heard);
  final spoken = _spokenTitle(heard);
  if (spoken.isEmpty) return -1;
  final names = titles.map(_spokenTitle).toList();
  var best = -1;
  var bestLength = 0;
  var bestLiteral = false;
  for (var i = 0; i < titles.length; i++) {
    final name = names[i];
    if (name.isEmpty || !spoken.contains(name)) continue;
    final exact = literal.contains(_compactTitle(titles[i]));
    if (name.length > bestLength ||
        (name.length == bestLength && exact && !bestLiteral)) {
      best = i;
      bestLength = name.length;
      bestLiteral = exact;
    } else if (name.length == bestLength && exact == bestLiteral) {
      best = -1;
    }
  }
  if (bestLength > 0) return best;

  // 긴 제목의 일부만 말해도 현재 목록에서 한 작품으로 특정할 수 있어야 한다.
  final phrase = spoken.replaceFirst(
    RegExp(r'(?:으로|로|을|를)?(?:예매해줘|예매할게요|볼게요|볼래요|선택해줘|이요|요)$'),
    '',
  );
  if (phrase.length < 4) return -1;
  final matches = [
    for (var i = 0; i < names.length; i++)
      if (names[i].contains(phrase)) i,
  ];
  return matches.length == 1 ? matches.single : -1;
}
