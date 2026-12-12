package com.example.kiostep.mission.service;

import com.example.kiostep.cafe.config.CafeMenuData;
import com.example.kiostep.cafe.domain.MenuItem;
import com.example.kiostep.cafe.repository.MenuItemRepository;
import com.example.kiostep.credit.service.CreditService;
import com.example.kiostep.member.domain.Member;
import com.example.kiostep.member.repository.MemberRepository;
import com.example.kiostep.mission.domain.GeneratedMission;
import com.example.kiostep.mission.repository.GeneratedMissionRepository;
import com.example.kiostep.mission.client.OllamaClient;
import com.example.kiostep.mission.dto.GeneratedMissionResponse;
import java.util.ArrayList;
import java.util.Collections;
import java.util.List;
import java.util.Optional;
import java.util.concurrent.ThreadLocalRandom;
import lombok.RequiredArgsConstructor;
import org.springframework.stereotype.Service;
import tools.jackson.databind.JsonNode;

/**
 * F-MS03 카페 미션 만들기.
 *
 * 정답(어느 카페에서 무엇을 몇 개, 따뜻하게/차갑게, 매장/포장, 결제 수단)은 서버가 그 카페 메뉴에서 무작위로 뽑는다.
 * AI에게는 카페에 오게 된 '상황' 한 문장만 맡긴다(제목은 주문 내용으로 만든다).
 * 주문 내용 문장은 정답에서 그대로 만들기 때문에, 화면의 지시문과 채점 기준이 어긋나지 않는다.
 * 만든 미션과 정답은 DB에 남겨, 크레딧을 줄 때 서버가 실제 주문과 다시 맞춰 본다(F-CR02).
 */
@Service
@RequiredArgsConstructor
public class MissionGenerator {

    /** 소재: (AI에게 줄 낱말, AI가 실패했을 때 쓸 상황 문장) */
    private record Theme(String topic, String situation) {}

    private static final List<Theme> THEMES = List.of(
            new Theme("손주와 나들이", "손주와 공원에 다녀오는 길이에요."),
            new Theme("오랜 친구와의 만남", "오랜 친구를 만나러 왔어요."),
            new Theme("병원 진료를 마친 뒤", "병원에 들렀다가 잠깐 쉬러 왔어요."),
            new Theme("아침 산책", "아침 산책을 하다가 들렀어요."),
            new Theme("비 오는 날", "비를 피해 카페에 들어왔어요."),
            new Theme("시장에서 장을 본 뒤", "장을 보고 집에 가는 길이에요."),
            new Theme("동창 모임", "동창들과 모임을 하러 왔어요."),
            new Theme("딸의 방문", "오랜만에 온 딸과 함께 왔어요."),
            new Theme("복지관 수업이 끝난 뒤", "복지관 수업이 끝나고 다 같이 왔어요."),
            new Theme("도서관에 다녀온 뒤", "도서관에 다녀오는 길이에요."));

    /** 상황 문장에 들어가면 주문 내용과 헷갈릴 수 있는 말. */
    private static final List<String> BANNED = List.of(
            "포장", "매장", "따뜻", "뜨거", "차가", "시원", "덥", "더워", "춥", "추워",
            "아이스", "사이즈", "주문", "커피", "음료", "케이크", "디저트", "마시", "먹");

    private final MenuItemRepository menuItemRepository;
    private final GeneratedMissionRepository generatedMissionRepository;
    private final MemberRepository memberRepository;
    private final CreditService creditService;
    private final OllamaClient ollamaClient;

    private enum Level {
        EASY("easy", 1, null),
        NORMAL("normal", 2, 180),
        HARD("hard", 3, 240);

        final String code;
        final int lineCount;
        final Integer timeLimitSec;

        Level(String code, int lineCount, Integer timeLimitSec) {
            this.code = code;
            this.lineCount = lineCount;
            this.timeLimitSec = timeLimitSec;
        }
    }

    /**
     * 카페 미션 하나를 만든다. AI 답을 기다리는 동안 DB 연결을 잡고 있지 않도록 트랜잭션으로 묶지 않는다.
     *
     * @param brandId  어느 카페 미션인지(paik | mega | compose). null이면 세 카페 중 하나를 고른다
     * @param memberId 미션을 받는 회원. 로그인 없이 받으면 null
     * @param daily    오늘의 미션으로 받는 것인지. 회원이 받은 오늘의 미션만 크레딧을 준다
     */
    public GeneratedMissionResponse generateCafe(String brandId, Long memberId, boolean daily) {
        ThreadLocalRandom random = ThreadLocalRandom.current();
        String brand = brandId != null ? brandId
                : CafeMenuData.BRANDS.get(random.nextInt(CafeMenuData.BRANDS.size()));
        String brandName = CafeMenuData.brandName(brand);
        if (brandName == null) {
            throw new IllegalArgumentException("없는 카페입니다: " + brand);
        }
        Member member = memberId == null ? null
                : memberRepository.findById(memberId)
                        .orElseThrow(() -> new IllegalArgumentException("없는 회원입니다: " + memberId));
        List<MenuItem> menu = new ArrayList<>(menuItemRepository.findByBrandId(brand).stream()
                .filter(m -> !m.isSoldOut())
                .toList());
        if (menu.isEmpty()) {
            throw new IllegalArgumentException("주문할 수 있는 메뉴가 없어 미션을 만들 수 없습니다.");
        }
        Collections.shuffle(menu, random);

        Level level = Level.values()[random.nextInt(Level.values().length)];
        boolean takeOut = random.nextBoolean();
        List<MenuItem> picked = menu.subList(0, Math.min(level.lineCount, menu.size()));

        List<GeneratedMissionResponse.Line> lines = new ArrayList<>();
        List<String> phrases = new ArrayList<>();
        for (MenuItem item : picked) {
            String temperature = item.isHasTemperature()
                    ? (random.nextBoolean() ? "hot" : "iced") : null;
            // 쉬운 미션은 1개만. 어려운 미션은 2개짜리가 섞인다.
            int quantity = level == Level.HARD && random.nextInt(3) == 0 ? 2 : 1;
            String text = phrase(item, quantity, temperature);
            lines.add(new GeneratedMissionResponse.Line(
                    item.getId(), item.getName(), quantity, temperature, text));
            phrases.add(text);
        }

        // 지시문의 주문 부분. 정답에서 그대로 만든다.
        String particle = hasFinalConsonant(phrases.get(phrases.size() - 1)) ? "을" : "를";
        // 마지막 결제 화면에서 무엇으로 낼지(카드 결제 / 휴대폰 결제 / 쿠폰 사용).
        MissionPay pay = MissionPay.pick(random);
        String order = joinKorean(phrases) + particle
                + (takeOut ? " 포장해 가세요." : " 매장에서 드세요.")
                + " " + pay.sentence();

        Theme theme = THEMES.get(random.nextInt(THEMES.size()));
        // AI 문장이 기준에 안 맞으면 한 번 더 물어보고, 그래도 안 되면 정해 둔 문장을 쓴다.
        Optional<String> written = askAi(theme, menu).or(() -> askAi(theme, menu));
        String situation = written.orElse(theme.situation());

        List<String> hints = new ArrayList<>();
        hints.add(takeOut ? "처음에 \"포장해 갈게요\"를 고르세요." : "처음에 \"매장에서 먹어요\"를 고르세요.");
        for (MenuItem item : picked) {
            String tab = categoryName(item.getCategoryId());
            if (tab != null) {
                hints.add(item.getName() + (hasFinalConsonant(item.getName()) ? "은" : "는")
                        + " 위쪽 \"" + tab + "\" 칸에 있어요.");
            }
        }
        if (lines.stream().anyMatch(l -> l.temperature() != null)) {
            hints.add("메뉴를 누른 뒤 \"따뜻하게\"와 \"차갑게\" 중에서 고르세요.");
        }
        if (lines.stream().anyMatch(l -> l.quantity() > 1)) {
            hints.add("여러 개는 수량의 + 버튼으로 늘리세요.");
        }
        hints.add(pay.hint());

        String id = "ai-cafe-" + System.currentTimeMillis() / 1000 + random.nextInt(10, 100);
        String dining = takeOut ? "TAKE_OUT" : "DINE_IN";
        // 회원이 받은 오늘의 미션만 크레딧이 걸린다.
        boolean rewarded = daily && member != null;
        generatedMissionRepository.save(new GeneratedMission(
                id, member, brand, dining, level.timeLimitSec,
                GeneratedMission.cafeAnswer(lines.stream()
                        .map(l -> new GeneratedMission.Part(
                                l.menuItemId(), l.temperature(), l.quantity()))
                        .toList(), pay.code),
                rewarded));
        return new GeneratedMissionResponse(
                id, "cafe", brand, brandName, title(picked.get(0), lines, takeOut), situation, order,
                level.code, level.timeLimitSec,
                hints, dining, lines, written.isPresent(),
                rewarded ? creditService.dailyMissionCredit() : 0, null, null, null, pay.code);
    }

    /** 메뉴 칸(카테고리) 이름. 예: "커피", "디저트" */
    private static String categoryName(String categoryId) {
        return CafeMenuData.CATEGORIES.stream()
                .filter(c -> c.getId().equals(categoryId))
                .map(c -> c.getName())
                .findFirst()
                .orElse(null);
    }

    /** 예: "차가운 카페라떼 2잔", "감자빵 1개" */
    private static String phrase(MenuItem item, int quantity, String temperature) {
        StringBuilder sb = new StringBuilder();
        if ("hot".equals(temperature)) {
            sb.append("따뜻한 ");
        } else if ("iced".equals(temperature)) {
            sb.append("차가운 ");
        }
        sb.append(item.getName());
        sb.append(' ').append(quantity).append(item.isFood() ? "개" : "잔");
        return sb.toString();
    }

    /**
     * 미션 제목. 무엇을 하는 미션인지 주문 내용으로 짧게 적는다.
     * 예: "바닐라라떼 한 잔 포장", "쿠키 두 개 매장", "녹차 외 2가지 포장"
     */
    private static String title(MenuItem first, List<GeneratedMissionResponse.Line> lines, boolean takeOut) {
        String what;
        if (lines.size() == 1) {
            String unit = first.isFood() ? "개" : "잔";
            what = first.getName() + (lines.get(0).quantity() == 1 ? " 한 " : " 두 ") + unit;
        } else {
            what = first.getName() + " 외 " + (lines.size() - 1) + "가지";
        }
        return what + (takeOut ? " 포장" : " 매장");
    }

    /** "A", "A와 B", "A, B와 C" 꼴로 잇는다. 앞말의 받침에 맞춰 와/과를 고른다. */
    private static String joinKorean(List<String> parts) {
        if (parts.size() == 1) {
            return parts.get(0);
        }
        String head = String.join(", ", parts.subList(0, parts.size() - 1));
        String last = parts.get(parts.size() - 1);
        return head + (hasFinalConsonant(head) ? "과 " : "와 ") + last;
    }

    private static boolean hasFinalConsonant(String text) {
        char last = text.charAt(text.length() - 1);
        return last >= 0xAC00 && last <= 0xD7A3 && (last - 0xAC00) % 28 != 0;
    }

    /** AI에게 카페에 오게 된 상황 한 문장을 받는다. 쓸 수 없는 답이면 빈 값. */
    private Optional<String> askAi(Theme theme, List<MenuItem> menu) {
        String prompt = """
                어르신이 카페에 오게 된 사정을 한 문장으로 써라.
                소재: %s

                조건:
                - 20자 안팎의 짧은 한 문장. "~어요." 또는 "~에요."로 끝낸다.
                - 누구와, 어쩌다 카페에 왔는지만 쓴다. 무엇을 마실지, 날씨가 덥다/춥다, 숫자는 쓰지 않는다.
                - 꾸미는 말을 줄이고 담백하게 쓴다.

                좋은 예:
                {"situation": "손주와 공원에 다녀오는 길이에요."}
                {"situation": "오랜 친구를 만나러 왔어요."}
                {"situation": "병원에 들렀다가 잠깐 쉬러 왔어요."}
                {"situation": "장을 보고 집에 가는 길이에요."}

                JSON 하나만 출력한다: {"situation": "..."}
                """.formatted(theme.topic());

        return ollamaClient.chatJson(prompt).flatMap(answer -> {
            String situation = text(answer, "situation");
            if (situation.endsWith("요")) {
                situation = situation + ".";
            }
            // 짧고, "~요."로 끝나는 한 문장만 받는다.
            boolean oneCleanSentence = situation.length() >= 6 && situation.length() <= 30
                    && situation.endsWith("요.")
                    && situation.indexOf('.') == situation.length() - 1
                    && situation.chars().noneMatch(c -> "?!,…~\"'\n".indexOf(c) >= 0)
                    && situation.chars().noneMatch(Character::isDigit)
                    && situation.chars().allMatch(c -> c == ' ' || c == '.' || (c >= 0xAC00 && c <= 0xD7A3));
            String checked = situation;
            boolean mentionsOrder = BANNED.stream().anyMatch(checked::contains)
                    || menu.stream().anyMatch(m -> checked.contains(m.getName()));
            return oneCleanSentence && !mentionsOrder ? Optional.of(checked) : Optional.empty();
        });
    }

    private static String text(JsonNode node, String field) {
        return node.path(field).asString("").strip();
    }
}
