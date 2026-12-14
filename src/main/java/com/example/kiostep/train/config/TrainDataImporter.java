package com.example.kiostep.train.config;

import com.example.kiostep.train.client.TagoTrainClient;
import com.example.kiostep.train.domain.TrainCity;
import com.example.kiostep.train.domain.TrainSchedule;
import com.example.kiostep.train.domain.TrainStation;
import com.example.kiostep.train.repository.TrainCityRepository;
import com.example.kiostep.train.repository.TrainScheduleRepository;
import com.example.kiostep.train.repository.TrainStationRepository;
import lombok.RequiredArgsConstructor;
import org.springframework.beans.factory.annotation.Value;
import lombok.extern.slf4j.Slf4j;
import org.springframework.boot.CommandLineRunner;
import org.springframework.boot.autoconfigure.condition.ConditionalOnProperty;
import org.springframework.stereotype.Component;
import tools.jackson.databind.JsonNode;
import java.time.LocalDate;
import java.time.LocalDateTime;
import java.time.format.DateTimeFormatter;
import java.util.ArrayList;
import java.util.List;

@Slf4j
@Component
@RequiredArgsConstructor
@ConditionalOnProperty(name = "tago.import-on-start", havingValue = "true")
public class TrainDataImporter implements CommandLineRunner {

    private static final DateTimeFormatter API_DATE = DateTimeFormatter.ofPattern("yyyyMMdd");
    private static final DateTimeFormatter API_DATE_TIME = DateTimeFormatter.ofPattern("yyyyMMddHHmmss");

    /**
     * 역 목록을 받을 시·도 (서울, 부산, 대주, 광주, 대전, 경기, 강원)
     */
    private static final List<String> TARGET_CITY_CODES = List.of("11", "21", "22", "24", "25", "31", "32");

    /**
     * 앱 첫 화면에서 보여 줄 주요역 (이 순서가 sort_order)
     */
    private static final List<String> MAJOR_STATION_NAMES = List.of("서울", "용산", "수원", "대전", "동대구", "부산", "광주송정", "강릉");

    private final TagoTrainClient tagoTrainClient;
    private final TrainCityRepository trainCityRepository;
    private final TrainStationRepository trainStationRepository;
    private final TrainScheduleRepository trainScheduleRepository;

    /**
     * 오늘부터 며칠까지 시간표를 받는지 (application.properties 기본 3일)
     */
    @Value("${tago.import-days:3}")
    private int importDays;

    @Override
    public void run(String... args) throws Exception {
        log.info("TAGO 열차정보 가져오기 시작 ({}일치)", importDays);
        // 가져오기가 실패해도 서버(다른 기능)는 계속 떠 있어야 함
        try {
            importCities();
            List<TrainStation> majors = importStations();
            importSchedules(majors);
            log.info("TAGO 열차정보 가져오기 끝");
        } catch (InterruptedException e) {
            Thread.currentThread().interrupt();
        } catch (Exception e) {
            log.error("TAGO 열차정보 가져오기 실패 — 서버는 계속 실행", e);
        }
    }

    /**
     * 1) 시·도
     */
    private void importCities() {
        List<TrainCity> cities = new ArrayList<>();
        for (JsonNode node : tagoTrainClient.getCities()) {
            cities.add(new TrainCity(node.path("citycode").asString(), node.path("cityname").asString()));
        }
        trainCityRepository.saveAll(cities);
        log.info("시·도 {}개 저장", cities.size());
    }

    /**
     * 2) 기차역· 주요역 목록을 돌려줌
     */
    private List<TrainStation> importStations() throws InterruptedException {
        List<TrainStation> stations = new ArrayList<>();
        List<TrainStation> majors = new ArrayList<>();

        for (String cityCode : TARGET_CITY_CODES) {
            for (JsonNode node : tagoTrainClient.getStations(cityCode)) {
                String name = node.path("nodename").asString();
                int majorIndex = MAJOR_STATION_NAMES.indexOf(name);

                TrainStation station = TrainStation.builder()
                        .id(node.path("nodeid").asString())
                        .name(name)
                        .cityCode(cityCode)
                        .major(majorIndex >= 0)
                        .sortOrder(majorIndex >= 0 ? majorIndex + 1 : 100)
                        .build();

                stations.add(station);
                if (station.isMajor()) {
                    majors.add(station);
                }
            }
            Thread.sleep(100); // 연속 호출 간격
        }

        trainStationRepository.saveAll(stations);
        log.info("역 {}개 저장 (주요역 {}개: {})", stations.size(), majors.size(), majors.stream().map(TrainStation::getName).toList());
        return majors;
    }

    /**
     * 3) 시간표: 주요역끼리 모든 구간 * importDays일
     */
    private void importSchedules(List<TrainStation> majors) throws InterruptedException {
        LocalDate today = LocalDate.now();
        int saved = 0;

        for (int day = 0; day < importDays; day++) {
            LocalDate runDate = today.plusDays(day);

            for (TrainStation depart : majors) {
                for (TrainStation arrive : majors) {
                    if (depart.getId().equals(arrive.getId())) {
                        continue;
                    }

                    List<TrainSchedule> schedules = new ArrayList<>();
                    java.util.Set<String> seenTrainNos = new java.util.HashSet<>();
                    for (JsonNode node : tagoTrainClient.getTrains(depart.getId(), arrive.getId(), runDate.format(API_DATE))) {
                        String trainNo = node.path("trainno").asString();

                        // 09로 시작하는 번호는 같은 시간의 연결 열차라 화면에서 중복으로 보여 건너 뜀

                        if (trainNo.startsWith("09")) {
                            continue;
                        }

                        if (!seenTrainNos.add(trainNo) || trainScheduleRepository.existsByRunDateAndTrainNoAndDepartStationIdAndArriveStationId(runDate, trainNo, depart.getId(), arrive.getId())) {
                            continue;
                        }

                        // API가 가끔 '20261216999999'처럼 잘못된 시각을 보내므로 그런 열차는 건너 뜀
                        LocalDateTime departAt;
                        LocalDateTime arriveAt;
                        try {
                            departAt = LocalDateTime.parse(node.path("depplandtime").asString(), API_DATE_TIME);
                            arriveAt = LocalDateTime.parse(node.path("arrplandtime").asString(), API_DATE_TIME);
                        } catch (java.time.format.DateTimeParseException e) {
                            log.warn("잘못된 시각이라 건너 뜀: 열차 {} ({} → {})", trainNo, depart.getName(), arrive.getName());
                            continue;
                        }

                        schedules.add(TrainSchedule.builder()
                                .runDate(runDate)
                                .trainNo(trainNo)
                                .trainGrade(node.path("traingradename").asString())
                                .departStationId(depart.getId())
                                .arriveStationId(arrive.getId())
                                .departAt(departAt)
                                .arriveAt(arriveAt)
                                .adultPrice(Integer.parseInt(node.path("adultcharge").asString("0")))
                                .seatsLeft(fakeSeatsLeft(trainNo, runDate))
                                .build());
                    }
                    trainScheduleRepository.saveAll(schedules);
                    saved += schedules.size();
                    Thread.sleep(100); // 연속 호출 간격

                }
            }

            log.info("{} 시간표 저장 완료 (누적 {}건)", runDate, saved);
        }
    }

    /**
     * API에 남은 좌석 정보가 없어서 연습용 값을 만든다.
     * 같은 열차·날짜는 항상 같은 값이 나오고, 10개 중 1개꼴로 0(매진)이 됨
     */
    private int fakeSeatsLeft(String trainNo, LocalDate runDate) {
        int hash = Math.abs((trainNo + runDate).hashCode());
        return hash % 10 == 0 ? 0 : hash % 40 + 1;
    }
}
