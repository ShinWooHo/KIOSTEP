package com.example.kiostep.mission;

import static org.assertj.core.api.Assertions.assertThat;
import static org.assertj.core.api.Assertions.assertThatThrownBy;

import com.example.kiostep.cafe.config.CafeMenuData;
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
    void F_MS03_만든_미션은_한_카페의_실제_메뉴로_채점할_수_있고_지시문과_정답이_맞는다() {
        Set<String> seenLevels = new HashSet<>();
        Set<String> seenBrands = new HashSet<>();
        Set<String> seenPays = new HashSet<>();
        for (int i = 0; i < 90; i++) {
            GeneratedMissionResponse m = missionGenerator.generateCafe(null, null, false);
            seenLevels.add(m.level());
            seenBrands.add(m.brand());
            seenPays.add(m.pay());

            assertThat(m.id()).startsWith("ai-cafe-").hasSizeLessThanOrEqualTo(30);
            assertThat(m.businessType()).isEqualTo("cafe");
            assertThat(m.brandName()).isEqualTo(CafeMenuData.brandName(m.brand()));
            assertThat(m.aiWritten()).isFalse();
            assertThat(m.credit()).isZero(); // 오늘의 미션이 아니면 크레딧이 없다
            // 제목은 첫 메뉴 이름으로 시작하고 매장/포장으로 끝난다.
            assertThat(m.title()).startsWith(m.lines().get(0).menuName())
                    .endsWith("DINE_IN".equals(m.dining()) ? " 매장" : " 포장");
            assertThat(m.dining()).isIn("DINE_IN", "TAKE_OUT");
            assertThat(m.situation()).isNotBlank().endsWith("요.");
            // 지시문은 매장/포장 다음에, 무엇으로 결제할지로 끝난다. 도움말 끝에도 결제 단추가 적혀 있다.
            String payBy = switch (m.pay()) {
                case "card" -> "카드로";
                case "phone" -> "휴대폰으로";
                default -> "쿠폰으로";
            };
            assertThat(m.goal()).endsWith(
                    ("DINE_IN".equals(m.dining()) ? "매장에서 드세요." : "포장해 가세요.")
                            + " 결제는 " + payBy + " 하세요.");
            assertThat(m.hints()).last().asString().startsWith("결제 화면에서 \"").endsWith(" 누르세요.");
            assertThat(m.lines()).isNotEmpty().hasSizeLessThanOrEqualTo(3);
            assertThat(m.lines()).extracting(GeneratedMissionResponse.Line::menuItemId)
                    .doesNotHaveDuplicates();

            for (GeneratedMissionResponse.Line line : m.lines()) {
                MenuItem item = menuItemRepository.findById(line.menuItemId()).orElseThrow();
                // 한 미션의 메뉴는 모두 같은 카페 것이다.
                assertThat(item.getBrandId()).isEqualTo(m.brand());
                assertThat(item.isSoldOut()).isFalse();
                assertThat(line.quantity()).isBetween(1, 2);
                // 온도를 고르는 메뉴만 온도가 정해진다.
                if (item.isHasTemperature()) {
                    assertThat(line.temperature()).isIn("hot", "iced");
                } else {
                    assertThat(line.temperature()).isNull();
                }
                // 한 줄 글과 지시문에 이 메뉴와 수량이 그대로 적혀 있다. 먹을거리는 "개", 음료는 "잔".
                assertThat(m.goal()).contains(line.text());
                assertThat(line.text()).endsWith(
                        item.getName() + " " + line.quantity() + (item.isFood() ? "개" : "잔"));
                if ("hot".equals(line.temperature())) {
                    assertThat(line.text()).startsWith("따뜻한 ");
                }
                if ("iced".equals(line.temperature())) {
                    assertThat(line.text()).startsWith("차가운 ");
                }
            }
        }
        // 여러 번 만들면 난이도와 카페가 골고루 나온다.
        assertThat(seenLevels).containsExactlyInAnyOrder("easy", "normal", "hard");
        assertThat(seenBrands).containsExactlyInAnyOrderElementsOf(CafeMenuData.BRANDS);
    }

    @Test
    void F_MS03_카페를_정하면_그_카페_미션만_나온다() {
        for (int i = 0; i < 10; i++) {
            assertThat(missionGenerator.generateCafe("compose", null, false).brand()).isEqualTo("compose");
        }
    }

    @Test
    void F_MS03_없는_카페로는_만들_수_없다() {
        assertThatThrownBy(() -> missionGenerator.generateCafe("starbucks", null, false))
                .isInstanceOf(IllegalArgumentException.class)
                .hasMessageContaining("카페");
    }
}
