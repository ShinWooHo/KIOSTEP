package com.example.kiostep.cinema;

import static org.junit.jupiter.api.Assertions.*;
import static org.mockito.Mockito.mock;
import static org.mockito.Mockito.when;
import static org.springframework.test.web.client.ExpectedCount.times;
import static org.springframework.test.web.client.match.MockRestRequestMatchers.*;
import static org.springframework.test.web.client.response.MockRestResponseCreators.*;

import com.example.kiostep.airport.PublicDataController;
import com.example.kiostep.cinema.CinemaService.Movie;
import com.example.kiostep.cinema.client.KobisCinemaClient;
import com.example.kiostep.cinema.config.CinemaDataImporter;
import com.example.kiostep.cinema.domain.CinemaMovie;
import com.example.kiostep.cinema.repository.CinemaMovieRepository;
import com.example.kiostep.credit.service.CreditService;
import com.example.kiostep.member.domain.Member;
import com.example.kiostep.member.repository.MemberRepository;
import com.example.kiostep.mission.repository.GeneratedMissionRepository;
import com.example.kiostep.mission.service.ExtraMissionGenerator;
import jakarta.persistence.EntityManager;
import java.net.URLDecoder;
import java.nio.charset.StandardCharsets;
import java.time.LocalDate;
import java.util.List;
import java.util.Optional;
import java.util.stream.Collectors;
import java.util.stream.IntStream;
import org.junit.jupiter.api.BeforeEach;
import org.junit.jupiter.api.Test;
import org.springframework.beans.factory.annotation.Autowired;
import org.springframework.boot.test.context.SpringBootTest;
import org.springframework.context.ApplicationContext;
import org.springframework.http.HttpStatus;
import org.springframework.http.MediaType;
import org.springframework.test.web.client.MockRestServiceServer;
import org.springframework.transaction.annotation.Transactional;
import org.springframework.web.client.RestClient;
import org.springframework.web.server.ResponseStatusException;
import tools.jackson.databind.ObjectMapper;

@SpringBootTest
@Transactional
class CinemaServiceTest {
    @Autowired CinemaMovieRepository repository;
    @Autowired CinemaService service;
    @Autowired ApplicationContext context;
    @Autowired EntityManager entityManager;

    private final RestClient.Builder builder = RestClient.builder();
    private final MockRestServiceServer server = MockRestServiceServer.bindTo(builder).build();
    private final RestClient client = builder.build();
    private final LocalDate yesterday = LocalDate.now(CinemaService.KOREA).minusDays(1);
    private CinemaDataImporter importer;

    @BeforeEach
    void setUp() {
        repository.deleteAllInBatch();
        importer = new CinemaDataImporter(new KobisCinemaClient("kobis-demo", "tmdb-demo", client), repository);
    }

    private CinemaMovie row(LocalDate day, int rank, String title) {
        return new CinemaMovie(day, new Movie(rank, title, "2026-11-10", 3500000000L,
                "kobis", "https://image.tmdb.org/t/p/w500/movie.jpg", 42, 108));
    }

    @Test
    void noKeysOrImporterRequiredForLatestStoredDayAndLiveDatabaseChanges() {
        assertTrue(context.getBeansOfType(KobisCinemaClient.class).isEmpty());
        assertTrue(context.getBeansOfType(CinemaDataImporter.class).isEmpty());
        var older = yesterday.minusDays(7);
        repository.saveAll(List.of(row(older.minusDays(1), 1, "이전 작품"),
                row(older, 8, "영화 B"), row(older, 2, "영화 A")));
        entityManager.flush();
        entityManager.clear();
        assertEquals(List.of(2, 8), service.getMovies().stream().map(Movie::rank).toList());
        var film = service.schedule().movies().getFirst();
        assertEquals("영화 A", film.title());
        assertEquals(3500000000L, film.audience());
        assertEquals("2026-11-10", film.openDate());
        assertEquals(108, film.runtimeMinutes());
        assertTrue(LocalDate.parse(film.showDate()).isAfter(older));
        repository.save(row(yesterday, 5, "새로 저장된 영화"));
        assertEquals(List.of("새로 저장된 영화"), service.getMovies().stream().map(Movie::title).toList());
        server.verify();
    }

    @Test
    void emptyDatabaseNeverFabricatesFilmsOrAnImpossibleMission() {
        var schedule = new PublicDataController(null, service).movies();
        assertTrue(schedule.movies().isEmpty());
        assertTrue(schedule.times().isEmpty());
        var generator = new ExtraMissionGenerator(null, null, null, service, null);
        var response = assertThrows(ResponseStatusException.class, () -> generator.generateCinema(null, false));
        assertEquals(HttpStatus.SERVICE_UNAVAILABLE, response.getStatusCode());
    }

    @Test
    void missingEitherKeyDoesNotCallExternalServicesOrReplaceStoredData() {
        repository.save(row(yesterday.minusDays(1), 4, "보존할 영화"));
        for (var collector : List.of(new KobisCinemaClient("kobis-demo", "", client),
                new KobisCinemaClient("", "tmdb-demo", client))) {
            new CinemaDataImporter(collector, repository).run();
        }
        assertEquals(1, repository.count());
        assertEquals("보존할 영화", service.getMovies().getFirst().title());
        server.verify();
    }

    @Test
    void failedAndEmptyImportsPreserveLastSuccessAndDoNotCacheFailure() {
        repository.save(row(yesterday.minusDays(1), 3, "지난 집계"));
        server.expect(queryParam("key", "kobis-demo")).andRespond(withStatus(HttpStatus.SERVICE_UNAVAILABLE));
        server.expect(queryParam("key", "kobis-demo")).andRespond(withSuccess("""
                {"boxOfficeResult":{"dailyBoxOfficeList":[]}}
                """, MediaType.APPLICATION_JSON));
        server.expect(queryParam("key", "kobis-demo")).andRespond(withSuccess("""
                {"boxOfficeResult":{"dailyBoxOfficeList":[
                 {"rank":"1","movieNm":"영화 A","openDt":"2026-12-03"},
                 {"rank":"2","movieNm":"영화 B","openDt":"2026-12-03"}]}}
                """, MediaType.APPLICATION_JSON));
        server.expect(queryParam("api_key", "tmdb-demo")).andRespond(withSuccess("""
                {"results":[{"title":"영화 A","release_date":"2026-12-03","poster_path":"/a.jpg"},
                            {"title":"영화 B","release_date":"2026-12-03","poster_path":"/b.jpg"}]}
                """, MediaType.APPLICATION_JSON));
        server.expect(queryParam("api_key", "tmdb-demo")).andRespond(withStatus(HttpStatus.TOO_MANY_REQUESTS));
        for (int i = 0; i < 3; i++) {
            importer.run();
            assertEquals(1, repository.count());
            assertEquals("지난 집계", service.schedule().movies().getFirst().title());
        }
        server.verify();
    }

    @Test
    void missingPosterAndDifferentEditionAreRemovedWithoutRenumbering() {
        String rows = IntStream.rangeClosed(1, 10).mapToObj(i -> """
                {"rank":"%d","movieNm":"영화%d 특별판","openDt":"2026-11-10","audiAcc":"1500"}
                """.formatted(i, i)).collect(Collectors.joining(","));
        server.expect(queryParam("key", "kobis-demo")).andRespond(withSuccess(
                "{\"boxOfficeResult\":{\"dailyBoxOfficeList\":[" + rows + "]}}", MediaType.APPLICATION_JSON));
        server.expect(times(10), queryParam("api_key", "tmdb-demo")).andRespond(request -> {
            String name = URLDecoder.decode(request.getURI().getRawQuery(), StandardCharsets.UTF_8)
                    .split("&")[0].substring("query=".length());
            String path = name.equals("영화7 특별판") ? "null" : "\"/poster.jpg\"";
            String title = name.equals("영화9 특별판") ? "영화9" : name;
            return withSuccess("""
                    {"results":[{"title":"%s","release_date":"2026-11-10","poster_path":%s}]}
                    """.formatted(title, path), MediaType.APPLICATION_JSON).createResponse(request);
        });
        importer.run();
        var response = new PublicDataController(null, service).movies();
        assertEquals(List.of(1, 2, 3, 4, 5, 6, 8, 10), response.movies().stream().map(CinemaSchedule.Film::rank).toList());
        assertTrue(response.movies().stream().allMatch(m -> m.posterUrl() != null && "kobis".equals(m.source())));
        assertFalse(response.times().isEmpty());
        assertEquals(response.movies().stream().flatMap(m -> m.screenings().stream())
                .filter(CinemaSchedule.Screening::available).map(CinemaSchedule.Screening::time)
                .distinct().sorted().toList(), response.times());
        server.verify();
    }

    @Test
    void screenAndBothMissionTypesShareTheOnlyConfirmedFilm() {
        server.expect(queryParam("key", "kobis-demo")).andRespond(withSuccess("""
                {"boxOfficeResult":{"dailyBoxOfficeList":[
                  {"rank":"1","movieNm":"동명","openDt":"2026-11-10"},
                  {"rank":"2","movieNm":"영화: 특별판","openDt":"2026-11-10"},
                  {"rank":"3","movieNm":"다른 날","openDt":"2026-11-10"}]}}
                """, MediaType.APPLICATION_JSON));
        server.expect(times(3), queryParam("api_key", "tmdb-demo")).andRespond(withSuccess("""
                {"results":[
                  {"title":"동명","release_date":"2026-11-10","poster_path":"/a.jpg"},
                  {"title":"동명","release_date":"2026-11-10","poster_path":"/b.jpg"},
                  {"title":"영화 특별판","release_date":"2026-11-10","poster_path":"/c.jpg"},
                  {"title":"다른 날","release_date":"2026-11-11","poster_path":"/d.jpg"}]}
                """, MediaType.APPLICATION_JSON));
        importer.run();
        var members = mock(MemberRepository.class);
        when(members.findById(1L)).thenReturn(Optional.of(mock(Member.class)));
        var generator = new ExtraMissionGenerator(mock(GeneratedMissionRepository.class),
                members, mock(CreditService.class), service, null);
        var daily = generator.generateCinema(1L, true);
        var screen = new PublicDataController(null, service).movies();
        assertEquals(List.of("영화: 특별판"), screen.movies().stream().map(CinemaSchedule.Film::title).toList());
        assertEquals("영화: 특별판", daily.extra().spec().get("movie"));
        var spec = daily.extra().spec();
        var film = screen.movies().getFirst();
        assertEquals(film.showDate(), spec.get("showDate"));
        assertEquals(film.hall(), spec.get("hall"));
        var session = film.screenings().stream().filter(s -> s.time().equals(spec.get("time")))
                .findFirst().orElseThrow();
        assertTrue(session.available());
        assertEquals(session.total((int) spec.get("adults"), (int) spec.get("teens"), (int) spec.get("seniors")),
                spec.get("totalPrice"));
        assertEquals("영화: 특별판", generator.generateCinema(null, false).extra().spec().get("movie"));
        server.verify();
    }

    @Test
    void fullApiIncludesRuntimeTimesPricesAndNoInternalIdentifiers() {
        var builder = RestClient.builder();
        var server = MockRestServiceServer.bindTo(builder).build();
        server.expect(queryParam("key", "demo-kobis")).andRespond(withSuccess("""
                {"boxOfficeResult":{"dailyBoxOfficeList":[
                 {"rank":"2","movieNm":"영화 A","openDt":"2026-12-03","audiAcc":"500"}]}}
                """, MediaType.APPLICATION_JSON));
        server.expect(queryParam("api_key", "demo-tmdb")).andRespond(withSuccess("""
                {"results":[{"id":42,"title":"영화 A","release_date":"2026-12-03","poster_path":"/a.jpg"}]}
                """, MediaType.APPLICATION_JSON));
        server.expect(requestTo("https://api.themoviedb.org/3/movie/42?language=ko-KR&api_key=demo-tmdb"))
                .andRespond(withSuccess("{\"id\":42,\"runtime\":88}", MediaType.APPLICATION_JSON));
        var collector = new KobisCinemaClient("demo-kobis", "demo-tmdb", builder.build());
        var importer = new CinemaDataImporter(collector, repository);
        importer.run();
        importer.run(); // 같은 집계일은 다시 수집하지 않는다.
        assertEquals(1, repository.count());
        var controller = new PublicDataController(null, service);
        var mapper = new ObjectMapper();
        var json = mapper.writeValueAsString(controller.movies());
        var film = mapper.readTree(json).path("movies").get(0);
        assertEquals(88, film.path("runtimeMinutes").asInt());
        assertFalse(film.path("runtimeEstimated").asBoolean(true));
        assertEquals("11:28", film.path("screenings").get(0).path("endTime").asString());
        assertEquals(7000, film.path("screenings").get(0).path("seniorPrice").asInt());
        assertFalse(json.contains("demo-"));
        assertFalse(json.contains("tmdbId"));
        assertFalse(json.contains("missionEligible"));
        assertFalse(controller.movies().missionChoices().isEmpty());
        server.verify();
    }
}
