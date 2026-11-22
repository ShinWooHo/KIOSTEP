package com.example.kiostep.mission.client;

import java.time.Duration;
import java.util.List;
import java.util.Map;
import java.util.Optional;
import lombok.extern.slf4j.Slf4j;
import org.springframework.beans.factory.annotation.Value;
import org.springframework.boot.context.event.ApplicationReadyEvent;
import org.springframework.context.event.EventListener;
import org.springframework.http.MediaType;
import org.springframework.http.client.SimpleClientHttpRequestFactory;
import org.springframework.stereotype.Component;
import org.springframework.web.client.RestClient;
import tools.jackson.databind.JsonNode;
import tools.jackson.databind.json.JsonMapper;

/**
 * 이 PC에서 도는 Ollama(로컬 AI 모델, 기본 qwen3.5:9b)에 글을 부탁한다.
 * Ollama가 꺼져 있거나 답이 늦으면 빈 값을 돌려주고, 부르는 쪽이 정해 둔 문장을 대신 쓴다.
 */
@Slf4j
@Component
public class OllamaClient {

    private final RestClient restClient;
    private final RestClient warmUpClient;
    private final String model;
    private final boolean enabled;
    private final JsonMapper mapper = JsonMapper.builder().build();

    public OllamaClient(@Value("${ollama.base-url:http://localhost:11434}") String baseUrl,
                        @Value("${ollama.model:qwen3.5:9b}") String model,
                        @Value("${ollama.enabled:true}") boolean enabled,
                        @Value("${ollama.timeout-seconds:15}") int timeoutSeconds) {
        this.model = model;
        this.enabled = enabled;
        this.restClient = client(baseUrl, Duration.ofSeconds(timeoutSeconds));
        // 모델을 처음 메모리에 올릴 때는 1분 가까이 걸린다.
        this.warmUpClient = client(baseUrl, Duration.ofSeconds(180));
    }

    private static RestClient client(String baseUrl, Duration readTimeout) {
        SimpleClientHttpRequestFactory factory = new SimpleClientHttpRequestFactory();
        factory.setConnectTimeout(Duration.ofSeconds(2));
        factory.setReadTimeout(readTimeout);
        return RestClient.builder().baseUrl(baseUrl).requestFactory(factory).build();
    }

    /** [prompt]에 JSON 객체 하나로 답하게 한다. 실패하면 빈 값. */
    public Optional<JsonNode> chatJson(String prompt) {
        return enabled ? call(restClient, prompt) : Optional.empty();
    }

    /** 서버가 켜지면 모델을 미리 올려 두어, 첫 미션이 느리지 않게 한다. */
    @EventListener(ApplicationReadyEvent.class)
    public void warmUp() {
        if (!enabled) {
            return;
        }
        Thread.ofVirtual().name("ollama-warm-up").start(() -> {
            boolean ok = call(warmUpClient, "{\"ok\": true} 를 그대로 출력해라.").isPresent();
            log.info("Ollama({}) 미리 올리기 {}", model, ok ? "완료" : "실패 - 미션은 정해 둔 문장으로 만든다");
        });
    }

    private Optional<JsonNode> call(RestClient client, String prompt) {
        try {
            JsonNode root = client.post()
                    .uri("/api/chat")
                    .contentType(MediaType.APPLICATION_JSON)
                    .body(Map.of(
                            "model", model,
                            "messages", List.of(Map.of("role", "user", "content", prompt)),
                            "format", "json",
                            "think", false,
                            "stream", false,
                            "keep_alive", "30m",
                            "options", Map.of("temperature", 0.7)))
                    .retrieve()
                    .body(JsonNode.class);
            if (root == null) {
                return Optional.empty();
            }
            String content = root.path("message").path("content").asString("");
            JsonNode answer = mapper.readTree(content);
            return answer != null && answer.isObject() ? Optional.of(answer) : Optional.empty();
        } catch (Exception e) {
            log.warn("Ollama 호출 실패: {}", e.getMessage());
            return Optional.empty();
        }
    }
}
