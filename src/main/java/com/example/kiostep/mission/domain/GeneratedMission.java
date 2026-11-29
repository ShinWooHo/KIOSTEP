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

    /** 어느 카페에서 하는 미션인지(paik / mega / compose). */
    @Column(nullable = false, length = 20)
    private String brandId;

    /** 골라야 하는 주문 방법(DINE_IN / TAKE_OUT). */
    @Column(nullable = false, length = 10)
    private String dining;

    /** 제한 시간(초). 없으면 null. */
    private Integer timeLimitSec;

    /** 담아야 할 메뉴. {@link #answerOf}가 만든 글이다. */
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

    /** 메뉴 한 가지를 몇 개 담는지. temperature는 hot | iced, 온도를 고르지 않는 메뉴면 null. */
    public record Part(String menuItemId, String temperature, int quantity) {}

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
