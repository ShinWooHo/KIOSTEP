package com.example.kiostep.mission.domain;

import com.example.kiostep.member.domain.Member;
import jakarta.persistence.Column;
import jakarta.persistence.Entity;
import jakarta.persistence.FetchType;
import jakarta.persistence.Id;
import jakarta.persistence.JoinColumn;
import jakarta.persistence.ManyToOne;
import jakarta.persistence.Table;
import java.time.LocalDateTime;
import java.util.List;
import java.util.Map;
import java.util.TreeMap;
import java.util.stream.Collectors;
import lombok.Getter;
import lombok.NoArgsConstructor;

/**
 * F-MS03 서버가 만든 미션과 그 정답.
 * 크레딧이 걸린 오늘의 미션은 앱이 "성공"이라고 보내도, 여기 남긴 정답과 실제 주문을 서버가 다시 맞춰 본다(F-CR02).
 */
@Entity
@Table(name = "generated_mission")
@Getter
@NoArgsConstructor
public class GeneratedMission {

    /** 미션 번호(예: ai-cafe-179535416412). */
    @Id
    @Column(length = 30)
    private String id;

    /** 이 미션을 받은 회원. 로그인 없이 받았으면 null. */
    @ManyToOne(fetch = FetchType.LAZY)
    @JoinColumn(name = "member_id")
    private Member member;

    /** 어느 카페에서 하는 미션인지(paik / mega / compose). 기차 미션이면 train. */
    @Column(nullable = false, length = 20)
    private String brandId;

    /** 골라야 하는 주문 방법(DINE_IN / TAKE_OUT). 기차 미션이면 train. */
    @Column(nullable = false, length = 10)
    private String dining;

    /** 제한 시간(초). 없으면 null. */
    private Integer timeLimitSec;

    /** 카페: 담아야 할 메뉴({@link #answerOf}가 만든 글). 기차: 사야 할 표({@link TrainAnswer#text}). */
    @Column(nullable = false, length = 300)
    private String answer;

    /** 오늘의 미션으로 받은 것인지. 오늘의 미션만 크레딧을 준다. */
    private boolean daily;

    private LocalDateTime createdAt;

    public GeneratedMission(String id, Member member, String brandId, String dining,
                            Integer timeLimitSec, String answer, boolean daily) {
        this.id = id;
        this.member = member;
        this.brandId = brandId;
        this.dining = dining;
        this.timeLimitSec = timeLimitSec;
        this.answer = answer;
        this.daily = daily;
        this.createdAt = LocalDateTime.now();
    }

    /** 기차 미션은 카페가 없어 [brandId]와 [dining] 자리에 이 값을 적는다. */
    public static final String TRAIN = "train";

    /** 기차 미션인지. 기차 미션의 [answer]는 {@link TrainAnswer#text}가 만든 글이다. */
    public boolean isTrain() {
        return TRAIN.equals(brandId);
    }

    /** 기차 미션을 남긴다. 정답은 사야 할 표다. */
    public static GeneratedMission train(String id, Member member, Integer timeLimitSec,
                                         TrainAnswer answer, boolean daily) {
        return new GeneratedMission(id, member, TRAIN, TRAIN, timeLimitSec, answer.text(), daily);
    }

    /**
     * 기차 미션의 정답(사야 할 표).
     *
     * @param dayOffset        미션을 받은 날로부터 며칠 뒤 표인지
     * @param kind             fast | normal. 아무거나 괜찮으면 null
     * @param departBeforeHour 이 시각(시)보다 먼저 떠나야 한다. 아무 때나 괜찮으면 null
     * @param departure        출발역 이름(미션을 하는 '지금 계신 곳')
     * @param departTime       타야 하는 열차가 떠나는 시각("09:12"). 시각을 정하지 않았으면 null
     * @param departFromHour   이 시각(시)이나 그 뒤에 떠나야 한다(12면 낮 12시 정각부터). 아무 때나 괜찮으면 null
     * @param pay              써야 하는 결제 수단(card | phone | coupon). 아무거나 괜찮으면 null
     */
    public record TrainAnswer(String arrival, int dayOffset, int adults, int children, int seniors,
                              String kind, Integer departBeforeHour, String departure,
                              String departTime, Integer departFromHour, String pay) {

        /** 출발역을 적지 않던 때의 미션은 서울에서 떠났다. */
        public static final String OLD_DEPARTURE = "서울";

        /** 예: "대전|1|1|0|0|fast|12|부산|-|-|card"(낮 12시 전, 카드), "대전|1|1|0|0|-|-|부산|-|12|phone"(낮 12시 이후, 휴대폰) */
        public String text() {
            return String.join("|", arrival, String.valueOf(dayOffset), String.valueOf(adults),
                    String.valueOf(children), String.valueOf(seniors),
                    kind == null ? "-" : kind,
                    departBeforeHour == null ? "-" : String.valueOf(departBeforeHour),
                    departure,
                    departTime == null ? "-" : departTime,
                    departFromHour == null ? "-" : String.valueOf(departFromHour),
                    pay == null ? "-" : pay);
        }

        /**
         * {@link #text}가 만든 글을 읽는다. 출발역이 없는 예전 글(7칸)은 서울 출발로,
         * 출발 시각이 없는 글(8칸)은 시각을 정하지 않은 것으로,
         * "몇 시 이후"가 없는 글(9칸)은 그 조건이 없는 것으로,
         * 결제 수단이 없는 글(10칸)은 아무 수단으로 내도 되는 것으로 읽는다.
         */
        public static TrainAnswer parse(String text) {
            String[] p = text.split("\\|");
            return new TrainAnswer(p[0], Integer.parseInt(p[1]), Integer.parseInt(p[2]),
                    Integer.parseInt(p[3]), Integer.parseInt(p[4]),
                    "-".equals(p[5]) ? null : p[5],
                    "-".equals(p[6]) ? null : Integer.valueOf(p[6]),
                    p.length > 7 ? p[7] : OLD_DEPARTURE,
                    p.length > 8 && !"-".equals(p[8]) ? p[8] : null,
                    p.length > 9 && !"-".equals(p[9]) ? Integer.valueOf(p[9]) : null,
                    p.length > 10 && !"-".equals(p[10]) ? p[10] : null);
        }
    }

    /**
     * 패스트푸드·영화관·공항 미션인지. 이 미션들은 [brandId]와 [dining] 자리에 업종 이름
     * (fastfood / cinema / airport)을 적고, [answer]는 앱이 보낸 '한 일'과 글자 그대로 견준다.
     */
    public boolean isExtra() {
        return brandId != null && brandId.equals(dining)
                && ("fastfood".equals(brandId) || "cinema".equals(brandId) || "airport".equals(brandId));
    }

    /** 패스트푸드·영화관·공항 미션을 남긴다. [type]은 업종 이름, [answer]는 "값|값|값" 한 줄 정답. */
    public static GeneratedMission extra(String id, Member member, String type, Integer timeLimitSec,
                                         String answer, boolean daily) {
        return new GeneratedMission(id, member, type, type, timeLimitSec, answer, daily);
    }

    /** 병원 미션은 카페가 없어 [brandId]와 [dining] 자리에 이 값을 적는다. */
    public static final String HOSPITAL = "hospital";

    /** 병원 미션인지. 병원 미션의 [answer]는 {@link HospitalAnswer#text}가 만든 글이다. */
    public boolean isHospital() {
        return HOSPITAL.equals(brandId);
    }

    /** 병원 미션을 남긴다. 정답은 해야 할 병원 업무다. */
    public static GeneratedMission hospital(String id, Member member, Integer timeLimitSec,
                                            HospitalAnswer answer, boolean daily) {
        return new GeneratedMission(
                id, member, HOSPITAL, HOSPITAL, timeLimitSec, answer.text(), daily);
    }

    /**
     * 병원 미션의 정답(해야 할 업무).
     *
     * @param service      reception(접수) | payment(수납) | certificate(서류 발급)
     * @param reserved     예약 확인으로 들어가야 하는지(접수일 때만 뜻이 있다)
     * @param departmentId 접수할 진료과. 진료과를 고르지 않는 업무면 null
     */
    public record HospitalAnswer(String service, boolean reserved, String departmentId) {

        /** 예: "reception|0|eye", 진료과가 없으면 "payment|0|-" */
        public String text() {
            return String.join("|", service, reserved ? "1" : "0",
                    departmentId == null ? "-" : departmentId);
        }

        public static HospitalAnswer parse(String text) {
            String[] p = text.split("\\|");
            return new HospitalAnswer(p[0], "1".equals(p[1]), "-".equals(p[2]) ? null : p[2]);
        }
    }

    /** 메뉴 한 가지를 몇 개 담는지. temperature는 hot | iced, 온도를 고르지 않는 메뉴면 null. */
    public record Part(String menuItemId, String temperature, int quantity) {}

    /** 카페 정답에서 담을 메뉴와 결제 수단을 가르는 글자. 메뉴 번호에는 쓰이지 않는다. */
    private static final String PAY_MARK = "@";

    /**
     * 카페 미션의 정답 글. 담아야 할 메뉴 뒤에 결제 수단을 붙인다.
     * 예: "mega-americano|iced=2;mega-potato|-=1@phone"
     */
    public static String cafeAnswer(List<Part> parts, String pay) {
        return pay == null ? answerOf(parts) : answerOf(parts) + PAY_MARK + pay;
    }

    /** 카페 정답에서 담아야 할 메뉴만({@link #answerOf}가 만든 글). */
    public String cafeMenuAnswer() {
        int at = answer.lastIndexOf(PAY_MARK);
        return at < 0 ? answer : answer.substring(0, at);
    }

    /** 카페 정답의 결제 수단(card | phone | coupon). 결제 수단을 정하지 않은 예전 미션이면 null. */
    public String cafePay() {
        int at = answer.lastIndexOf(PAY_MARK);
        return at < 0 ? null : answer.substring(at + PAY_MARK.length());
    }

    /**
     * 담은 메뉴를 순서와 상관없이 견줄 수 있는 글로 바꾼다. 같은 메뉴·같은 온도는 수량을 합친다.
     * 예: "mega-americano|iced=2;mega-potato|-=1"
     */
    public static String answerOf(List<Part> parts) {
        Map<String, Integer> counts = new TreeMap<>();
        for (Part p : parts) {
            String key = p.menuItemId() + "|" + (p.temperature() == null ? "-" : p.temperature());
            counts.merge(key, p.quantity(), Integer::sum);
        }
        return counts.entrySet().stream()
                .map(e -> e.getKey() + "=" + e.getValue())
                .collect(Collectors.joining(";"));
    }
}
