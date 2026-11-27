package com.example.kiostep.face;

import static org.assertj.core.api.Assertions.assertThat;

import com.example.kiostep.face.dto.AgeCheckResponse;
import com.example.kiostep.face.dto.AgeVerifyResponse;
import com.example.kiostep.face.service.FaceAgeService;
import com.example.kiostep.mission.client.OllamaClient;
import java.time.Year;
import java.util.Optional;
import org.junit.jupiter.api.Test;
import tools.jackson.databind.JsonNode;
import tools.jackson.databind.json.JsonMapper;

/** 얼굴로 나이대 확인 테스트 (F-A01). 실제 AI 대신 정해 둔 답을 돌려주는 가짜를 쓴다. */
class FaceAgeServiceTest {

    private static final byte[] PHOTO = {1, 2, 3};

    /** AI가 [answer]라고 답했을 때의 결과. [answer]가 null이면 AI가 답하지 못한 경우. */
    private static AgeCheckResponse check(String answer) {
        return service(answer).check(PHOTO);
    }

    /** AI가 seenAge살로 봤을 때, 실제로는 realAge살인 회원의 확인 결과. */
    private static AgeVerifyResponse verify(int seenAge, int realAge) {
        return service("{\"face\": true, \"age\": " + seenAge + "}")
                .verify(PHOTO, Year.now().getValue() - realAge);
    }

    private static FaceAgeService service(String answer) {
        OllamaClient ai = new OllamaClient("http://localhost:1", "none", false, 1) {
            @Override
            public Optional<JsonNode> chatJson(String prompt, byte[] image) {
                return Optional.ofNullable(answer).map(a -> JsonMapper.builder().build().readTree(a));
            }
        };
        return new FaceAgeService(ai, 50, 15);
    }

    @Test
    void F_A01_쉰_살_이상으로_보이면_음성_안내를_권한다() {
        assertThat(check("{\"face\": true, \"age\": 50}"))
                .isEqualTo(new AgeCheckResponse(true, 50, true));
        assertThat(check("{\"face\": true, \"age\": 72}").recommendVoice()).isTrue();
    }

    @Test
    void F_A01_쉰_살보다_젊어_보이면_권하지_않는다() {
        assertThat(check("{\"face\": true, \"age\": 49}"))
                .isEqualTo(new AgeCheckResponse(true, 49, false));
    }

    @Test
    void F_A01_얼굴이_없거나_답이_이상하거나_AI가_꺼져_있으면_모름으로_둔다() {
        assertThat(check("{\"face\": false, \"age\": 0}")).isEqualTo(AgeCheckResponse.unknown());
        assertThat(check("{\"face\": true, \"age\": \"많음\"}")).isEqualTo(AgeCheckResponse.unknown());
        assertThat(check("{\"face\": true, \"age\": 300}")).isEqualTo(AgeCheckResponse.unknown());
        assertThat(check("{\"face\": true}")).isEqualTo(AgeCheckResponse.unknown());
        assertThat(check(null)).isEqualTo(AgeCheckResponse.unknown());
    }

    @Test
    void F_A01_어림한_나이가_출생연도와_열다섯_살_안이면_확인된다() {
        assertThat(verify(70, 70)).isEqualTo(new AgeVerifyResponse(true, 70, true, true));
        assertThat(verify(55, 70).ageVerified()).isTrue();
        assertThat(verify(85, 70).ageVerified()).isTrue();
        // 확인은 됐지만 쉰 살보다 젊어 보이면 음성 안내는 권하지 않는다.
        assertThat(verify(40, 45)).isEqualTo(new AgeVerifyResponse(true, 40, true, false));
    }

    @Test
    void F_A01_출생연도와_크게_다르면_확인되지_않고_음성_안내도_권하지_않는다() {
        assertThat(verify(54, 70)).isEqualTo(new AgeVerifyResponse(true, 54, false, false));
        assertThat(verify(70, 30)).isEqualTo(new AgeVerifyResponse(true, 70, false, false));
    }

    @Test
    void F_A01_얼굴을_못_찾았거나_출생연도가_없으면_확인되지_않는다() {
        assertThat(service("{\"face\": false, \"age\": 0}").verify(PHOTO, 1955))
                .isEqualTo(new AgeVerifyResponse(false, null, false, false));
        assertThat(service(null).verify(PHOTO, 1955).ageVerified()).isFalse();
        assertThat(service("{\"face\": true, \"age\": 70}").verify(PHOTO, null))
                .isEqualTo(new AgeVerifyResponse(true, 70, false, false));
    }
}
