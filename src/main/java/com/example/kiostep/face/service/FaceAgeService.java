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

    public FaceAgeService(OllamaClient ollamaClient,
                          @Value("${face.senior-age:50}") int seniorAge,
                          @Value("${face.age-tolerance:15}") int ageTolerance) {
        this.ollamaClient = ollamaClient;
        this.seniorAge = seniorAge;
        this.ageTolerance = ageTolerance;
    }

    public AgeCheckResponse check(byte[] image) {
        return ollamaClient.chatJson(PROMPT, image)
                .map(this::toResponse)
                .orElseGet(AgeCheckResponse::unknown);
    }

    /** 사진 속 얼굴이 birthYear년에 태어난 사람으로 볼 만한지(어림한 나이와의 차이가 허용 폭 안인지). */
    public AgeVerifyResponse verify(byte[] image, Integer birthYear) {
        AgeCheckResponse seen = check(image);
        boolean matches = seen.faceFound() && birthYear != null
                && Math.abs(seen.estimatedAge() - (Year.now().getValue() - birthYear)) <= ageTolerance;
        return new AgeVerifyResponse(
                seen.faceFound(), seen.estimatedAge(), matches, matches && seen.recommendVoice());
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
