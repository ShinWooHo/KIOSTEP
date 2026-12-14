package com.example.kiostep.cafe.config;

import com.example.kiostep.cafe.domain.MenuCategory;
import com.example.kiostep.cafe.domain.MenuItem;
import java.util.List;

/**
 * F-C04 세 카페(빽다방·메가MGC커피·컴포즈커피)의 메뉴. 앱의 MockCafeData와 같은 내용이다.
 * 메뉴 이름과 값은 2026년 12월 5일에 조사한 포장 값으로, 매장마다 조금씩 다를 수 있다.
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
            new MenuCategory("paik-c3", "paik", "에이드/아이스티", 3),
            new MenuCategory("paik-c4", "paik", "빽스치노", 4),
            new MenuCategory("paik-c5", "paik", "디저트", 5),
            new MenuCategory("mega-c1", "mega", "커피", 1),
            new MenuCategory("mega-c2", "mega", "음료", 2),
            new MenuCategory("mega-c3", "mega", "스무디&프라페", 3),
            new MenuCategory("mega-c4", "mega", "에이드&티", 4),
            new MenuCategory("mega-c5", "mega", "디저트", 5),
            new MenuCategory("compose-c1", "compose", "커피", 1),
            new MenuCategory("compose-c2", "compose", "베버리지", 2),
            new MenuCategory("compose-c3", "compose", "스무디/프라페", 3),
            new MenuCategory("compose-c4", "compose", "에이드/티", 4),
            new MenuCategory("compose-c5", "compose", "디저트", 5));

    public static final List<MenuItem> ITEMS = List.of(
            item("paik-americano", "paik", "paik-c1", "아메리카노", 1700, 300, "☕", "cup;4A2A18;2B170C;", true, false, true),
            item("paik-wonjo", "paik", "paik-c1", "원조커피", 2500, 0, "☕", "cup;B98A5E;E8D2B4;", true, false, false),
            item("paik-latte", "paik", "paik-c1", "카페라떼", 3200, 0, "🥛", "cup;8C5B3A;F4E8D8;", true, false, true),
            item("paik-vanilla", "paik", "paik-c1", "아이스 바닐라라떼", 3700, 0, "🍦", "cup;A47247;F8EDCF;", false, false, false),
            item("paik-yeonyu", "paik", "paik-c1", "달달연유라떼", 3700, 0, "🥛", "cup;C9A27A;FFF6E6;", true, false, false),
            item("paik-hazel", "paik", "paik-c1", "헤이즐넛라떼", 3700, 0, "🌰", "cup;D9B58A;F3E6D0;", true, false, false),
            item("paik-caramel", "paik", "paik-c1", "카라멜마키아또", 3700, 0, "🍮", "cup;B9783A;F5E3C4;cd", true, false, false),
            item("paik-deepcream", "paik", "paik-c1", "시그니처 딥크림라떼", 3800, 0, "🥛", "cup;8C5B3A;F4E8D8;", false, false, true),
            item("paik-banana-latte", "paik", "paik-c1", "바나나 카페라떼", 4100, 0, "🍌", "cup;8C5B3A;F4E8D8;", false, false, false),
            item("paik-coldbrew", "paik", "paik-c1", "콜드브루", 4000, 0, "☕", "cup;2A1810;140A05;", false, false, false),
            item("paik-coldbrew-latte", "paik", "paik-c1", "콜드브루라떼", 4500, 0, "🥛", "cup;2A1810;140A05;", false, false, false),
            item("paik-ashot", "paik", "paik-c1", "아샷추", 3400, 0, "🍑", "cup;8A3D1C;D98A3A;", false, false, true),
            item("paik-ashot-mango", "paik", "paik-c1", "아샷망추", 4400, 0, "🥭", "cup;4A2A18;2B170C;", false, false, false),
            item("paik-big-americano", "paik", "paik-c1", "빽사이즈 아메리카노", 3300, 0, "☕", "cup;4A2A18;2B170C;b", false, false, false),
            item("paik-big-wonjo", "paik", "paik-c1", "빽사이즈 원조커피", 3500, 0, "☕", "cup;B98A5E;E8D2B4;b", false, false, false),
            item("paik-misu", "paik", "paik-c2", "미숫가루", 3000, 0, "🌾", "cup;D8C3A0;C4A878;", false, false, false),
            item("paik-choco", "paik", "paik-c2", "초코라떼", 3500, 0, "🍫", "cup;7A4A2E;4A2A1A;c", true, false, false),
            item("paik-malcha", "paik", "paik-c2", "말차라떼", 3800, 0, "🍵", "mug;CFE0A0;7FA83A;f", true, false, false),
            item("paik-milktea", "paik", "paik-c2", "밀크티", 3500, 0, "🧋", "cup;C9A07A;EBD5BC;", true, false, false),
            item("paik-strawberry", "paik", "paik-c2", "딸기라떼", 3800, 0, "🍓", "cup;FCEBEE;E4566A;", false, false, false),
            item("paik-goguma", "paik", "paik-c2", "고구마라떼", 3800, 0, "🍠", "cup;F1DFA0;D9A93C;", true, false, false),
            item("paik-icetea", "paik", "paik-c3", "복숭아 아이스티", 2800, 0, "🍑", "cup;D9873A;B5601F;", false, false, false),
            item("paik-lemonade", "paik", "paik-c3", "레모네이드", 4000, 0, "🍋", "cup;FAF2B0;F1D54A;s", false, false, false),
            item("paik-grapefruit", "paik", "paik-c3", "자몽에이드", 4000, 0, "🍊", "cup;FBD3C4;F07A5A;s", false, false, false),
            item("paik-grape", "paik", "paik-c3", "청포도에이드", 4000, 0, "🍇", "cup;E6F2B8;A9CC52;s", false, false, false),
            item("paik-ccino", "paik", "paik-c4", "원조빽스치노", 3800, 0, "🥤", "cup;B98A5E;E8D2B4;nc", false, false, false),
            item("paik-ccino-berry", "paik", "paik-c4", "딸기바나나빽스치노", 4500, 0, "🍓", "cup;FCEBEE;E4566A;nc", false, false, false),
            item("paik-softcream", "paik", "paik-c5", "원조 소프트", 2500, 0, "🍦", "cone;FFF8E7;D9A45B", false, true, false),
            item("paik-salad-bread", "paik", "paik-c5", "사라다빵", 3500, 0, "🥪", "bread;E6B85C;F6E7A8;d", false, true, false),
            item("paik-tiramisu", "paik", "paik-c5", "떠먹는 티라미수", 4300, 0, "🍰", "cake;5A3A22;F3E3C3;c", false, true, false),
            item("paik-cookie", "paik", "paik-c5", "청키 초코칩 쿠키", 2000, 0, "🍪", "cookie;D29A58;4A2A18", false, true, false),
            item("paik-saltbread", "paik", "paik-c5", "고메버터소금빵", 2800, 0, "🥐", "bread;E6A94F;B56F27;s", false, true, false),
            item("paik-choux", "paik", "paik-c5", "크리미슈", 2300, 0, "🥯", "bread;F0C675;FFF4D6;d", false, true, false),
            item("paik-potato", "paik", "paik-c5", "쫀득 감자빵", 3000, 0, "🥔", "bread;C9A26B;8A6A3A", false, true, false),
            item("paik-hotdog", "paik", "paik-c5", "빽그램 핫도그", 4300, 0, "🌭", "bread;D99A45;B5452F;d", false, true, false),
            item("paik-baumkuchen", "paik", "paik-c5", "초코홀릭 바움쿠헨", 2500, 0, "🍰", "cake;7A4A2E;E6B85C", false, true, false),
            item("paik-macaron", "paik", "paik-c5", "마카롱 순우유", 2500, 0, "🍪", "cookie;6B4226;F5E6D0;d", false, true, false),
            item("mega-americano", "mega", "mega-c1", "아메리카노", 1700, 300, "☕", "cup;4A2A18;2B170C;", true, false, true),
            item("mega-megaricano", "mega", "mega-c1", "메가리카노", 3300, 0, "☕", "cup;4A2A18;2B170C;b", false, false, true),
            item("mega-latte", "mega", "mega-c1", "카페라떼", 2900, 0, "🥛", "cup;8C5B3A;F4E8D8;", true, false, true),
            item("mega-vanilla", "mega", "mega-c1", "바닐라라떼", 3400, 0, "🍦", "cup;A47247;F8EDCF;", true, false, true),
            item("mega-caramel", "mega", "mega-c1", "카라멜마끼아또", 3700, 0, "🍮", "cup;B9783A;F5E3C4;cd", true, false, false),
            item("mega-mocha", "mega", "mega-c1", "카페모카", 3900, 0, "🍫", "cup;7A4A2E;4A2A1A;c", true, false, false),
            item("mega-hazel", "mega", "mega-c1", "헤이즐넛라떼", 3400, 0, "🌰", "cup;D9B58A;F3E6D0;", true, false, false),
            item("mega-coldbrew", "mega", "mega-c1", "콜드브루 오리지널", 3500, 0, "☕", "cup;2A1810;140A05;", true, false, false),
            item("mega-coldbrew-latte", "mega", "mega-c1", "콜드브루 라떼", 4000, 0, "🥛", "cup;2A1810;140A05;", true, false, false),
            item("mega-cube", "mega", "mega-c1", "큐브라떼", 4200, 0, "🧊", "cup;A0673F;FFFFFF;", false, false, false),
            item("mega-halmega", "mega", "mega-c1", "할메가커피", 2300, 0, "☕", "cup;B98A5E;E8D2B4;", false, false, true),
            item("mega-halmega-misu", "mega", "mega-c1", "할메가미숫커피", 3100, 0, "🌾", "cup;D8C3A0;C4A878;", false, false, false),
            item("mega-big-latte", "mega", "mega-c1", "왕메가카페라떼", 4400, 0, "🥛", "cup;8C5B3A;F4E8D8;", false, false, false),
            item("mega-icechoco", "mega", "mega-c2", "아이스초코", 3500, 0, "🍫", "cup;5A3420;2E1A10;", false, false, false),
            item("mega-greentea", "mega", "mega-c2", "녹차라떼", 3500, 0, "🍵", "mug;CFE0A0;7FA83A;f", true, false, false),
            item("mega-milktea", "mega", "mega-c2", "로얄밀크티라떼", 3700, 0, "🧋", "cup;C9A07A;EBD5BC;", true, false, false),
            item("mega-toffee", "mega", "mega-c2", "토피넛라떼", 3800, 0, "🌰", "cup;D9B58A;F3E6D0;", true, false, false),
            item("mega-strawberry", "mega", "mega-c2", "딸기라떼", 3700, 0, "🍓", "cup;FCEBEE;E4566A;", false, false, true),
            item("mega-choco-malcha", "mega", "mega-c2", "초코젤라또 말차라떼", 4400, 0, "🍵", "mug;7A4A2E;4A2A1A;f", false, false, false),
            item("mega-pong-berry", "mega", "mega-c3", "딸기퐁크러쉬", 3900, 0, "🍓", "cup;FCEBEE;E4566A;nc", false, false, false),
            item("mega-cookie-frappe", "mega", "mega-c3", "쿠키프라페", 3900, 0, "🍪", "cup;8A6A50;D9C7B0;cn", false, false, false),
            item("mega-choco-frappe", "mega", "mega-c3", "리얼초코프라페", 3900, 0, "🍫", "cup;7A4A2E;4A2A1A;cn", false, false, false),
            item("mega-yogurt", "mega", "mega-c3", "딸기요거트스무디", 3900, 0, "🍓", "cup;FFF5F6;F08A9A;nc", false, false, false),
            item("mega-lemonade", "mega", "mega-c4", "레몬에이드", 3500, 0, "🍋", "cup;FAF2B0;F1D54A;s", false, false, false),
            item("mega-grapefruit", "mega", "mega-c4", "자몽에이드", 3500, 0, "🍊", "cup;FBD3C4;F07A5A;s", false, false, false),
            item("mega-megaade", "mega", "mega-c4", "메가에이드", 3900, 0, "🍹", "cup;BFE8F2;4FB6D6;s", false, false, false),
            item("mega-icetea", "mega", "mega-c4", "왕메가아이스티", 3900, 0, "🍑", "cup;D9873A;B5601F;", false, false, false),
            item("mega-cheesecake", "mega", "mega-c5", "치즈 케익", 3500, 0, "🍰", "cake;F6E3A8;FFF4D6", false, true, false),
            item("mega-chococake", "mega", "mega-c5", "초코무스 케익", 3500, 0, "🍰", "cake;4A2A18;7A4A2E;c", false, true, false),
            item("mega-tiramisu", "mega", "mega-c5", "티라미수 케익", 3500, 0, "🍰", "cake;5A3A22;F3E3C3;c", false, true, false),
            item("mega-honeybread", "mega", "mega-c5", "허니브레드", 4500, 0, "🍞", "bread;D4902F;FFF6E0;d", false, true, false),
            item("mega-croffle", "mega", "mega-c5", "플레인크로플", 2500, 0, "🧇", "waffle;E0A44E;B8792C", false, true, false),
            item("mega-choco-croffle", "mega", "mega-c5", "초코젤라또크로플", 3500, 0, "🧇", "waffle;8A5A30;4A2A18", false, true, false),
            item("mega-macadamia", "mega", "mega-c5", "마카다미아 쿠키", 2000, 0, "🍪", "cookie;D29A58;4A2A18", false, true, false),
            item("mega-cookie", "mega", "mega-c5", "초콜릿칩 쿠키", 2000, 0, "🍪", "cookie;D29A58;4A2A18", false, true, false),
            item("mega-saltbread", "mega", "mega-c5", "버터버터소금빵", 3200, 0, "🥐", "bread;E6A94F;B56F27;s", false, true, false),
            item("mega-macaron", "mega", "mega-c5", "메가초코 마카롱", 2100, 0, "🍪", "cookie;6B4226;F5E6D0;d", false, true, false),
            item("compose-americano", "compose", "compose-c1", "아메리카노", 1500, 300, "☕", "cup;4A2A18;2B170C;", true, false, true),
            item("compose-big-americano", "compose", "compose-c1", "빅포즈 아메리카노", 3000, 0, "☕", "cup;4A2A18;2B170C;b", false, false, false),
            item("compose-latte", "compose", "compose-c1", "카페라떼", 2900, 0, "🥛", "cup;8C5B3A;F4E8D8;", true, false, true),
            item("compose-vanilla", "compose", "compose-c1", "바닐라라떼", 3300, 0, "🍦", "cup;A47247;F8EDCF;", true, false, false),
            item("compose-hazel", "compose", "compose-c1", "헤이즐넛라떼", 3300, 0, "🌰", "cup;D9B58A;F3E6D0;", true, false, false),
            item("compose-dolce", "compose", "compose-c1", "돌체라떼", 3800, 0, "🥛", "cup;C9A27A;FFF6E6;", true, false, false),
            item("compose-caramel", "compose", "compose-c1", "캬라멜마끼아또", 3300, 0, "🍮", "cup;B9783A;F5E3C4;cd", true, false, false),
            item("compose-mocha", "compose", "compose-c1", "카페모카", 3500, 0, "🍫", "cup;7A4A2E;4A2A1A;c", true, false, false),
            item("compose-dalgona", "compose", "compose-c1", "달고나라떼", 4000, 0, "🍯", "cup;8C5B3A;F4E8D8;", false, false, false),
            item("compose-ashot", "compose", "compose-c1", "아샷추", 3500, 0, "🍑", "cup;8A3D1C;D98A3A;", false, false, false),
            item("compose-honey-americano", "compose", "compose-c1", "꿀아메리카노", 2300, 0, "🍯", "cup;4A2A18;2B170C;", true, false, false),
            item("compose-mix", "compose", "compose-c1", "컴포즈믹스커피", 2300, 0, "☕", "cup;4A2A18;2B170C;", true, false, false),
            item("compose-coldbrew", "compose", "compose-c1", "콜드브루", 3300, 0, "☕", "cup;2A1810;140A05;", true, false, false),
            item("compose-coldbrew-latte", "compose", "compose-c1", "콜드브루라떼", 3800, 0, "🥛", "cup;2A1810;140A05;", true, false, false),
            item("compose-bubble", "compose", "compose-c2", "흑당 버블 라떼", 4200, 0, "🧋", "cup;8C5B3A;F4E8D8;", false, false, false),
            item("compose-greentea", "compose", "compose-c2", "그린티라떼", 3500, 0, "🍵", "mug;CFE0A0;7FA83A;f", true, false, false),
            item("compose-choco", "compose", "compose-c2", "쿠키초코라떼", 3500, 0, "🍫", "cup;7A4A2E;4A2A1A;c", true, false, false),
            item("compose-milktea", "compose", "compose-c2", "밀크티", 3800, 0, "🧋", "cup;C9A07A;EBD5BC;", true, false, false),
            item("compose-strawberry", "compose", "compose-c2", "딸기라떼", 3800, 0, "🍓", "cup;FCEBEE;E4566A;", false, false, false),
            item("compose-goguma", "compose", "compose-c2", "고구마라떼", 3500, 0, "🍠", "cup;F1DFA0;D9A93C;", true, false, false),
            item("compose-choco-frappe", "compose", "compose-c3", "리얼초코자바칩프라페", 4000, 0, "🍫", "cup;7A4A2E;4A2A1A;cn", false, false, false),
            item("compose-cookie-frappe", "compose", "compose-c3", "쿠키초코프라페", 4000, 0, "🍪", "cup;7A4A2E;4A2A1A;cn", false, false, false),
            item("compose-yogurt", "compose", "compose-c3", "딸기요거트스무디", 4000, 0, "🍓", "cup;FFF5F6;F08A9A;nc", false, false, false),
            item("compose-lemonade", "compose", "compose-c4", "레몬에이드", 3500, 0, "🍋", "cup;FAF2B0;F1D54A;s", false, false, false),
            item("compose-grapefruit", "compose", "compose-c4", "자몽에이드", 3500, 0, "🍊", "cup;FBD3C4;F07A5A;s", false, false, false),
            item("compose-grape", "compose", "compose-c4", "청포도에이드", 3500, 0, "🍇", "cup;E6F2B8;A9CC52;s", false, false, false),
            item("compose-icetea", "compose", "compose-c4", "아이스티", 3000, 0, "🍑", "cup;D9873A;B5601F;", false, false, true),
            item("compose-cheesecake", "compose", "compose-c5", "치즈케이크", 3500, 0, "🍰", "cake;F6E3A8;FFF4D6", false, true, false),
            item("compose-dolcecake", "compose", "compose-c5", "돌체케이크", 3500, 0, "🍰", "cake;C9A27A;FFF6E6;c", false, true, false),
            item("compose-tiramisu", "compose", "compose-c5", "티라미수레이어박스", 4500, 0, "🍰", "cake;5A3A22;F3E3C3;c", false, true, false),
            item("compose-saltbread", "compose", "compose-c5", "소금빵", 3300, 0, "🥐", "bread;E6A94F;B56F27;s", false, true, false),
            item("compose-macaron", "compose", "compose-c5", "바닐라 마카롱", 1800, 0, "🍪", "cookie;6B4226;F5E6D0;d", false, true, false),
            item("compose-cookie", "compose", "compose-c5", "초코칩 블랙 화이트 쿠키", 1800, 0, "🍪", "cookie;D29A58;4A2A18", false, true, false),
            item("compose-chewy-cookie", "compose", "compose-c5", "쫀득 쿠키", 4100, 0, "🍪", "cookie;D29A58;4A2A18", false, true, false),
            item("compose-potato", "compose", "compose-c5", "감자빵", 3000, 0, "🥔", "bread;C9A26B;8A6A3A", false, true, false),
            item("compose-croongji", "compose", "compose-c5", "메이플 크룽지", 1500, 0, "🥐", "cookie;E3A54A;C07A26", false, true, false),
            item("compose-bungeoppang", "compose", "compose-c5", "슈크림 미니 붕어빵", 2500, 0, "🐟", "bread;D9963A;FFF0C0;d", false, true, false));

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
