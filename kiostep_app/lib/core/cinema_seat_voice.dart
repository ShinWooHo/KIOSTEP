const _spokenRows = {
  '에이': 'A',
  '비': 'B',
  '씨': 'C',
  '시': 'C',
  '디': 'D',
  '이': 'E',
  '에프': 'F',
  '에푸': 'F',
};

const _spokenNumbers = {
  '일곱': '7',
  '여덟': '8',
  '여섯': '6',
  '다섯': '5',
  '하나': '1',
  '한': '1',
  '둘': '2',
  '두': '2',
  '셋': '3',
  '세': '3',
  '넷': '4',
  '네': '4',
  '일': '1',
  '이': '2',
  '삼': '3',
  '사': '4',
  '오': '5',
  '육': '6',
  '칠': '7',
  '팔': '8',
  '구': '9',
  '영': '0',
  '원': '1',
  '투': '2',
  '쓰리': '3',
  '스리': '3',
  '포': '4',
};

const _rowGap = r'\s*(?:열\s*)?[-.]?\s*';
final _numberWords = _spokenNumbers.keys.join('|');
// 'A E'의 E는 2번이지만, 'A E6'의 E는 다음 좌석의 행이다.
final _eAsTwo = 'e(?![a-z0-9]|$_rowGap(?:\\d(?!\\d)|$_numberWords))';

final _seatCode = RegExp(
  // '다시 한 번'의 '시 한'이나 영어 단어의 마지막 글자를 좌석으로 읽지 않는다.
  r'((?<![a-z])[a-z]|에이|에프|에푸|비|씨|(?<![가-힣])시|디|이)'
  '$_rowGap(\\d+|$_numberWords|$_eAsTwo)'
  // 숫자 2를 E열로 읽을 때는 한 자리 번호만 받는다. '126', '26명'은 좌석이 아니다.
  '|(?<![a-z0-9])2$_rowGap(\\d|$_numberWords|$_eAsTwo)'
  r'(?!\d|\s*(?:명|장|시|분|원))',
  caseSensitive: false,
);

/// 반복해서 말한 좌석은 한 번만 반환하며, 범위를 벗어난 번호는 호출부가 안내한다.
List<String> cinemaSeatsFromSpeech(String heard) {
  final seats = <String>{};
  for (final match in _seatCode.allMatches(heard)) {
    final row = match.group(1) ?? 'E';
    final number = (match.group(2) ?? match.group(3)!).toLowerCase();
    final column = number == 'e' ? '2' : _spokenNumbers[number] ?? number;
    seats.add('${_spokenRows[row] ?? row.toUpperCase()}$column');
  }
  return seats.toList();
}
