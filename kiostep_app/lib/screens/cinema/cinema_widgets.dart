part of 'cinema_kiosk.dart';

const _wine = Color(0xff8b2537);
const _theater = Color(0xff19191e);
const _panel = Color(0xff29292f);
const _gold = Color(0xfff4cd91);
const _dim = Color(0xffc9c5c4);
const _paper = Color(0xfffaf7f1);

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
    this.dark = false,
    this.width = 840,
  });
  final List<Widget> children;
  final bool dark;
  final double width;

  @override
  Widget build(BuildContext context) => ColoredBox(
    color: dark ? _theater : _paper,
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

class _MovieTile extends StatelessWidget {
  const _MovieTile({required this.movie, required this.onTap});
  final Movie movie;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) => Material(
    color: _panel,
    borderRadius: BorderRadius.circular(10),
    clipBehavior: Clip.antiAlias,
    child: Semantics(
      button: true,
      child: InkWell(
        onTap: onTap,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Stack(
              fit: StackFit.passthrough,
              children: [
                _poster(movie),
                Positioned(
                  top: 8,
                  left: 8,
                  child: DecoratedBox(
                    decoration: BoxDecoration(
                      color: const Color(0xe61b181a),
                      borderRadius: BorderRadius.circular(4),
                    ),
                    child: Padding(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 8,
                        vertical: 2,
                      ),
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
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(10, 10, 10, 12),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    movie.title,
                    style: const TextStyle(
                      color: Colors.white,
                      fontSize: 20,
                      height: 1.25,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    '${movie.hall ?? movie.rank}관 · ${movie.runtimeEstimated ? '약 ' : ''}${movie.runtimeMinutes}분',
                    style: const TextStyle(color: _gold, fontSize: 16),
                  ),
                  if (movie.audience > 0)
                    Text(
                      '누적 관객 ${(movie.audience / 10000).toStringAsFixed(0)}만 명',
                      style: const TextStyle(color: _dim, fontSize: 14),
                    ),
                ],
              ),
            ),
          ],
        ),
      ),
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
      color: _panel,
      borderRadius: BorderRadius.circular(10),
    ),
    child: Padding(
      padding: const EdgeInsets.all(12),
      child: Row(
        children: [
          ClipRRect(
            borderRadius: BorderRadius.circular(4),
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
  });
  final CinemaScreening show;
  final int freeSeats;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) => Material(
    color: onTap == null ? const Color(0xffeeeae6) : Colors.white,
    shape: RoundedRectangleBorder(
      side: const BorderSide(color: Color(0xffd9d2cb)),
      borderRadius: BorderRadius.circular(8),
    ),
    clipBehavior: Clip.antiAlias,
    child: Semantics(
      button: true,
      enabled: onTap != null,
      child: InkWell(
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.all(12),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                show.time,
                style: const TextStyle(
                  color: _theater,
                  fontSize: 28,
                  height: 1.1,
                  fontWeight: FontWeight.w800,
                ),
              ),
              const SizedBox(height: 4),
              Text(
                showTimeText(show.time),
                style: const TextStyle(color: Color(0xff565156), fontSize: 15),
              ),
              Text(
                '${show.endLabel} 종료',
                style: const TextStyle(color: Color(0xff565156), fontSize: 15),
              ),
              const Divider(height: 18),
              if (onTap != null) ...[
                Text(
                  '${show.priceType} 요금',
                  style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w700),
                ),
                Text(
                  '성인 ${won(show.adultPrice)}',
                  style: const TextStyle(fontSize: 16),
                ),
                const SizedBox(height: 4),
              ],
              Text(
                onTap == null ? '예매 마감' : '잔여 $freeSeats석',
                style: const TextStyle(
                  color: _wine,
                  fontSize: 16,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ],
          ),
        ),
      ),
    ),
  );
}

/// 카드 너비에 맞춰 열 수를 정하고 긴 제목과 확대 글씨에 맞춰 높이를 늘린다.
class _CinemaGrid extends StatelessWidget {
  const _CinemaGrid({
    required this.children,
    required this.minWidth,
    required this.maxColumns,
  });
  final List<Widget> children;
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
      return Wrap(
        spacing: gap,
        runSpacing: gap,
        crossAxisAlignment: WrapCrossAlignment.start,
        children: [
          for (final child in children) SizedBox(width: width, child: child),
        ],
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
  });
  final CinemaBooking booking;
  final String date;
  final String hall;
  final String? ticketNumber;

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
              style: const TextStyle(fontSize: 16, color: Color(0xff665d58)),
            ),
          ),
          Expanded(
            child: Text(
              value,
              style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w700),
            ),
          ),
        ],
      ),
    );
    return Container(
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(10),
        border: Border.all(color: const Color(0xffd8cfc6)),
      ),
      clipBehavior: Clip.antiAlias,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          ColoredBox(
            color: _wine,
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 9),
              child: Text(
                ticketNumber != null ? '입장권 (연습)' : '예매 내역 (연습)',
                style: const TextStyle(
                  color: Colors.white,
                  fontSize: 17,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ),
          ),
          Padding(
            padding: const EdgeInsets.all(18),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                _CinemaHeading(booking.movie!.title),
                const SizedBox(height: 12),
                line('상영', '$date  ${booking.time} ~ ${booking.screening!.endLabel}'),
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
                  ticketNumber != null ? '카드 결제 완료' : '결제 금액',
                  style: const TextStyle(fontSize: 17),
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
                            color: Color(0xff665d58),
                          ),
                        ),
                        Text(
                          number,
                          style: const TextStyle(
                            fontSize: 17,
                            fontWeight: FontWeight.w700,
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
          child: ColoredBox(color: Color(0xffb9afa6)),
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
        border: Border(top: BorderSide(color: Color(0xffeae3d7), width: 3)),
        gradient: LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [Color(0xff555054), _theater],
        ),
      ),
      child: const Text(
        '스크린',
        style: TextStyle(color: Colors.white, fontSize: 15, letterSpacing: 3),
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
  static const available = Color(0xfff4eee6);
  static const occupied = Color(0xff48484f);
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
              top: Radius.circular(7),
              bottom: Radius.circular(3),
            ),
            border: Border(
              bottom: BorderSide(
                color: selected
                    ? const Color(0xffc28633)
                    : const Color(0xff77757b),
                width: 3,
              ),
            ),
          ),
          child: sold
              ? const Icon(Icons.close, size: 18, color: Colors.white)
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
        width: 15,
        height: 15,
        decoration: BoxDecoration(
          color: color,
          borderRadius: BorderRadius.circular(3),
        ),
        child: mark == null
            ? null
            : Icon(
                mark,
                color: color == _SeatButton.occupied ? Colors.white : _theater,
                size: 13,
              ),
      ),
      const SizedBox(width: 5),
      Text(label, style: const TextStyle(color: _dim, fontSize: 15)),
    ],
  );
}
