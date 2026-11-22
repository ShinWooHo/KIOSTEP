package com.example.kiostep.mission;

import static org.assertj.core.api.Assertions.assertThat;

import com.example.kiostep.cafe.domain.MenuItem;
import com.example.kiostep.cafe.repository.MenuItemRepository;
import com.example.kiostep.mission.dto.GeneratedMissionResponse;
import com.example.kiostep.mission.service.MissionGenerator;
import java.util.HashSet;
import java.util.Set;
import org.junit.jupiter.api.Test;
import org.springframework.beans.factory.annotation.Autowired;
import org.springframework.boot.test.context.SpringBootTest;

/**
 * 미션 만들기 테스트 (F-MS03).
 * 테스트에서는 AI를 끄므로 정해 둔 문장으로 만들어지는 길을 본다.
 */
@SpringBootTest
class MissionGeneratorTest {

    @Autowired
    MissionGenerator missionGenerator;

    @Autowired
    MenuItemRepository menuItemRepository;

    @Test
    void F_MS03_만든_미션은_실제_메뉴로_채점할_수_있고_지시문과_정답이_맞는다() {
        Set<String> seenLevels = new HashSet<>();
        for (int i = 0; i < 60; i++) {
            GeneratedMissionResponse m = missionGenerator.generateCafe();
            seenLevels.add(m.level());

            assertThat(m.id()).startsWith("ai-cafe-").hasSizeLessThanOrEqualTo(30);
            assertThat(m.businessType()).isEqualTo("cafe");
            assertThat(m.aiWritten()).isFalse();
            // 제목은 첫 메뉴 이름으로 시작하고 매장/포장으로 끝난다.
            assertThat(m.title()).startsWith(m.lines().get(0).menuName())
                    .endsWith("DINE_IN".equals(m.dining()) ? " 매장" : " 포장");
            assertThat(m.dining()).isIn("DINE_IN", "TAKE_OUT");
            assertThat(m.situation()).isNotBlank().endsWith("요.");
            assertThat(m.goal()).endsWith("DINE_IN".equals(m.dining()) ? "매장에서 드세요." : "포장해 가세요.");
            assertThat(m.lines()).isNotEmpty().hasSizeLessThanOrEqualTo(3);
            assertThat(m.lines()).extracting(GeneratedMissionResponse.Line::menuItemId)
                    .doesNotHaveDuplicates();

            for (GeneratedMissionResponse.Line line : m.lines()) {
                MenuItem item = menuItemRepository.findById(line.menuItemId()).orElseThrow();
                assertThat(item.isSoldOut()).isFalse();
                assertThat(line.quantity()).isBetween(1, 2);
                // 디저트는 크기가 없고, 음료만 보통/크게가 정해진다.
                if ("dessert".equals(item.getCategoryId())) {
                    assertThat(line.size()).isNull();
                } else {
                    assertThat(line.size()).isIn("regular", "large");
                }
                // 온도를 고르는 메뉴만 온도가 정해진다.
                if (item.isHasTemperature()) {
                    assertThat(line.temperature()).isIn("hot", "iced");
                } else {
                    assertThat(line.temperature()).isNull();
                }
                // 한 줄 글과 지시문에 이 메뉴와 수량이 그대로 적혀 있다.
                assertThat(m.goal()).contains(line.text());
                assertThat(m.goal()).contains(item.getName() + ("large".equals(line.size()) ? " 큰 사이즈 " : " ")
                        + line.quantity());
                if ("hot".equals(line.temperature())) {
                    assertThat(m.goal()).contains("따뜻한 " + item.getName());
                }
                if ("iced".equals(line.temperature())) {
                    assertThat(m.goal()).contains("차가운 " + item.getName());
                }
            }
        }
        // 여러 번 만들면 난이도가 골고루 나온다.
        assertThat(seenLevels).containsExactlyInAnyOrder("easy", "normal", "hard");
    }
}
