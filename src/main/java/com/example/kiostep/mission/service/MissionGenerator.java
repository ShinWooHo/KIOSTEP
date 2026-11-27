package com.example.kiostep.mission.service;

import com.example.kiostep.cafe.domain.MenuItem;
import com.example.kiostep.cafe.repository.MenuItemRepository;
import com.example.kiostep.mission.client.OllamaClient;
import com.example.kiostep.mission.dto.GeneratedMissionResponse;
import java.util.ArrayList;
import java.util.Collections;
import java.util.List;
import java.util.Optional;
import java.util.concurrent.ThreadLocalRandom;
import lombok.RequiredArgsConstructor;
import org.springframework.stereotype.Service;
import org.springframework.transaction.annotation.Transactional;
import tools.jackson.databind.JsonNode;

/**
 * F-MS03 카페 미션 만들기.
 *
 * 정답(무엇을 몇 개, 따뜻하게/차갑게, 크기, 매장/포장)은 서버가 메뉴에서 무작위로 뽑는다.
 * AI에게는 카페에 오게 된 '상황' 한 문장만 맡긴다(제목은 주문 내용으로 만든다).
 * 주문 내용 문장은 정답에서 그대로 만들기 때문에, 화면의 지시문과 채점 기준이 어긋나지 않는다.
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

    @Transactional(readOnly = true)
    public GeneratedMissionResponse generateCafe() {
        ThreadLocalRandom random = ThreadLocalRandom.current();
        List<MenuItem> menu = new ArrayList<>(menuItemRepository.findAll().stream()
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
            // 쉬운 미션은 기본 크기 1개만. 어려워질수록 큰 크기·여러 개가 섞인다.
            // 디저트는 크기를 고르지 않는다(음료만 보통/크게).
            boolean hasSize = !"dessert".equals(item.getCategoryId());
            boolean large = hasSize && level != Level.EASY && random.nextInt(3) == 0;
            int quantity = level == Level.HARD && random.nextInt(3) == 0 ? 2 : 1;
            String text = phrase(item, quantity, temperature, large);
            lines.add(new GeneratedMissionResponse.Line(
                    item.getId(), item.getName(), quantity, temperature,
                    hasSize ? (large ? "large" : "regular") : null, text));
            phrases.add(text);
        }

        // 지시문의 주문 부분. 정답에서 그대로 만든다.
        String particle = hasFinalConsonant(phrases.get(phrases.size() - 1)) ? "을" : "를";
        String order = joinKorean(phrases) + particle
                + (takeOut ? " 포장해 가세요." : " 매장에서 드세요.");

        Theme theme = THEMES.get(random.nextInt(THEMES.size()));
        // AI 문장이 기준에 안 맞으면 한 번 더 물어보고, 그래도 안 되면 정해 둔 문장을 쓴다.
        Optional<String> written = askAi(theme, menu).or(() -> askAi(theme, menu));
        String situation = written.orElse(theme.situation());

        List<String> hints = new ArrayList<>();
        hints.add(takeOut ? "처음에 \"포장해 갈게요\"를 고르세요." : "처음에 \"매장에서 먹어요\"를 고르세요.");
        if (lines.stream().anyMatch(l -> "large".equals(l.size()))) {
            hints.add("큰 사이즈는 메뉴를 누른 뒤 크기에서 \"크게\"를 고르세요.");
        }
        if (lines.stream().anyMatch(l -> l.quantity() > 1)) {
            hints.add("여러 개는 수량의 + 버튼으로 늘리세요.");
        }

        String id = "ai-cafe-" + System.currentTimeMillis() / 1000 + random.nextInt(10, 100);
        return new GeneratedMissionResponse(
                id, "cafe", title(picked.get(0), lines, takeOut), situation, order,
                level.code, level.timeLimitSec,
                hints, takeOut ? "TAKE_OUT" : "DINE_IN", lines, written.isPresent(), null);
    }

    /** 예: "차가운 카페라떼 큰 사이즈 2잔" */
    private static String phrase(MenuItem item, int quantity, String temperature, boolean large) {
        StringBuilder sb = new StringBuilder();
        if ("hot".equals(temperature)) {
            sb.append("따뜻한 ");
        } else if ("iced".equals(temperature)) {
            sb.append("차가운 ");
        }
        sb.append(item.getName());
        if (large) {
            sb.append(" 큰 사이즈");
        }
        sb.append(' ').append(quantity).append("dessert".equals(item.getCategoryId()) ? "개" : "잔");
        return sb.toString();
    }

    /**
     * 미션 제목. 무엇을 하는 미션인지 주문 내용으로 짧게 적는다.
     * 예: "바닐라라떼 한 잔 포장", "쿠키 두 개 매장", "녹차 외 2가지 포장"
     */
    private static String title(MenuItem first, List<GeneratedMissionResponse.Line> lines, boolean takeOut) {
        String what;
        if (lines.size() == 1) {
            String unit = "dessert".equals(first.getCategoryId()) ? "개" : "잔";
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
