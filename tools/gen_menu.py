# 세 카페(빽다방·메가MGC커피·컴포즈커피) 메뉴 한 벌에서
# 서버 시드(CafeMenuData.java)와 앱 목업(mock_cafe_data.dart)을 함께 만든다.
# 사용: python tools/gen_menu.py src <앱(kiostep_app) 경로>
import io
import sys

SERVER, APP = sys.argv[1].rstrip('/\\'), sys.argv[2].rstrip('/\\')

# (slug, 이름, 따뜻한 값, 차가운 값, 그림, 이모지, 인기)
# 값은 2026-12-05 일반 가맹점 포장 값(카카오톡 선물하기·패스오더 메뉴판).
# 따뜻한 값·차가운 값이 둘 다 있으면 온도를 고르는 메뉴. 먹을거리는 따뜻한 값 자리에만 적는다.
BRANDS = [
    # 인기(마지막 칸)는 회사가 발표한 판매 순위가 있는 메뉴에만 붙인다.
    #   메가: 2023년 판매 1~5위(아메리카노·카페라떼·바닐라라떼·복숭아 아이스티·딸기라떼, 뉴시스 2023-12-19)
    #         와 2025년 1~11월 상위권(메가리카노·할메가커피, 스마트투데이). 복숭아 아이스티는 메뉴에 없다.
    #   빽다방: 판매 1위 아메리카노·2위 아샷추(2024-07 보도), 딥크림라떼가 아메리카노·카페라떼에 이어
    #         판매 5위(2026-11 보도).
    #   컴포즈: 2023년 1~11월 판매 1~3위 아메리카노·카페라떼·복숭아 아이스티(이데일리 2023-12-28).
    #   디저트는 판매 순위 자료가 없어 붙이지 않는다.
    # 메뉴는 메뉴 사진(카페마다 음료 30장·디저트 10장)과 하나씩 맞춘다.
    # 같은 음료의 '핫'·'아이스' 사진은 한 메뉴로 묶고 온도를 고르게 한다.
    # 이름이 사진 파일 이름과 같아야 사진 넣기 스크립트(tools/copy_menu_photos.py)가 찾는다.
    ('paik', '빽다방', [
        ('커피', False, [
            ('americano', '아메리카노', 1700, 2000, 'americano', '☕', True),
            ('wonjo', '원조커피', 2500, 2500, 'latte', '☕', False),
            ('latte', '카페라떼', 3200, 3200, 'latte', '🥛', True),
            ('vanilla', '아이스 바닐라라떼', None, 3700, 'vanilla', '🍦', False),
            ('yeonyu', '달달연유라떼', 3700, 3700, 'latte', '🥛', False),
            ('hazel', '헤이즐넛라떼', 3700, 3700, 'vanilla', '🌰', False),
            ('caramel', '카라멜마키아또', 3700, 3700, 'vanilla', '🍮', False),
            ('deepcream', '시그니처 딥크림라떼', None, 3800, 'latte', '🥛', True),
            ('banana-latte', '바나나 카페라떼', None, 4100, 'latte', '🍌', False),
            ('coldbrew', '콜드브루', None, 4000, 'americano', '☕', False),
            ('coldbrew-latte', '콜드브루라떼', None, 4500, 'latte', '🥛', False),
            ('ashot', '아샷추', None, 3400, 'ade', '🍑', True),
            ('ashot-mango', '아샷망추', None, 4400, 'ade', '🥭', False),
            ('big-americano', '빽사이즈 아메리카노', None, 3300, 'americano', '☕', False),
            ('big-wonjo', '빽사이즈 원조커피', None, 3500, 'latte', '☕', False),
        ]),
        ('음료', False, [
            ('misu', '미숫가루', None, 3000, 'vanilla', '🌾', False),
            ('choco', '초코라떼', 3500, 3500, 'choco', '🍫', False),
            ('malcha', '말차라떼', 3800, 3800, 'green', '🍵', False),
            ('milktea', '밀크티', 3500, 3500, 'latte', '🧋', False),
            ('strawberry', '딸기라떼', None, 3800, 'strawberry', '🍓', False),
            ('goguma', '고구마라떼', 3800, 3800, 'vanilla', '🍠', False),
        ]),
        ('에이드/아이스티', False, [
            ('icetea', '복숭아 아이스티', None, 2800, 'ade', '🍑', False),
            ('lemonade', '레모네이드', None, 4000, 'ade', '🍋', False),
            ('grapefruit', '자몽에이드', None, 4000, 'ade', '🍊', False),
            ('grape', '청포도에이드', None, 4000, 'ade', '🍇', False),
        ]),
        ('빽스치노', False, [
            ('ccino', '원조빽스치노', None, 3800, 'mocha', '🥤', False),
            ('ccino-berry', '딸기바나나빽스치노', None, 4500, 'strawberry', '🍓', False),
        ]),
        ('디저트', True, [
            ('softcream', '원조 소프트', 2500, None, None, '🍦', False),
            ('salad-bread', '사라다빵', 3500, None, 'bread', '🥪', False),
            ('tiramisu', '떠먹는 티라미수', 4300, None, 'cake', '🍰', False),
            ('cookie', '청키 초코칩 쿠키', 2000, None, 'cookie', '🍪', False),
            ('saltbread', '고메버터소금빵', 2800, None, 'bread', '🥐', False),
            ('choux', '크리미슈', 2300, None, 'bread', '🥯', False),
            ('potato', '쫀득 감자빵', 3000, None, 'bread', '🥔', False),
            ('hotdog', '빽그램 핫도그', 4300, None, 'bread', '🌭', False),
            ('baumkuchen', '초코홀릭 바움쿠헨', 2500, None, 'cake', '🍰', False),
            ('macaron', '마카롱 순우유', 2500, None, 'cookie', '🍪', False),
        ]),
    ]),
    ('mega', '메가MGC커피', [
        ('커피', False, [
            ('americano', '아메리카노', 1700, 2000, 'americano', '☕', True),
            ('megaricano', '메가리카노', None, 3300, 'americano', '☕', True),
            ('latte', '카페라떼', 2900, 2900, 'latte', '🥛', True),
            ('vanilla', '바닐라라떼', 3400, 3400, 'vanilla', '🍦', True),
            ('caramel', '카라멜마끼아또', 3700, 3700, 'vanilla', '🍮', False),
            ('mocha', '카페모카', 3900, 3900, 'mocha', '🍫', False),
            ('hazel', '헤이즐넛라떼', 3400, 3400, 'vanilla', '🌰', False),
            ('coldbrew', '콜드브루 오리지널', 3500, 3500, 'americano', '☕', False),
            ('coldbrew-latte', '콜드브루 라떼', 4000, 4000, 'latte', '🥛', False),
            ('cube', '큐브라떼', None, 4200, 'latte', '🧊', False),
            ('halmega', '할메가커피', None, 2300, 'latte', '☕', True),
            ('halmega-misu', '할메가미숫커피', None, 3100, 'latte', '🌾', False),
            ('big-latte', '왕메가카페라떼', None, 4400, 'latte', '🥛', False),
        ]),
        ('음료', False, [
            ('icechoco', '아이스초코', None, 3500, 'choco', '🍫', False),
            ('greentea', '녹차라떼', 3500, 3500, 'green', '🍵', False),
            ('milktea', '로얄밀크티라떼', 3700, 3700, 'latte', '🧋', False),
            ('toffee', '토피넛라떼', 3800, 3800, 'vanilla', '🌰', False),
            ('strawberry', '딸기라떼', None, 3700, 'strawberry', '🍓', True),
            ('choco-malcha', '초코젤라또 말차라떼', None, 4400, 'green', '🍵', False),
        ]),
        ('스무디&프라페', False, [
            ('pong-berry', '딸기퐁크러쉬', None, 3900, 'strawberry', '🍓', False),
            ('cookie-frappe', '쿠키프라페', None, 3900, 'choco', '🍪', False),
            ('choco-frappe', '리얼초코프라페', None, 3900, 'choco', '🍫', False),
            ('yogurt', '딸기요거트스무디', None, 3900, 'strawberry', '🍓', False),
        ]),
        ('에이드&티', False, [
            ('lemonade', '레몬에이드', None, 3500, 'ade', '🍋', False),
            ('grapefruit', '자몽에이드', None, 3500, 'ade', '🍊', False),
            ('megaade', '메가에이드', None, 3900, 'ade', '🍹', False),
            ('icetea', '왕메가아이스티', None, 3900, 'ade', '🍑', False),
        ]),
        ('디저트', True, [
            ('cheesecake', '치즈 케익', 3500, None, 'cake', '🍰', False),
            ('chococake', '초코무스 케익', 3500, None, 'cake', '🍰', False),
            ('tiramisu', '티라미수 케익', 3500, None, 'cake', '🍰', False),
            ('honeybread', '허니브레드', 4500, None, 'bread', '🍞', False),
            ('croffle', '플레인크로플', 2500, None, 'bread', '🧇', False),
            ('choco-croffle', '초코젤라또크로플', 3500, None, 'bread', '🧇', False),
            ('macadamia', '마카다미아 쿠키', 2000, None, 'cookie', '🍪', False),
            ('cookie', '초콜릿칩 쿠키', 2000, None, 'cookie', '🍪', False),
            ('saltbread', '버터버터소금빵', 3200, None, 'bread', '🥐', False),
            ('macaron', '메가초코 마카롱', 2100, None, 'cookie', '🍪', False),
        ]),
    ]),
    ('compose', '컴포즈커피', [
        ('커피', False, [
            ('americano', '아메리카노', 1500, 1800, 'americano', '☕', True),
            ('big-americano', '빅포즈 아메리카노', None, 3000, 'americano', '☕', False),
            ('latte', '카페라떼', 2900, 2900, 'latte', '🥛', True),
            ('vanilla', '바닐라라떼', 3300, 3300, 'vanilla', '🍦', False),
            ('hazel', '헤이즐넛라떼', 3300, 3300, 'vanilla', '🌰', False),
            ('dolce', '돌체라떼', 3800, 3800, 'latte', '🥛', False),
            ('caramel', '캬라멜마끼아또', 3300, 3300, 'vanilla', '🍮', False),
            ('mocha', '카페모카', 3500, 3500, 'mocha', '🍫', False),
            ('dalgona', '달고나라떼', None, 4000, 'latte', '🍯', False),
            ('ashot', '아샷추', None, 3500, 'ade', '🍑', False),
            ('honey-americano', '꿀아메리카노', 2300, 2300, 'americano', '🍯', False),
            ('mix', '컴포즈믹스커피', 2300, 2300, 'latte', '☕', False),
            ('coldbrew', '콜드브루', 3300, 3300, 'americano', '☕', False),
            ('coldbrew-latte', '콜드브루라떼', 3800, 3800, 'latte', '🥛', False),
        ]),
        ('베버리지', False, [
            ('bubble', '흑당 버블 라떼', None, 4200, 'latte', '🧋', False),
            ('greentea', '그린티라떼', 3500, 3500, 'green', '🍵', False),
            ('choco', '쿠키초코라떼', 3500, 3500, 'choco', '🍫', False),
            ('milktea', '밀크티', 3800, 3800, 'latte', '🧋', False),
            ('strawberry', '딸기라떼', None, 3800, 'strawberry', '🍓', False),
            ('goguma', '고구마라떼', 3500, 3500, 'vanilla', '🍠', False),
        ]),
        ('스무디/프라페', False, [
            ('choco-frappe', '리얼초코자바칩프라페', None, 4000, 'choco', '🍫', False),
            ('cookie-frappe', '쿠키초코프라페', None, 4000, 'choco', '🍪', False),
            ('yogurt', '딸기요거트스무디', None, 4000, 'strawberry', '🍓', False),
        ]),
        ('에이드/티', False, [
            ('lemonade', '레몬에이드', None, 3500, 'ade', '🍋', False),
            ('grapefruit', '자몽에이드', None, 3500, 'ade', '🍊', False),
            ('grape', '청포도에이드', None, 3500, 'ade', '🍇', False),
            ('icetea', '아이스티', None, 3000, 'ade', '🍑', True),
        ]),
        ('디저트', True, [
            ('cheesecake', '치즈케이크', 3500, None, 'cake', '🍰', False),
            ('dolcecake', '돌체케이크', 3500, None, 'cake', '🍰', False),
            ('tiramisu', '티라미수레이어박스', 4500, None, 'cake', '🍰', False),
            ('saltbread', '소금빵', 3300, None, 'bread', '🥐', False),
            ('macaron', '바닐라 마카롱', 1800, None, 'cookie', '🍪', False),
            ('cookie', '초코칩 블랙 화이트 쿠키', 1800, None, 'cookie', '🍪', False),
            ('chewy-cookie', '쫀득 쿠키', 4100, None, 'cookie', '🍪', False),
            ('potato', '감자빵', 3000, None, 'bread', '🥔', False),
            ('croongji', '메이플 크룽지', 1500, None, 'cookie', '🥐', False),
            ('bungeoppang', '슈크림 미니 붕어빵', 2500, None, 'bread', '🐟', False),
        ]),
    ]),
]

# ── 메뉴 그림 ─────────────────────────────────────────────
# 앱은 메뉴 사진 대신 그림을 그린다. 메뉴마다 다르게 보이도록 이름에서 색과 모양을 정한다.
# 그림 글 모양: "모양;색1;색2;표시" (앱의 cafe_menu_art.dart 참고)

# 먹을거리: (이름에 든 말, 그림)
FOOD_ART = [
    ('아이스크림', 'cone;FFF8E7;D9A45B'),
    ('소프트', 'cone;FFF8E7;D9A45B'),
    ('초코무스', 'cake;4A2A18;7A4A2E;c'),
    ('치즈', 'cake;F6E3A8;FFF4D6'),
    ('돌체케이크', 'cake;C9A27A;FFF6E6;c'),
    ('바움쿠헨', 'cake;7A4A2E;E6B85C'),
    ('붕어빵', 'bread;D9963A;FFF0C0;d'),
    ('핫도그', 'bread;D99A45;B5452F;d'),
    ('초코젤라또크로플', 'waffle;8A5A30;4A2A18'),
    ('크로플', 'waffle;E0A44E;B8792C'),
    ('티라미수', 'cake;5A3A22;F3E3C3;c'),
    ('마카롱', 'cookie;6B4226;F5E6D0;d'),
    ('쿠키', 'cookie;D29A58;4A2A18'),
    ('크룽지', 'cookie;E3A54A;C07A26'),
    ('사라다', 'bread;E6B85C;F6E7A8;d'),
    ('소세지', 'bread;D99A45;B5452F;d'),
    ('크로크무슈', 'bread;E0A040;F4D06A;d'),
    ('허니브레드', 'bread;D4902F;FFF6E0;d'),
    ('소금빵', 'bread;E6A94F;B56F27;s'),
    ('감자빵', 'bread;C9A26B;8A6A3A'),
    ('단팥', 'bread;B9722E;6A2E22'),
    ('슈', 'bread;F0C675;FFF4D6;d'),
]

# 음료: (이름에 든 말들, 위 색, 아래 색, 표시). 위에서부터 처음 맞는 것을 쓴다.
DRINK_ART = [
    (('디카페인 카페라떼',), 'A77B55', 'F4E8D8', ''),
    (('아이스초코', '더블초코'), '5A3420', '2E1A10', ''),
    (('딸기요거트',), 'FFF5F6', 'F08A9A', ''),
    (('딸기주스',), 'F26B7A', 'D93A52', ''),
    (('요거트',), 'FFFFFF', 'E3EEF2', ''),
    (('자몽허니', '허니자몽'), 'E88A5A', 'B5502A', 's'),
    (('딸기',), 'FCEBEE', 'E4566A', ''),
    (('핫초코',), '5A3420', '3A2010', 'c'),
    (('초코', '모카'), '7A4A2E', '4A2A1A', 'c'),
    (('쿠키',), '8A6A50', 'D9C7B0', 'c'),
    (('말차', '녹차', '그린티'), 'CFE0A0', '7FA83A', ''),
    (('고구마',), 'F1DFA0', 'D9A93C', ''),
    (('헤이즐넛아메리카노',), '5A3520', '3A2010', ''),
    (('토피넛', '헤이즐넛'), 'D9B58A', 'F3E6D0', ''),
    (('카라멜', '캬라멜'), 'B9783A', 'F5E3C4', 'cd'),
    (('바닐라',), 'A47247', 'F8EDCF', ''),
    (('연유', '돌체'), 'C9A27A', 'FFF6E6', ''),
    (('밀크티',), 'C9A07A', 'EBD5BC', ''),
    (('미숫', '곡물'), 'D8C3A0', 'C4A878', ''),
    (('식혜',), 'F2ECD8', 'E6DCC0', ''),
    (('아샷추', '아이스티샷'), '8A3D1C', 'D98A3A', ''),
    (('아이스티',), 'D9873A', 'B5601F', ''),
    (('자몽에이드',), 'FBD3C4', 'F07A5A', 's'),
    (('청포도',), 'E6F2B8', 'A9CC52', 's'),
    (('메가에이드',), 'BFE8F2', '4FB6D6', 's'),
    (('제로',), 'E8F4C0', 'C7E04A', ''),
    (('레몬', '레모네이드'), 'FAF2B0', 'F1D54A', 's'),
    (('당근',), 'F7B45A', 'E8792A', ''),
    (('유자',), 'F2C744', 'E8B020', 's'),
    (('캐모마일',), 'EBD98A', 'E0C860', ''),
    (('얼그레이', '블랙티'), 'A8522B', '7A3418', ''),
    (('페퍼민트',), 'BFE3C0', '8CCB95', ''),
    (('팥절미',), 'D9C3A5', 'F3E8D6', 'c'),
    (('요거트', '플레인', '쉐이크'), 'FFFDF5', 'F2E9D5', ''),
    (('콜드브루',), '2A1810', '140A05', ''),
    (('큐브',), 'A0673F', 'FFFFFF', ''),
    (('할메가', '원조'), 'B98A5E', 'E8D2B4', ''),
    (('카푸치노',), '8C5B3A', 'F4E8D8', 'c'),
    (('라떼',), '8C5B3A', 'F4E8D8', ''),
    (('디카페인',), '5E3A22', '38200F', ''),
]
BIG = ('빽사이즈', '메가리카노', '빅포즈')
BLENDED = ('프라페', '빽스치노', '퐁크러쉬', '쉐이크', '스무디')
MUG_HINTS = ('green', 'citron', 'jujube', 'ginger')


def art_for(name, hint, food, hot_only):
    """메뉴 한 가지의 그림. hint는 메뉴 표에 적어 둔 대강의 종류."""
    if food:
        for word, art in FOOD_ART:
            if word in name:
                return art
        return 'bread;E6A94F;B56F27'
    top, bottom, flags = '4A2A18', '2B170C', ''  # 아메리카노
    for words, t, b, f in DRINK_ART:
        if any(w in name for w in words):
            top, bottom, flags = t, b, f
            break
    if hint in MUG_HINTS or hot_only:
        # 따뜻한 잔: 라떼는 우유 거품을 얹는다.
        return 'mug;%s;%s;%s' % (top, bottom, ('s' if 's' in flags else '') + ('f' if '라떼' in name else ''))
    if any(w in name for w in BIG):
        flags += 'b'
    if any(w in name for w in BLENDED):
        flags += 'n' + ('' if 'c' in flags else 'c')
    return 'cup;%s;%s;%s' % (top, bottom, flags)


cats, items = [], []
for brand, brand_name, groups in BRANDS:
    for n, (cat_name, food, rows) in enumerate(groups, 1):
        cat_id = '%s-c%d' % (brand, n)
        cats.append((cat_id, brand, cat_name, n))
        for slug, name, hot, iced, art, emoji, pop in rows:
            both = hot is not None and iced is not None
            price = hot if hot is not None else iced
            extra = iced - hot if both else 0
            assert extra >= 0, name
            items.append(dict(id='%s-%s' % (brand, slug), brand=brand, cat=cat_id, name=name,
                              price=price, extra=extra,
                              art=art_for(name, art, food, iced is None), emoji=emoji, temp=both,
                              food=food, pop=pop))
assert len({i['id'] for i in items}) == len(items)
# 한 카페 안에서는 그림이 되도록 겹치지 않아야 한다(겹치는 것은 눈으로 확인하게 알려 준다).
for b in BRANDS:
    seen = {}
    for i in items:
        if i['brand'] == b[0]:
            seen.setdefault(i['art'], []).append(i['name'])
    for art, names in seen.items():
        if len(names) > 1:
            print('same art', b[0], art, names)


def jb(v):
    return 'true' if v else 'false'


def js(v):
    return 'null' if v is None else '"%s"' % v


java = ['package com.example.kiostep.cafe.config;', '',
        'import com.example.kiostep.cafe.domain.MenuCategory;',
        'import com.example.kiostep.cafe.domain.MenuItem;',
        'import java.util.List;', '',
        '/**',
        ' * F-C04 세 카페(빽다방·메가MGC커피·컴포즈커피)의 메뉴. 앱의 MockCafeData와 같은 내용이다.',
        ' * 메뉴 이름과 값은 2026년 12월 5일에 조사한 포장 값으로, 매장마다 조금씩 다를 수 있다.',
        ' * 손으로 고치지 말고 메뉴 만들기 스크립트(tools/gen_menu.py)로 서버와 앱을 함께 만든다.',
        ' */',
        'public final class CafeMenuData {', '',
        '    private CafeMenuData() {}', '',
        '    public static final List<String> BRANDS = List.of(%s);' % ', '.join(
            '"%s"' % b[0] for b in BRANDS), '',
        '    /** 카페 이름(예: mega → 메가MGC커피). 모르는 카페면 null. */',
        '    public static String brandName(String brandId) {',
        '        return switch (brandId == null ? "" : brandId) {'] + [
        '            case "%s" -> "%s";' % (x[0], x[1]) for x in BRANDS] + [
        '            default -> null;',
        '        };',
        '    }', '',
        '    public static final List<MenuCategory> CATEGORIES = List.of(']
java += [',\n'.join('            new MenuCategory("%s", "%s", "%s", %d)' % c for c in cats) + ');', '',
         '    public static final List<MenuItem> ITEMS = List.of(']
java += [',\n'.join(
    '            item("%s", "%s", "%s", "%s", %d, %d, "%s", %s, %s, %s, %s)' % (
        i['id'], i['brand'], i['cat'], i['name'], i['price'], i['extra'], i['emoji'],
        js(i['art']), jb(i['temp']), jb(i['food']), jb(i['pop'])) for i in items) + ');', '',
    '    private static MenuItem item(String id, String brandId, String categoryId, String name,',
    '                                 int price, int icedExtra, String emoji, String art,',
    '                                 boolean hasTemperature, boolean food, boolean popular) {',
    '        return MenuItem.builder()',
    '                .id(id).brandId(brandId).categoryId(categoryId).name(name)',
    '                .price(price).icedExtra(icedExtra).emoji(emoji).art(art)',
    '                .hasTemperature(hasTemperature).food(food).popular(popular)',
    '                .build();',
    '    }',
    '}', '']
io.open(SERVER + '/main/java/com/example/kiostep/cafe/config/CafeMenuData.java', 'w',
        encoding='utf-8', newline='\n').write('\n'.join(java))

dart = ["import '../cafe_models.dart';", '',
        '/// 서버 없이 카페 화면을 그리기 위한 메뉴. 서버의 CafeMenuData와 같은 내용이다.',
        '/// 세 카페(빽다방·메가MGC커피·컴포즈커피)의 메뉴 이름과 값은 2026년 12월 5일에 조사한 포장 값으로,',
        '/// 매장마다 조금씩 다를 수 있다.',
        '/// 손으로 고치지 말고 메뉴 만들기 스크립트(tools/gen_menu.py)로 서버와 앱을 함께 만든다.',
        'class MockCafeData {', '  MockCafeData._();', '',
        '  static const categories = [']
dart += ["    MenuCategory(id: '%s', brandId: '%s', name: '%s')," % c[:3] for c in cats]
dart += ['  ];', '', '  static const items = [']
for i in items:
    parts = ["id: '%s'" % i['id'], "brandId: '%s'" % i['brand'], "categoryId: '%s'" % i['cat'],
             "name: '%s'" % i['name'], 'price: %d' % i['price']]
    if i['extra']:
        parts.append('icedExtra: %d' % i['extra'])
    parts.append("emoji: '%s'" % i['emoji'])
    if i['art']:
        parts.append("art: '%s'" % i['art'])
    if not i['temp']:
        parts.append('hasTemperature: false')
    if i['food']:
        parts.append('food: true')
    if i['pop']:
        parts.append('isPopular: true')
    dart.append('    MenuItem(%s),' % ', '.join(parts))
dart += ['  ];', '',
         '  static List<MenuCategory> categoriesOf(String brandId) =>',
         '      [for (final c in categories) if (c.brandId == brandId) c];', '',
         '  static List<MenuItem> itemsOf(String brandId) =>',
         '      [for (final m in items) if (m.brandId == brandId) m];',
         '}', '']
io.open(APP + '/lib/data/mock/mock_cafe_data.dart', 'w', encoding='utf-8',
        newline='\n').write('\n'.join(dart))
print(len(cats), 'categories,', len(items), 'items')
for b in BRANDS:
    print(b[1], sum(1 for i in items if i['brand'] == b[0]))
