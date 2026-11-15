package com.example.kiostep.train.client;

import org.springframework.beans.factory.annotation.Value;
import lombok.extern.slf4j.Slf4j;
import org.springframework.stereotype.Component;
import org.springframework.web.client.RestClient;
import tools.jackson.databind.JsonNode;
import java.net.URI;
import java.util.ArrayList;
import java.util.LinkedHashMap;
import java.util.List;
import java.util.Map;

@Slf4j
@Component
public class TagoTrainClient {

    private static final int PAGE_SIZE = 100;

    private final RestClient restClient = RestClient.create();
    private final String baseUrl;
    private final String serviceKey;

    public TagoTrainClient(@Value("${tago.base-url}") String baseUrl,
                           // 인증키가 없어도 서버는 켜지도록 기본값을 빈 문자열로 둠
                           @Value("${tago.service-key:}") String serviceKey) {
        this.baseUrl = baseUrl;
        this.serviceKey = serviceKey;
    }

    /**
     * 도시코드 목록 (citycode, cityname)
     */
    public List<JsonNode> getCities() {
        return fetchItems("GetCtyCodeList", Map.of("numOfRows", "100", "pageNo", "1"));
    }

    /**
     * 시도별 기차역 목록 (nodeid, nodename)
     */
    public List<JsonNode> getStations(String cityCode) {
        return fetchItems("GetCtyAcctoTrainSttnList", Map.of("cityCode", cityCode, "numOfRows", "100", "pageNo", "1"));
    }

    /**
     * 출발역·도착역·날짜 기준 열차 목록
     * (trainno, traingradename, depplandtime, arrplandtime, adultcharge)
     * 결과가 많으면 페이지를 넘기며 모두 받는다.
     */
    public List<JsonNode> getTrains(String departStationId, String arriveStationId, String yyyymmdd) {
        Map<String, JsonNode> byTrainNo = new LinkedHashMap<>();

        for (int page = 1; page <= 10; page++) {
            Map<String, String> params = new LinkedHashMap<>();
            params.put("depPlaceId", departStationId);
            params.put("arrPlaceId", arriveStationId);
            params.put("depPlandTime", yyyymmdd);
            params.put("numOfRows", String.valueOf(PAGE_SIZE));
            params.put("pageNo", String.valueOf(page));

            List<JsonNode> items = fetchItems("GetStrtpntAlocFndTrainInfo", params);
            int before = byTrainNo.size();
            for (JsonNode item : items) {
                byTrainNo.putIfAbsent(item.path("trainno").asString(), item);
            }
            if (byTrainNo.size() == before || items.size() < PAGE_SIZE) {
                break; // 마지막 페이지
            }
        }
        return new ArrayList<>(byTrainNo.values());
    }

    /**
     * 공통: API를 호출해서 response.body.items.item 목록을 꺼낸다.
     */
    private List<JsonNode> fetchItems(String operation, Map<String, String> params) {
        if (serviceKey.isBlank()) {
            log.warn("tago.service-key가 없어 TAGO {} 호출을 건너뜁니다. application-local.properties를 확인하세요.", operation);
            return List.of();
        }

        StringBuilder url = new StringBuilder(baseUrl)
                .append("/").append(operation)
                .append("?serviceKey=").append(serviceKey)
                .append("&_type=json");
        params.forEach((key, value) ->
                url.append("&").append(key).append("=").append(value));

        JsonNode root = restClient.get()
                .uri(URI.create(url.toString()))
                .retrieve()
                .body(JsonNode.class);

        if (root == null) {
            return List.of();
        }

        String resultCode =
                root.path("response").path("header").path("resultCode").asString("");
        if (!"00".equals(resultCode)) {
            log.warn("TAGO {} 실패: {} {}", operation, resultCode, root.path("response").path("header").path("resultMsg").asString(""));
            return List.of();
        }

        JsonNode item = root.path("response").path("body").path("items").path("item");

        // 공공데이터포털 API는 결과가 1개면 배열이 아닌 객체로, 0개면 items가 빈 문자열("")로 온다.
        if (item.isArray()) {
            List<JsonNode> list = new ArrayList<>();
            item.forEach(list::add);
            return list;
        }

        return item.isObject() ? List.of(item) : List.of();
    }

}
