part of 'cinema_kiosk.dart';

const _wine = Color(0xff8b2537);
const _theater = Color(0xff19191e);
const _panel = Color(0xff29292f);
const _gold = Color(0xfff4cd91);
const _dim = Color(0xffc9c5c4);
const _paper = Color(0xFFF7F7F7);

// 연습 방식 화면처럼 그림자 대신 얇은 테두리와 옅은 색을 쓴다(극장 색은 그대로).
const _card = Color(0xff302a30); // 어두운 바탕 위 카드(와인빛이 살짝 도는 색)
const _line = Color(0xff4d443b); // 어두운 바탕 위 얇은 금빛 테두리
const _ivory = Color(0xFFFDFDFD); // 밝은 바탕 위 카드
ToneColors _cinemaTone(BuildContext context) =>
    PracticePalette.of(context).brand(_wine); // 밝은 바탕 위 와인빛 옅은 바탕·테두리

/// 색이 찬 동그라미 안의 아이콘(연습 방식 화면의 동그란 화살표와 같은 모양).
class _CinemaDot extends StatelessWidget {
  const _CinemaDot(
    this.icon, {
    this.size = 28,
    this.color = _gold,
    this.iconColor = _theater,
  });
  final IconData icon;
  final double size;
  final Color color;
  final Color iconColor;

  @override
  Widget build(BuildContext context) => Container(
    width: size,
    height: size,
    decoration: BoxDecoration(color: color, shape: BoxShape.circle),
    child: Icon(icon, size: size * .62, color: iconColor),
  );
}

const _posters = {
  '국제시장': 'market',
  '명량': 'admiral',
  '극한직업': 'chicken',
  '7번방의 선물': 'gift',
  '광해, 왕이 된 남자': 'king',
  '변호인': 'attorney',
  '베테랑': 'veteran',
  '암살': 'assassination',
  '택시운전사': 'taxi',
  '신과함께-죄와 벌': 'gods',
};

Widget _poster(Movie movie) => AspectRatio(
  key: ValueKey('cinema-poster-${movie.rank}'),
  aspectRatio: 2 / 3,
  child: ColoredBox(color: _panel, child: _posterImage(movie)),
);

Widget _posterImage(Movie movie) {
  final url = movie.posterUrl;
  if (movie.fromPublicData && url != null) {
    return Image.network(
      url,
      fit: BoxFit.cover,
      alignment: Alignment.center,
      excludeFromSemantics: true,
      errorBuilder: (_, _, _) => Image.asset(
        'assets/cinema/projector.jpg',
        fit: BoxFit.cover,
        alignment: Alignment.center,
        excludeFromSemantics: true,
      ),
    );
  }
  final artwork = _posters[movie.title];
  const tints = [
    Color(0xfff0ae7a),
    Color(0xff8fc9dd),
    Color(0xffe3a1b9),
    Color(0xff9acda5),
  ];
  return Image.asset(
    'assets/cinema/${artwork ?? 'projector'}.jpg',
    fit: BoxFit.cover,
    alignment: Alignment.center,
    color: artwork == null ? tints[movie.rank % tints.length] : null,
    colorBlendMode: BlendMode.color,
    excludeFromSemantics: true,
  );
}

class _CinemaPage extends StatelessWidget {
  const _CinemaPage({
    required this.children,
    this.backgroundColor = _paper,
    this.width = 840,
  });
  final List<Widget> children;
  final Color backgroundColor;
  final double width;

  @override
  Widget build(BuildContext context) => ColoredBox(
    color: backgroundColor,
    child: SingleChildScrollView(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 18),
      child: Center(
        child: ConstrainedBox(
          constraints: BoxConstraints(maxWidth: width),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: children,
          ),
        ),
      ),
    ),
  );
}

class _CinemaHeading extends StatelessWidget {
  const _CinemaHeading(this.title, {this.dark = false});
  final String title;
  final bool dark;

  @override
  Widget build(BuildContext context) => Semantics(
    header: true,
    child: Text(
      title,
      style: TextStyle(
        color: dark ? Colors.white : _theater,
        fontSize: 25,
        height: 1.25,
        fontWeight: FontWeight.w800,
      ),
    ),
  );
}

typedef _MovieTileMetrics = ({
  double thumbWidth,
  double title,
  double runtime,
  double audience,
  double nextShow,
});

class _MovieTile extends StatelessWidget {
  const _MovieTile({
    required this.movie,
    required this.layout,
    required this.metrics,
    required this.onTap,
    this.nextShow,
  });
  final Movie movie;
  final CinemaLayout layout;
  final _MovieTileMetrics metrics;
  final VoidCallback onTap;
  final String? nextShow;

  static const _inset = 12.0;
  static const _chevron = 28.0;
  static const _titleStyle = TextStyle(
    color: Colors.white,
    fontSize: 20,
    height: 1.25,
    fontWeight: FontWeight.w700,
  );
  static const _showStyle = TextStyle(
    color: _gold,
    fontSize: 17,
    fontWeight: FontWeight.w700,
  );
  static const _runtimeStyle = TextStyle(color: _gold, fontSize: 16);
  static const _audienceStyle = TextStyle(color: _dim, fontSize: 14);

  static String _runtimeText(Movie movie, CinemaLayout layout) {
    final runtime =
        '${movie.runtimeEstimated ? '약 ' : ''}${movie.runtimeMinutes}분';
    return layout == CinemaLayout.hallBoard
        ? runtime
        : '${movie.hall ?? movie.rank}관 · $runtime';
  }

  static String _audienceText(Movie movie) =>
      '누적 관객 ${(movie.audience / 10000).toStringAsFixed(0)}만 명';

  /// 가장 긴 문구가 차지하는 실제 줄 수를 기준으로 모든 카드의 정보 위치를 맞춘다.
  static _MovieTileMetrics measure(
    BuildContext context,
    List<Movie> movies,
    CinemaLayout layout,
    double cardWidth,
  ) {
    var width = cardWidth - 2 * _inset;
    final thumbWidth = (width * .22).clamp(48.0, 96.0).toDouble();
    if (layout != CinemaLayout.posterWall) {
      width -= thumbWidth + _inset;
    }
    if (layout == CinemaLayout.filmList) width -= _chevron + _inset;
    final base = Theme.of(context).textTheme.bodyMedium!;
    final painter = TextPainter(
      textDirection: Directionality.of(context),
      textScaler: MediaQuery.textScalerOf(context),
      locale: Localizations.maybeLocaleOf(context),
    );
    double tallest(Iterable<String> labels, TextStyle style) {
      var height = 0.0;
      for (final label in labels) {
        painter.text = TextSpan(text: label, style: base.merge(style));
        painter.layout(maxWidth: width.clamp(1.0, double.infinity));
        if (painter.height > height) height = painter.height;
      }
      return height;
    }

    final metrics = (
      thumbWidth: thumbWidth,
      title: tallest(movies.map((movie) => movie.title), _titleStyle),
      runtime: tallest(
        movies.map((movie) => _runtimeText(movie, layout)),
        _runtimeStyle,
      ),
      audience: tallest(
        movies.where((movie) => movie.audience > 0).map(_audienceText),
        _audienceStyle,
      ),
      nextShow: layout == CinemaLayout.hallBoard
          ? tallest(['다음 회차 00:00', '예매 마감'], _showStyle)
          : 0.0,
    );
    painter.dispose();
    return metrics;
  }

  @override
  Widget build(BuildContext context) {
    final board = layout == CinemaLayout.hallBoard;
    final poster = Stack(
      fit: StackFit.passthrough,
      children: [
        _poster(movie),
        Positioned(
          top: 4,
          left: 4,
          child: DecoratedBox(
            decoration: BoxDecoration(
              color: const Color(0xe61b181a),
              borderRadius: BorderRadius.circular(8),
              border: Border.all(color: _line),
            ),
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 5, vertical: 2),
              child: Text(
                '${movie.rank}',
                semanticsLabel: '${movie.rank}위',
                style: const TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.w800,
                  color: Colors.white,
                ),
              ),
            ),
          ),
        ),
      ],
    );
    Widget textLine(String value, TextStyle style, double height) =>
        ConstrainedBox(
          constraints: BoxConstraints(minHeight: height),
          child: Text(
            value,
            style: Theme.of(context).textTheme.bodyMedium!.merge(style),
          ),
        );
    final details = Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        textLine(movie.title, _titleStyle, metrics.title),
        const SizedBox(height: 6),
        if (board)
          textLine(
            nextShow == null ? '예매 마감' : '다음 회차 $nextShow',
            _showStyle,
            metrics.nextShow,
          ),
        textLine(
          _runtimeText(movie, layout),
          board ? _runtimeStyle.copyWith(color: _dim) : _runtimeStyle,
          metrics.runtime,
        ),
        if (movie.audience > 0)
          textLine(_audienceText(movie), _audienceStyle, metrics.audience)
        else if (metrics.audience > 0)
          SizedBox(height: metrics.audience),
      ],
    );
    final width = metrics.thumbWidth;
    return Material(
      color: board ? Colors.transparent : _card,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(board ? 0 : 16),
        side: board
            ? BorderSide.none
            : const BorderSide(color: _line, width: 1.2),
      ),
      clipBehavior: Clip.antiAlias,
      child: Semantics(
        button: true,
        child: InkWell(
          onTap: onTap,
          child: layout == CinemaLayout.posterWall
              ? Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    poster,
                    Padding(
                      padding: const EdgeInsets.all(_inset),
                      child: details,
                    ),
                  ],
                )
              : Padding(
                  padding: const EdgeInsets.all(_inset),
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      ClipRRect(
                        borderRadius: BorderRadius.circular(8),
                        child: SizedBox(width: width, child: poster),
                      ),
                      const SizedBox(width: _inset),
                      Expanded(child: details),
                      if (!board)
                        const Padding(
                          padding: EdgeInsets.only(left: _inset),
                          child: _CinemaDot(
                            Icons.arrow_forward_rounded,
                            size: _chevron,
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

/// 한 관에서 여러 영화를 틀면 같은 관 표제 아래 실제 작품과 다음 회차를 함께 보여 준다.
class _HallPanel extends StatelessWidget {
  const _HallPanel({
    required this.hall,
    required this.movies,
    required this.metrics,
    required this.now,
    required this.onPick,
  });
  final int hall;
  final List<Movie> movies;
  final _MovieTileMetrics metrics;
  final DateTime now;
  final ValueChanged<Movie> onPick;

  String? _nextShow(Movie movie) {
    final times = [
      for (final show in movie.screenings)
        if (movie.canBook(show, now)) show.time,
    ]..sort();
    return times.firstOrNull;
  }

  @override
  Widget build(BuildContext context) => Container(
    decoration: BoxDecoration(
      color: _card,
      borderRadius: BorderRadius.circular(16),
      border: Border.all(color: _line, width: 1.2),
    ),
    clipBehavior: Clip.antiAlias,
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        ColoredBox(
          color: _wine,
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
            child: Row(
              children: [
                const _CinemaDot(
                  Icons.theaters_outlined,
                  size: 24,
                  color: Color(0xffa94a5a),
                  iconColor: _gold,
                ),
                const SizedBox(width: 8),
                Semantics(
                  header: true,
                  child: Text(
                    '$hall관',
                    style: const TextStyle(
                      color: Colors.white,
                      fontSize: 19,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
        for (final movie in movies)
          _MovieTile(
            movie: movie,
            layout: CinemaLayout.hallBoard,
            metrics: metrics,
            nextShow: _nextShow(movie),
            onTap: () => onPick(movie),
          ),
      ],
    ),
  );
}

class _ScreeningHeader extends StatelessWidget {
  const _ScreeningHeader({required this.movie, required this.detail});
  final Movie movie;
  final String detail;

  @override
  Widget build(BuildContext context) => DecoratedBox(
    decoration: BoxDecoration(
      color: _card,
      borderRadius: BorderRadius.circular(16),
      border: Border.all(color: _line, width: 1.2),
    ),
    child: Padding(
      padding: const EdgeInsets.all(12),
      child: Row(
        children: [
          ClipRRect(
            borderRadius: BorderRadius.circular(8),
            child: SizedBox(width: 54, child: _poster(movie)),
          ),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  movie.title,
                  style: const TextStyle(
                    color: Colors.white,
                    fontSize: 23,
                    fontWeight: FontWeight.w800,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  detail,
                  style: const TextStyle(
                    color: _gold,
                    fontSize: 16,
                    height: 1.3,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    ),
  );
}

class _ShowtimeTile extends StatelessWidget {
  const _ShowtimeTile({
    required this.show,
    required this.freeSeats,
    required this.onTap,
    required this.horizontal,
  });
  final CinemaScreening show;
  final int freeSeats;
  final VoidCallback? onTap;
  final bool horizontal;

  @override
  Widget build(BuildContext context) {
    const small = TextStyle(color: ToneColors.mutedInk, fontSize: 15);
    final clock = Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          show.time,
          style: TextStyle(
            color: onTap == null ? ToneColors.mutedInk : _wine,
            fontSize: 28,
            height: 1.1,
            fontWeight: FontWeight.w800,
          ),
        ),
        const SizedBox(height: 4),
        Text(showTimeText(show.time), style: small),
        Text('${show.endLabel} 종료', style: small),
      ],
    );
    final fare = Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          '${show.priceType} 요금',
          style: const TextStyle(
            fontSize: 16,
            fontWeight: FontWeight.w700,
            color: ToneColors.ink,
          ),
        ),
        Text(
          '성인 ${won(show.adultPrice)}',
          style: const TextStyle(fontSize: 16, color: ToneColors.ink),
        ),
        const SizedBox(height: 4),
        Text(
          onTap == null ? '예매 마감' : '잔여 $freeSeats석',
          style: TextStyle(
            color: onTap == null ? ToneColors.mutedInk : _wine,
            fontSize: 16,
            fontWeight: FontWeight.w700,
          ),
        ),
      ],
    );
    return Material(
      color: onTap == null ? const Color(0xFFEDEDED) : _ivory,
      shape: RoundedRectangleBorder(
        side: BorderSide(
          color: onTap == null
              ? const Color(0xffe0d8ce)
              : _cinemaTone(context).border,
          width: 1.2,
        ),
        borderRadius: BorderRadius.circular(14),
      ),
      clipBehavior: Clip.antiAlias,
      child: Semantics(
        button: true,
        enabled: onTap != null,
        child: InkWell(
          onTap: onTap,
          child: Padding(
            padding: const EdgeInsets.all(12),
            child: LayoutBuilder(
              builder: (context, box) {
                if (horizontal &&
                    box.maxWidth >=
                        MediaQuery.textScalerOf(context).scale(210)) {
                  return Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Expanded(child: clock),
                      const SizedBox(width: 12),
                      Expanded(child: fare),
                    ],
                  );
                }
                return Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    clock,
                    Divider(
                      height: 18,
                      color: _cinemaTone(context).border.withValues(alpha: .6),
                    ),
                    fare,
                  ],
                );
              },
            ),
          ),
        ),
      ),
    );
  }
}

/// 카드 너비에 맞춰 열 수를 정하고 긴 제목과 확대 글씨에 맞춰 높이를 늘린다.
class _CinemaGrid extends StatelessWidget {
  const _CinemaGrid({
    required this.buildCards,
    required this.minWidth,
    required this.maxColumns,
  });
  final List<Widget> Function(double cardWidth) buildCards;
  final double minWidth;
  final int maxColumns;

  @override
  Widget build(BuildContext context) => LayoutBuilder(
    builder: (context, box) {
      const gap = 12.0;
      final min = MediaQuery.textScalerOf(context).scale(minWidth);
      final count = ((box.maxWidth + gap) / (min + gap)).floor().clamp(
        1,
        maxColumns,
      );
      final width = (box.maxWidth - gap * (count - 1)) / count;
      return KioskCardGrid(
        columns: count,
        gap: gap,
        children: buildCards(width),
      );
    },
  );
}

class _TicketSummary extends StatelessWidget {
  const _TicketSummary({
    required this.booking,
    required this.date,
    required this.hall,
    this.ticketNumber,
    this.paidWith,
  });
  final CinemaBooking booking;
  final String date;
  final String hall;
  final String? ticketNumber;
  final _CinemaTender? paidWith;

  @override
  Widget build(BuildContext context) {
    Widget line(String label, String value) => Padding(
      padding: const EdgeInsets.symmetric(vertical: 4),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SizedBox(
            width: MediaQuery.textScalerOf(context).scale(58),
            child: Text(
              label,
              style: const TextStyle(fontSize: 16, color: ToneColors.mutedInk),
            ),
          ),
          Expanded(
            child: Text(
              value,
              style: const TextStyle(
                fontSize: 18,
                fontWeight: FontWeight.w700,
                color: ToneColors.ink,
              ),
            ),
          ),
        ],
      ),
    );
    return Container(
      decoration: BoxDecoration(
        color: _ivory,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: _cinemaTone(context).border, width: 1.2),
      ),
      clipBehavior: Clip.antiAlias,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          ColoredBox(
            color: _wine,
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 9),
              child: Row(
                children: [
                  Expanded(
                    child: Text(
                      ticketNumber != null ? '입장권 (연습)' : '예매 내역 확인',
                      style: const TextStyle(
                        color: Colors.white,
                        fontSize: 17,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ),
                  const Icon(
                    Icons.confirmation_number_outlined,
                    size: 20,
                    color: _gold,
                  ),
                ],
              ),
            ),
          ),
          Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                _CinemaHeading(booking.movie!.title),
                const SizedBox(height: 12),
                line(
                  '상영',
                  '$date  ${booking.time} ~ ${booking.screening!.endLabel}',
                ),
                line('상영관', '$hall · 2D'),
                line('좌석', booking.seats.join(', ')),
                line('인원', booking.peopleText),
                line('요금', '${booking.screening!.priceType} 요금'),
              ],
            ),
          ),
          const _TicketPerforation(),
          Padding(
            padding: const EdgeInsets.all(16),
            child: Wrap(
              alignment: WrapAlignment.spaceBetween,
              crossAxisAlignment: WrapCrossAlignment.center,
              spacing: 12,
              runSpacing: 4,
              children: [
                Text(
                  paidWith?.receiptLabel ?? '결제 금액',
                  style: const TextStyle(fontSize: 17, color: ToneColors.ink),
                ),
                Text(
                  won(booking.totalPrice),
                  style: const TextStyle(
                    color: _wine,
                    fontSize: 25,
                    fontWeight: FontWeight.w800,
                  ),
                ),
              ],
            ),
          ),
          if (ticketNumber case final number?) ...[
            const _TicketPerforation(),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
              child: Row(
                children: [
                  QrImageView(
                    data: number,
                    size: 72,
                    semanticsLabel: '연습용 입장권 QR 코드',
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Text(
                          '발권 번호',
                          style: TextStyle(
                            fontSize: 15,
                            color: ToneColors.mutedInk,
                          ),
                        ),
                        Text(
                          number,
                          style: const TextStyle(
                            fontSize: 17,
                            fontWeight: FontWeight.w700,
                            color: ToneColors.ink,
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ],
        ],
      ),
    );
  }
}

class _TicketPerforation extends StatelessWidget {
  const _TicketPerforation();
  @override
  Widget build(BuildContext context) => LayoutBuilder(
    builder: (_, box) => Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: List.generate(
        (box.maxWidth / 10).floor(),
        (_) => const SizedBox(
          width: 5,
          height: 1,
          child: ColoredBox(color: Color(0xffd6c3bd)),
        ),
      ),
    ),
  );
}

/// 스크린의 밝은 가장자리와 통로를 기준으로 좌석 방향을 읽는다.
class _AuditoriumScreen extends StatelessWidget {
  const _AuditoriumScreen();

  @override
  Widget build(BuildContext context) => FractionallySizedBox(
    widthFactor: .82,
    child: Container(
      padding: const EdgeInsets.fromLTRB(6, 6, 6, 12),
      alignment: Alignment.center,
      decoration: const BoxDecoration(
        border: Border(top: BorderSide(color: _gold, width: 3)),
        gradient: LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [Color(0xff4a4036), _theater],
        ),
      ),
      child: const Text(
        '스크린',
        style: TextStyle(color: _gold, fontSize: 15, letterSpacing: 3),
      ),
    ),
  );
}

class _SeatButton extends StatelessWidget {
  const _SeatButton({
    required this.name,
    required this.number,
    required this.sold,
    required this.selected,
    required this.onTap,
  });
  static const available = Color(0xFFEFEFEF);
  static const occupied = Color(0xff3f3d45);
  final String name;
  final int number;
  final bool sold;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final color = sold
        ? occupied
        : selected
        ? _gold
        : available;
    return Semantics(
      label: '$name 자리${sold ? ', 팔린 자리' : ''}',
      selected: selected,
      enabled: !sold,
      button: true,
      onTap: sold ? null : onTap,
      excludeSemantics: true,
      child: InkWell(
        onTap: sold ? null : onTap,
        child: Container(
          height: 30 + MediaQuery.textScalerOf(context).scale(16),
          margin: const EdgeInsets.symmetric(horizontal: 2, vertical: 3),
          alignment: Alignment.center,
          decoration: BoxDecoration(
            color: color,
            borderRadius: const BorderRadius.vertical(
              top: Radius.circular(10),
              bottom: Radius.circular(6),
            ),
            border: Border.all(
              color: sold
                  ? const Color(0xff55525a)
                  : selected
                  ? const Color(0xffc28633)
                  : const Color(0xffd8cbb8),
              width: selected ? 2.5 : 1.2,
            ),
          ),
          child: sold
              ? const Icon(Icons.close, size: 18, color: Color(0xffb7b3b8))
              : Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(
                      '$number',
                      style: TextStyle(
                        color: _theater,
                        fontSize: 15,
                        height: 1.1,
                        fontWeight: selected
                            ? FontWeight.w900
                            : FontWeight.w600,
                      ),
                    ),
                    if (selected)
                      const Icon(Icons.check, size: 14, color: _theater),
                  ],
                ),
        ),
      ),
    );
  }
}

class _SeatKey extends StatelessWidget {
  const _SeatKey(this.color, this.label, {this.mark});
  final Color color;
  final String label;
  final IconData? mark;

  @override
  Widget build(BuildContext context) => Row(
    mainAxisSize: MainAxisSize.min,
    children: [
      Container(
        width: 16,
        height: 16,
        decoration: BoxDecoration(
          color: color,
          borderRadius: BorderRadius.circular(5),
          border: Border.all(color: _line),
        ),
        child: mark == null
            ? null
            : Icon(
                mark,
                color: color == _SeatButton.occupied
                    ? const Color(0xffb7b3b8)
                    : _theater,
                size: 13,
              ),
      ),
      const SizedBox(width: 5),
      Text(label, style: const TextStyle(color: _dim, fontSize: 15)),
    ],
  );
}
