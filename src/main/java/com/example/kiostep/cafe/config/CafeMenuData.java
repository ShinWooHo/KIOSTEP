package com.example.kiostep.cafe.config;

import com.example.kiostep.cafe.domain.MenuCategory;
import com.example.kiostep.cafe.domain.MenuItem;
import java.util.List;

/**
 * F-C04 세 카페(빽다방·메가MGC커피·컴포즈커피)의 메뉴. 앱의 MockCafeData와 같은 내용이다.
 * 메뉴 이름과 값은 2026년 11월에 조사한 것으로, 매장마다 조금씩 다를 수 있다.
 * 손으로 고치지 말고 메뉴 만들기 스크립트(tools/gen_menu.py)로 서버와 앱을 함께 만든다.
 */
public final class CafeMenuData {

    private CafeMenuData() {}

    public static final List<String> BRANDS = List.of("paik", "mega", "compose");

    /** 카페 이름(예: mega → 메가MGC커피). 모르는 카페면 null. */
    public static String brandName(String brandId) {
        return switch (brandId == null ? "" : brandId) {
            case "paik" -> "빽다방";
            case "mega" -> "메가MGC커피";
            case "compose" -> "컴포즈커피";
            default -> null;
        };
    }

    public static final List<MenuCategory> CATEGORIES = List.of(
            new MenuCategory("paik-c1", "paik", "커피", 1),
            new MenuCategory("paik-c2", "paik", "음료", 2),
            new MenuCategory("paik-c3", "paik", "빽스치노", 3),
            new MenuCategory("paik-c4", "paik", "아이스크림/디저트", 4),
            new MenuCategory("mega-c1", "mega", "커피", 1),
            new MenuCategory("mega-c2", "mega", "디카페인", 2),
            new MenuCategory("mega-c3", "mega", "스무디&프라페", 3),
            new MenuCategory("mega-c4", "mega", "에이드&주스", 4),
            new MenuCategory("mega-c5", "mega", "티", 5),
            new MenuCategory("mega-c6", "mega", "음료", 6),
            new MenuCategory("mega-c7", "mega", "디저트", 7),
            new MenuCategory("compose-c1", "compose", "커피", 1),
            new MenuCategory("compose-c2", "compose", "디카페인", 2),
            new MenuCategory("compose-c3", "compose", "베버리지", 3),
            new MenuCategory("compose-c4", "compose", "밀크쉐이크", 4),
            new MenuCategory("compose-c5", "compose", "스무디/프라페", 5),
            new MenuCategory("compose-c6", "compose", "에이드/주스", 6),
            new MenuCategory("compose-c7", "compose", "티", 7),
            new MenuCategory("compose-c8", "compose", "디저트", 8));

    public static final List<MenuItem> ITEMS = List.of(
            item("paik-americano", "paik", "paik-c1", "아메리카노", 1700, 300, "☕", "cup;4A2A18;2B170C;", true, false, true),
            item("paik-wonjo", "paik", "paik-c1", "원조커피", 2500, 0, "☕", "cup;B98A5E;E8D2B4;", true, false, true),
            item("paik-latte", "paik", "paik-c1", "카페라떼", 3200, 0, "🥛", "cup;8C5B3A;F4E8D8;", true, false, false),
            item("paik-vanilla", "paik", "paik-c1", "바닐라라떼", 3700, 0, "🍦", "cup;A47247;F8EDCF;", true, false, false),
            item("paik-caramel", "paik", "paik-c1", "카라멜마키아또", 3700, 0, "🍮", "cup;B9783A;F5E3C4;cd", true, false, false),
            item("paik-yeonyu", "paik", "paik-c1", "달달연유라떼", 3700, 0, "🥛", "cup;C9A27A;FFF6E6;", true, false, false),
            item("paik-hazel", "paik", "paik-c1", "헤이즐넛아메리카노", 2200, 300, "🌰", "cup;5A3520;3A2010;", true, false, false),
            item("paik-ashot", "paik", "paik-c1", "아이스티샷추가(아샷추)", 3400, 0, "🍑", "cup;8A3D1C;D98A3A;", false, false, false),
            item("paik-big-americano", "paik", "paik-c1", "빽사이즈 아메리카노(ICED)", 3300, 0, "☕", "cup;4A2A18;2B170C;b", false, false, true),
            item("paik-big-wonjo", "paik", "paik-c1", "빽사이즈 원조커피(ICED)", 3500, 0, "☕", "cup;B98A5E;E8D2B4;b", false, false, false),
            item("paik-misu", "paik", "paik-c2", "미숫가루", 3000, 0, "🌾", "cup;D8C3A0;C4A878;", false, false, false),
            item("paik-choco", "paik", "paik-c2", "초코라떼", 3500, 0, "🍫", "cup;7A4A2E;4A2A1A;c", true, false, false),
            item("paik-malcha", "paik", "paik-c2", "말차라떼", 3800, 0, "🍵", "mug;CFE0A0;7FA83A;f", true, false, false),
            item("paik-goguma", "paik", "paik-c2", "고구마라떼", 3800, 0, "🍠", "cup;F1DFA0;D9A93C;", true, false, false),
            item("paik-toffee", "paik", "paik-c2", "토피넛라떼", 3500, 0, "🌰", "cup;D9B58A;F3E6D0;", true, false, false),
            item("paik-strawberry", "paik", "paik-c2", "딸기라떼(ICED)", 3800, 0, "🍓", "cup;FCEBEE;E4566A;", false, false, false),
            item("paik-milktea", "paik", "paik-c2", "밀크티", 3500, 0, "🧋", "cup;C9A07A;EBD5BC;", true, false, false),
            item("paik-icetea", "paik", "paik-c2", "복숭아 아이스티", 2800, 0, "🍑", "cup;D9873A;B5601F;", false, false, false),
            item("paik-sikhye", "paik", "paik-c2", "식혜(ICED)", 2700, 0, "🍚", "cup;F2ECD8;E6DCC0;", false, false, false),
            item("paik-lemonade", "paik", "paik-c2", "레모네이드(ICED)", 4000, 0, "🍋", "cup;FAF2B0;F1D54A;s", false, false, false),
            item("paik-yuja", "paik", "paik-c2", "유자티", 3500, 0, "🍋", "mug;F2C744;E8B020;s", true, false, false),
            item("paik-mint", "paik", "paik-c2", "페퍼민트티", 2500, 0, "🌿", "mug;BFE3C0;8CCB95;", true, false, false),
            item("paik-ccino", "paik", "paik-c3", "원조빽스치노(BASIC)", 3300, 0, "🥤", "cup;B98A5E;E8D2B4;nc", false, false, true),
            item("paik-ccino-choco", "paik", "paik-c3", "초코바나나빽스치노(BASIC)", 4000, 0, "🍌", "cup;7A4A2E;4A2A1A;cn", false, false, false),
            item("paik-ccino-berry", "paik", "paik-c3", "딸기바나나빽스치노(BASIC)", 4000, 0, "🍓", "cup;FCEBEE;E4566A;nc", false, false, false),
            item("paik-ccino-cookie", "paik", "paik-c3", "쿠키크런치빽스치노(BASIC)", 3800, 0, "🍪", "cup;8A6A50;D9C7B0;cn", false, false, false),
            item("paik-softcream", "paik", "paik-c4", "소프트 아이스크림", 2000, 0, "🍦", "cone;FFF8E7;D9A45B", false, true, false),
            item("paik-salad-bread", "paik", "paik-c4", "사라다빵", 3500, 0, "🥪", "bread;E6B85C;F6E7A8;d", false, true, true),
            item("paik-sausage-bread", "paik", "paik-c4", "소세지빵", 3700, 0, "🌭", "bread;D99A45;B5452F;d", false, true, false),
            item("paik-choux", "paik", "paik-c4", "크리미슈", 2300, 0, "🥯", "bread;F0C675;FFF4D6;d", false, true, false),
            item("paik-redbean", "paik", "paik-c4", "크리미단팥빵", 2300, 0, "🥯", "bread;B9722E;6A2E22", false, true, false),
            item("paik-potato", "paik", "paik-c4", "쫀득 감자빵", 3000, 0, "🥔", "bread;C9A26B;8A6A3A", false, true, false),
            item("paik-saltbread", "paik", "paik-c4", "고메버터소금빵", 3000, 0, "🥐", "bread;E6A94F;B56F27;s", false, true, false),
            item("paik-cookie", "paik", "paik-c4", "청키 초코칩 쿠키", 2200, 0, "🍪", "cookie;D29A58;4A2A18", false, true, false),
            item("mega-americano", "mega", "mega-c1", "아메리카노", 1700, 300, "☕", "cup;4A2A18;2B170C;", true, false, true),
            item("mega-megaricano", "mega", "mega-c1", "메가리카노", 3300, 0, "☕", "cup;4A2A18;2B170C;b", false, false, true),
            item("mega-latte", "mega", "mega-c1", "카페라떼", 2900, 0, "🥛", "cup;8C5B3A;F4E8D8;", true, false, false),
            item("mega-vanilla", "mega", "mega-c1", "바닐라라떼", 3400, 0, "🍦", "cup;A47247;F8EDCF;", true, false, false),
            item("mega-caramel", "mega", "mega-c1", "카라멜마끼아또", 3700, 0, "🍮", "cup;B9783A;F5E3C4;cd", true, false, false),
            item("mega-mocha", "mega", "mega-c1", "카페모카", 3900, 0, "🍫", "cup;7A4A2E;4A2A1A;c", true, false, false),
            item("mega-cube", "mega", "mega-c1", "큐브라떼", 4200, 0, "🧊", "cup;A0673F;FFFFFF;", false, false, true),
            item("mega-halmega", "mega", "mega-c1", "할메가커피", 2300, 0, "☕", "cup;B98A5E;E8D2B4;", false, false, true),
            item("mega-coldbrew", "mega", "mega-c1", "콜드브루오리지널", 3500, 0, "☕", "cup;2A1810;140A05;", true, false, false),
            item("mega-decaf", "mega", "mega-c2", "디카페인 아메리카노", 2500, 500, "🌙", "cup;5E3A22;38200F;", true, false, false),
            item("mega-decaf-latte", "mega", "mega-c2", "디카페인 카페라떼", 3900, 0, "🌙", "cup;A77B55;F4E8D8;", true, false, false),
            item("mega-decaf-mega", "mega", "mega-c2", "디카페인 메가리카노", 4500, 0, "🌙", "cup;5E3A22;38200F;b", false, false, false),
            item("mega-pong", "mega", "mega-c3", "플레인퐁크러쉬", 3900, 0, "🥤", "cup;FFFDF5;F2E9D5;nc", false, false, true),
            item("mega-pong-berry", "mega", "mega-c3", "딸기퐁크러쉬", 3900, 0, "🍓", "cup;FCEBEE;E4566A;nc", false, false, false),
            item("mega-cookie-frappe", "mega", "mega-c3", "쿠키프라페", 3900, 0, "🍪", "cup;8A6A50;D9C7B0;cn", false, false, false),
            item("mega-yogurt", "mega", "mega-c3", "딸기요거트스무디", 3900, 0, "🍓", "cup;FFF5F6;F08A9A;nc", false, false, false),
            item("mega-megaade", "mega", "mega-c4", "메가에이드", 3900, 0, "🍹", "cup;BFE8F2;4FB6D6;s", false, false, false),
            item("mega-lemonade", "mega", "mega-c4", "레몬에이드", 3500, 0, "🍋", "cup;FAF2B0;F1D54A;s", false, false, false),
            item("mega-zero", "mega", "mega-c4", "제로 부스트 에이드", 3000, 0, "⚡", "cup;E8F4C0;C7E04A;", false, false, false),
            item("mega-berry-juice", "mega", "mega-c4", "딸기주스", 4000, 0, "🍓", "cup;F26B7A;D93A52;", false, false, false),
            item("mega-icetea", "mega", "mega-c5", "복숭아아이스티", 3000, 0, "🍑", "cup;D9873A;B5601F;", false, false, false),
            item("mega-yuja", "mega", "mega-c5", "유자차", 3300, 0, "🍋", "mug;F2C744;E8B020;s", true, false, false),
            item("mega-blacktea", "mega", "mega-c5", "허니자몽블랙티", 3700, 0, "🍊", "mug;E88A5A;B5502A;s", true, false, false),
            item("mega-chamomile", "mega", "mega-c5", "캐모마일", 2500, 0, "🌼", "mug;EBD98A;E0C860;", true, false, false),
            item("mega-strawberry", "mega", "mega-c6", "딸기라떼", 3700, 0, "🍓", "cup;FCEBEE;E4566A;", false, false, true),
            item("mega-toffee", "mega", "mega-c6", "토피넛라떼", 3800, 0, "🌰", "cup;D9B58A;F3E6D0;", true, false, false),
            item("mega-greentea", "mega", "mega-c6", "녹차라떼", 3500, 0, "🍵", "mug;CFE0A0;7FA83A;f", true, false, false),
            item("mega-hotchoco", "mega", "mega-c6", "핫초코", 3500, 0, "🍫", "mug;5A3420;3A2010;", false, false, false),
            item("mega-icechoco", "mega", "mega-c6", "아이스초코", 3500, 0, "🍫", "cup;5A3420;2E1A10;", false, false, false),
            item("mega-honeybread", "mega", "mega-c7", "허니브레드", 4500, 0, "🍞", "bread;D4902F;FFF6E0;d", false, true, false),
            item("mega-croque", "mega", "mega-c7", "크로크무슈", 3800, 0, "🥪", "bread;E0A040;F4D06A;d", false, true, false),
            item("mega-croffle", "mega", "mega-c7", "플레인크로플", 2500, 0, "🧇", "waffle;E0A44E;B8792C", false, true, false),
            item("mega-potato", "mega", "mega-c7", "감자빵", 3500, 0, "🥔", "bread;C9A26B;8A6A3A", false, true, false),
            item("mega-tiramisu", "mega", "mega-c7", "티라미수 케익", 3500, 0, "🍰", "cake;5A3A22;F3E3C3;c", false, true, false),
            item("mega-macaron", "mega", "mega-c7", "메가초코 마카롱", 2100, 0, "🍪", "cookie;6B4226;F5E6D0;d", false, true, false),
            item("compose-americano", "compose", "compose-c1", "아메리카노", 1500, 300, "☕", "cup;4A2A18;2B170C;", true, false, true),
            item("compose-big-americano", "compose", "compose-c1", "빅포즈 아메리카노", 3000, 0, "☕", "cup;4A2A18;2B170C;b", false, false, false),
            item("compose-latte", "compose", "compose-c1", "카페라떼", 2900, 0, "🥛", "cup;8C5B3A;F4E8D8;", true, false, true),
            item("compose-cappuccino", "compose", "compose-c1", "카푸치노", 2900, 0, "☕", "cup;8C5B3A;F4E8D8;c", true, false, false),
            item("compose-vanilla", "compose", "compose-c1", "바닐라라떼", 3300, 0, "🍦", "cup;A47247;F8EDCF;", true, false, true),
            item("compose-hazel", "compose", "compose-c1", "헤이즐넛라떼", 3300, 0, "🌰", "cup;D9B58A;F3E6D0;", true, false, false),
            item("compose-caramel", "compose", "compose-c1", "카라멜마끼아또", 3300, 0, "🍮", "cup;B9783A;F5E3C4;cd", true, false, false),
            item("compose-mocha", "compose", "compose-c1", "카페모카", 3500, 0, "🍫", "cup;7A4A2E;4A2A1A;c", true, false, false),
            item("compose-ashot", "compose", "compose-c1", "아샷추", 3500, 0, "🍑", "cup;8A3D1C;D98A3A;", false, false, true),
            item("compose-dolce", "compose", "compose-c1", "돌체라떼", 3800, 0, "🥛", "cup;C9A27A;FFF6E6;", true, false, true),
            item("compose-coldbrew", "compose", "compose-c1", "콜드브루", 3300, 0, "☕", "cup;2A1810;140A05;", true, false, false),
            item("compose-decaf", "compose", "compose-c2", "디카페인 아메리카노", 2500, 300, "🌙", "cup;5E3A22;38200F;", true, false, false),
            item("compose-decaf-latte", "compose", "compose-c2", "디카페인 카페라떼", 3900, 0, "🌙", "cup;A77B55;F4E8D8;", true, false, false),
            item("compose-grain", "compose", "compose-c3", "곡물라떼", 3300, 0, "🌾", "cup;D8C3A0;C4A878;", true, false, false),
            item("compose-goguma", "compose", "compose-c3", "고구마라떼", 3500, 0, "🍠", "cup;F1DFA0;D9A93C;", true, false, false),
            item("compose-greentea", "compose", "compose-c3", "그린티라떼", 3500, 0, "🍵", "mug;CFE0A0;7FA83A;f", true, false, false),
            item("compose-choco", "compose", "compose-c3", "더블초코라떼", 3500, 0, "🍫", "cup;5A3420;2E1A10;", true, false, false),
            item("compose-strawberry", "compose", "compose-c3", "딸기라떼", 3800, 0, "🍓", "cup;FCEBEE;E4566A;", false, false, false),
            item("compose-milktea", "compose", "compose-c3", "밀크티", 3800, 0, "🧋", "cup;C9A07A;EBD5BC;", true, false, false),
            item("compose-shake-pat", "compose", "compose-c4", "팥절미밀크쉐이크", 4500, 0, "🥤", "cup;D9C3A5;F3E8D6;cn", false, false, true),
            item("compose-shake", "compose", "compose-c4", "플레인밀크쉐이크", 4200, 0, "🥤", "cup;FFFDF5;F2E9D5;nc", false, false, false),
            item("compose-cookie-frappe", "compose", "compose-c5", "쿠키초코프라페", 4000, 0, "🍪", "cup;7A4A2E;4A2A1A;cn", false, false, false),
            item("compose-green-frappe", "compose", "compose-c5", "그린티프라페", 4000, 0, "🍵", "mug;CFE0A0;7FA83A;", false, false, false),
            item("compose-berry-smoothie", "compose", "compose-c5", "딸기스무디", 3800, 0, "🍓", "cup;FCEBEE;E4566A;nc", false, false, false),
            item("compose-yogurt", "compose", "compose-c5", "플레인요거트스무디", 4000, 0, "🥤", "cup;FFFFFF;E3EEF2;nc", false, false, false),
            item("compose-grapefruit", "compose", "compose-c6", "자몽에이드", 3500, 0, "🍊", "cup;FBD3C4;F07A5A;s", false, false, false),
            item("compose-lemonade", "compose", "compose-c6", "레몬에이드", 3500, 0, "🍋", "cup;FAF2B0;F1D54A;s", false, false, false),
            item("compose-grape", "compose", "compose-c6", "청포도에이드", 3500, 0, "🍇", "cup;E6F2B8;A9CC52;s", false, false, false),
            item("compose-carrot", "compose", "compose-c6", "오렌지당근주스", 3800, 0, "🥕", "cup;F7B45A;E8792A;", false, false, false),
            item("compose-chamomile", "compose", "compose-c7", "캐모마일", 2500, 0, "🌼", "mug;EBD98A;E0C860;", true, false, false),
            item("compose-earlgrey", "compose", "compose-c7", "얼그레이", 2500, 0, "🫖", "mug;A8522B;7A3418;", true, false, false),
            item("compose-icetea", "compose", "compose-c7", "아이스티", 3000, 0, "🍑", "cup;D9873A;B5601F;", false, false, false),
            item("compose-blacktea", "compose", "compose-c7", "자몽허니블랙티", 3800, 0, "🍊", "mug;E88A5A;B5502A;s", true, false, false),
            item("compose-yuja", "compose", "compose-c7", "유자허니과일티", 3500, 0, "🍋", "mug;F2C744;E8B020;s", true, false, false),
            item("compose-tiramisu", "compose", "compose-c8", "티라미수레이어박스", 4500, 0, "🍰", "cake;5A3A22;F3E3C3;c", false, true, false),
            item("compose-macaron", "compose", "compose-c8", "초코마카롱", 1800, 0, "🍪", "cookie;6B4226;F5E6D0;d", false, true, false),
            item("compose-croongji", "compose", "compose-c8", "메이플크룽지", 1500, 0, "🥐", "cookie;E3A54A;C07A26", false, true, false),
            item("compose-potato", "compose", "compose-c8", "감자빵", 3000, 0, "🥔", "bread;C9A26B;8A6A3A", false, true, false));

    private static MenuItem item(String id, String brandId, String categoryId, String name,
                                 int price, int icedExtra, String emoji, String art,
                                 boolean hasTemperature, boolean food, boolean popular) {
        return MenuItem.builder()
                .id(id).brandId(brandId).categoryId(categoryId).name(name)
                .price(price).icedExtra(icedExtra).emoji(emoji).art(art)
                .hasTemperature(hasTemperature).food(food).popular(popular)
                .build();
    }
}
