package com.example.kiostep.face.service;

import com.example.kiostep.face.dto.AgeCheckResponse;
import com.example.kiostep.face.dto.AgeVerifyResponse;
import com.example.kiostep.mission.client.OllamaClient;
import java.time.Year;
import org.springframework.beans.factory.annotation.Value;
import org.springframework.stereotype.Service;
import tools.jackson.databind.JsonNode;

/**
 * F-A01 얼굴 사진으로 나이대를 어림해, 회원이 적은 출생연도와 맞는지 보고 음성 안내를 권할지 정한다.
 *
 * 사진은 이 PC의 Ollama에만 보여 주고 어디에도 저장하지 않는다.
 * 어림한 값이라 틀릴 수 있으므로 출생연도와는 넉넉한 폭으로 견주고,
 * 앱은 설정을 바로 바꾸지 않고 '켜 드릴까요?' 하고 묻기만 한다.
 */
@Service
public class FaceAgeService {

    private static final String PROMPT = """
            사진 속 사람의 겉보기 나이를 추정해라. 얼굴이 가장 크게 나온 한 사람만 본다.
            JSON 객체 하나로만 답한다: {"face": true 또는 false, "age": 정수}.
            사람 얼굴이 안 보이면 {"face": false, "age": 0}.""";

    private final OllamaClient ollamaClient;
    private final int seniorAge;
    private final int ageTolerance;
    private final int creditMinAge;
    private final int aiAcceptAge;

    public FaceAgeService(OllamaClient ollamaClient,
                          @Value("${face.senior-age:55}") int seniorAge,
                          @Value("${face.age-tolerance:20}") int ageTolerance,
                          @Value("${face.credit-min-age:55}") int creditMinAge,
                          @Value("${face.ai-accept-age:45}") int aiAcceptAge) {
        this.ollamaClient = ollamaClient;
        this.seniorAge = seniorAge;
        this.ageTolerance = ageTolerance;
        this.creditMinAge = creditMinAge;
        this.aiAcceptAge = aiAcceptAge;
    }

    /** 크레딧을 쌓을 수 있는 실제 나이(출생연도 기준)의 하한. */
    public int creditMinAge() {
        return creditMinAge;
    }

    /** 출생연도로 센 실제 나이. 출생연도가 없으면 null. */
    public static Integer realAge(Integer birthYear) {
        return birthYear == null ? null : Year.now().getValue() - birthYear;
    }

    public AgeCheckResponse check(byte[] image) {
        return ollamaClient.chatJson(PROMPT, image)
                .map(this::toResponse)
                .orElseGet(AgeCheckResponse::unknown);
    }

    /**
     * 사진 속 얼굴로 나이 확인을 해 준다. 크레딧, 음성 안내 권유, 직관적인 화면 권유가 모두 이 한 기준을 쓴다.
     * <ol>
     *   <li>출생연도로 센 실제 나이가 55세 이상이어야 한다(반드시).</li>
     *   <li>AI가 어림한 나이가 45세 이상이어야 한다.</li>
     *   <li>AI가 어림한 나이와 실제 나이의 차이가 20살 안쪽이어야 한다(AI 어림은 잘 틀린다).</li>
     * </ol>
     * 예: 55세라고 적고 AI가 45세로 보면 확인된다. 20세가 20세처럼 보여도 확인되지 않는다.
     */
    public AgeVerifyResponse verify(byte[] image, Integer birthYear) {
        AgeCheckResponse seen = check(image);
        Integer real = realAge(birthYear);
        boolean matches = seen.faceFound() && real != null && real >= creditMinAge
                && seen.estimatedAge() >= aiAcceptAge
                && Math.abs(seen.estimatedAge() - real) <= ageTolerance;
        // 확인된 사람에게만 음성 안내와 직관적인 화면을 권한다(크레딧과 같은 기준).
        return new AgeVerifyResponse(seen.faceFound(), seen.estimatedAge(), matches, matches);
    }

    private AgeCheckResponse toResponse(JsonNode answer) {
        JsonNode age = answer.path("age");
        // 얼굴이 없다고 했거나 나이가 말이 안 되면 '모름'으로 둔다.
        if (!answer.path("face").asBoolean(false) || !age.isNumber()
                || age.asInt() < 1 || age.asInt() > 120) {
            return AgeCheckResponse.unknown();
        }
        return new AgeCheckResponse(true, age.asInt(), age.asInt() >= seniorAge);
    }
}
