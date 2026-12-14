package com.example.kiostep.mission;

import static org.assertj.core.api.Assertions.assertThat;

import com.example.kiostep.mission.domain.GeneratedMission;
import com.example.kiostep.mission.dto.GeneratedMissionResponse;
import com.example.kiostep.mission.service.MissionPay;
import com.example.kiostep.mission.service.TrainMissionGenerator;
import java.util.ArrayList;
import java.util.HashSet;
import java.util.List;
import java.util.Set;
import org.junit.jupiter.api.Test;
import org.springframework.beans.factory.annotation.Autowired;
import org.springframework.boot.test.context.SpringBootTest;

/**
 * 기차 미션 만들기 테스트 (F-MS03).
 * 테스트에서는 AI를 끄므로 정해 둔 문장으로 만들어지는 길을 본다.
 */
@SpringBootTest
class TrainMissionGeneratorTest {

    @Autowired
    TrainMissionGenerator trainMissionGenerator;

    /** 앱의 인원 표시와 같은 차례. 예: "경로 1명 · 어른 1명" */
    private static String people(GeneratedMissionResponse.Train t) {
        List<String> parts = new ArrayList<>();
        if (t.seniors() > 0) parts.add("경로 " + t.seniors() + "명");
        if (t.adults() > 0) parts.add("어른 " + t.adults() + "명");
        if (t.children() > 0) parts.add("어린이 " + t.children() + "명");
        return String.join(" · ", parts);
    }

    @Test
    void F_MS03_만든_기차_미션은_정해_둔_구간에서_나오고_지시문과_정답이_맞는다() {
        Set<String> seenLevels = new HashSet<>();
        Set<Integer> seenDays = new HashSet<>();
        Set<String> seenDepartures = new HashSet<>();
        Set<Boolean> seenBeforeNoon = new HashSet<>();
        Set<MissionPay> seenPays = new HashSet<>();
        for (int i = 0; i < 80; i++) {
            GeneratedMissionResponse m = trainMissionGenerator.generateTrain();
            GeneratedMissionResponse.Train t = m.train();
            seenLevels.add(m.level());
            seenDays.add(t.dayOffset());
            seenDepartures.add(t.departure());

            assertThat(m.id()).startsWith("ai-train-").hasSizeLessThanOrEqualTo(30);
            assertThat(m.businessType()).isEqualTo("train");
            assertThat(m.aiWritten()).isFalse();
            assertThat(m.dining()).isNull();
            assertThat(m.lines()).isEmpty();
            assertThat(new TrainMissionGenerator.Route(t.departure(), t.arrival()))
                    .isIn(TrainMissionGenerator.ROUTES);
            assertThat(t.departure()).isIn("서울", "용산", "수원", "대전", "동대구", "부산");
            assertThat(t.dayOffset()).isBetween(1, 2);
            assertThat(t.adults() + t.children() + t.seniors()).isBetween(1, 2);

            // 모든 미션이 "낮 12시 전" 아니면 "낮 12시 이후"에 떠나는 열차다. 몇 시 몇 분 열차라고 정하지 않는다.
            boolean beforeNoon = t.departBeforeHour() != null;
            seenBeforeNoon.add(beforeNoon);
            if (beforeNoon) {
                assertThat(t.departBeforeHour()).isEqualTo(12);
                assertThat(t.departFromHour()).isNull();
            } else {
                assertThat(t.departFromHour()).isEqualTo(12);
            }
            assertThat(t.departTime()).isNull();

            switch (m.level()) {
                case "easy" -> {
                    // 쉬움: 내일, 어른 1명, 종류 상관없음, 제한 시간 없음
                    assertThat(t.dayOffset()).isEqualTo(1);
                    assertThat(people(t)).isEqualTo("어른 1명");
                    assertThat(t.kind()).isNull();
                    assertThat(m.timeLimitSec()).isNull();
                }
                case "normal" -> {
                    assertThat(people(t)).isNotEqualTo("어른 1명");
                    assertThat(t.kind()).isNull();
                    assertThat(m.timeLimitSec()).isEqualTo(240);
                }
                default -> {
                    assertThat(m.level()).isEqualTo("hard");
                    assertThat(t.kind()).isEqualTo("fast");
                    assertThat(m.timeLimitSec()).isEqualTo(300);
                }
            }

            // 지시문과 한 줄 글에 정답이 그대로 적혀 있다.
            String when = t.dayOffset() == 1 ? "내일" : "모레";
            String route = t.departure() + "에서 " + t.arrival();
            assertThat(m.goal()).startsWith(when + " " + route + " 가는 ")
                    .contains(people(t) + "으로 사세요.");
            assertThat(m.title()).startsWith(when + " " + route);
            assertThat(t.texts()).contains(route + " 가는 표", when + " 출발", people(t));
            if ("fast".equals(t.kind())) {
                assertThat(m.goal()).contains("빠른 열차 표");
                assertThat(t.texts()).contains("빠른 열차");
            }
            String leaves = beforeNoon ? "낮 12시 전" : "낮 12시 이후";
            assertThat(m.goal()).contains(route + " 가는 " + leaves + "에 떠나는 ");
            assertThat(t.texts()).contains(leaves + "에 출발");
            assertThat(String.join(" ", m.hints())).contains(leaves + "에 떠나는 열차를 고르세요");
            // 마지막에 무엇으로 결제할지도 지시문·한 줄 글·도움말에 적혀 있다.
            MissionPay pay = java.util.Arrays.stream(MissionPay.values())
                    .filter(p -> p.code.equals(t.pay())).findFirst().orElseThrow();
            seenPays.add(pay);
            assertThat(m.goal()).endsWith("으로 사세요. " + pay.sentence());
            assertThat(t.texts()).last().isEqualTo(pay.text());
            assertThat(m.hints()).last().isEqualTo(pay.hint());
            // 상황 문장에는 출발역과 도착역이 나오지 않는다.
            assertThat(m.situation()).isNotBlank().endsWith("요.")
                    .doesNotContain(t.arrival()).doesNotContain(t.departure());
            assertThat(m.hints()).isNotEmpty().first().asString()
                    .contains(t.departure() + "역").contains("승차권 사기");
        }
        // 여러 번 만들면 난이도와 날짜가 골고루 나온다.
        assertThat(seenLevels).containsExactlyInAnyOrder("easy", "normal", "hard");
        assertThat(seenDays).containsExactlyInAnyOrder(1, 2);
        // 출발역도 서울만이 아니다.
        assertThat(seenDepartures).hasSizeGreaterThan(1);
        // 낮 12시 전 미션과 이후 미션이 모두 나온다.
        assertThat(seenBeforeNoon).containsExactlyInAnyOrder(true, false);
        // 결제 수단도 카드·휴대폰·쿠폰이 모두 나온다.
        assertThat(seenPays).containsExactlyInAnyOrder(MissionPay.values());
    }

    @Test
    void 기차_정답_글은_출발역과_시각까지_읽고_예전_글은_서울_출발_시각_없음으로_읽는다() {
        GeneratedMission.TrainAnswer answer =
                new GeneratedMission.TrainAnswer("대전", 1, 1, 0, 0, "fast", null, "부산", "09:12", null, null);
        assertThat(answer.text()).isEqualTo("대전|1|1|0|0|fast|-|부산|09:12|-|-");
        assertThat(GeneratedMission.TrainAnswer.parse(answer.text())).isEqualTo(answer);

        // 낮 12시 전 미션과 낮 12시 이후 미션
        GeneratedMission.TrainAnswer before =
                new GeneratedMission.TrainAnswer("대전", 1, 1, 0, 0, "fast", 12, "부산", null, null, "card");
        assertThat(before.text()).isEqualTo("대전|1|1|0|0|fast|12|부산|-|-|card");
        assertThat(GeneratedMission.TrainAnswer.parse(before.text())).isEqualTo(before);
        GeneratedMission.TrainAnswer after =
                new GeneratedMission.TrainAnswer("대전", 1, 1, 0, 0, null, null, "부산", null, 12, "phone");
        assertThat(after.text()).isEqualTo("대전|1|1|0|0|-|-|부산|-|12|phone");
        assertThat(GeneratedMission.TrainAnswer.parse(after.text())).isEqualTo(after);

        // 결제 수단이 없던 글(10칸)은 아무 수단으로 내도 된다.
        assertThat(GeneratedMission.TrainAnswer.parse("대전|1|1|0|0|-|-|부산|-|12").pay()).isNull();

        // "몇 시 이후"가 없던 글(9칸)
        GeneratedMission.TrainAnswer exact = GeneratedMission.TrainAnswer.parse("대전|1|1|0|0|fast|-|부산|09:12");
        assertThat(exact.departTime()).isEqualTo("09:12");
        assertThat(exact.departFromHour()).isNull();

        // 출발역만 있고 시각이 없던 글(8칸)
        GeneratedMission.TrainAnswer noTime = GeneratedMission.TrainAnswer.parse("대전|1|1|0|0|fast|11|부산");
        assertThat(noTime.departure()).isEqualTo("부산");
        assertThat(noTime.departBeforeHour()).isEqualTo(11);
        assertThat(noTime.departTime()).isNull();
        assertThat(noTime.departFromHour()).isNull();

        GeneratedMission.TrainAnswer old = GeneratedMission.TrainAnswer.parse("대전|1|1|0|0|-|-");
        assertThat(old.departure()).isEqualTo("서울");
        assertThat(old.kind()).isNull();
        assertThat(old.departBeforeHour()).isNull();
        assertThat(old.departTime()).isNull();
    }

    @Test
    void 시각을_읽는_글로_바꾼다() {
        assertThat(TrainMissionGenerator.timeText("09:12")).isEqualTo("오전 9시 12분");
        assertThat(TrainMissionGenerator.timeText("12:00")).isEqualTo("낮 12시");
        assertThat(TrainMissionGenerator.timeText("14:05")).isEqualTo("오후 2시 5분");
    }

    @Test
    void 혼자_가는_표에는_누구와_같이_간다는_AI_문장을_쓰지_않는다() {
        // 혼자: 같이 간다는 문장은 거르고, 사람이 나와도 같이 가지 않는 문장은 쓴다.
        assertThat(TrainMissionGenerator.usableSituation("큰 병원에 검진을 받으러 아들하고 가요.", true)).isEmpty();
        assertThat(TrainMissionGenerator.usableSituation("딸과 나들이를 가요.", true)).isEmpty();
        assertThat(TrainMissionGenerator.usableSituation("친구랑 여행을 가요.", true)).isEmpty();
        assertThat(TrainMissionGenerator.usableSituation("손자를 데리고 가요.", true)).isEmpty();
        assertThat(TrainMissionGenerator.usableSituation("아들네 집에 다니러 가요.", true)).contains("아들네 집에 다니러 가요.");
        assertThat(TrainMissionGenerator.usableSituation("고향 친구를 만나러 가요", true)).contains("고향 친구를 만나러 가요.");
        // 둘이 가는 표에서는 같이 간다는 문장이 맞다.
        assertThat(TrainMissionGenerator.usableSituation("아들과 같이 병원에 가요.", false)).contains("아들과 같이 병원에 가요.");
        // 날짜·역 이름·숫자가 들어가면 누구와 가든 쓰지 않는다.
        assertThat(TrainMissionGenerator.usableSituation("내일 대전에 가요.", false)).isEmpty();
        assertThat(TrainMissionGenerator.usableSituation("2명이 같이 가요.", false)).isEmpty();
    }
}
