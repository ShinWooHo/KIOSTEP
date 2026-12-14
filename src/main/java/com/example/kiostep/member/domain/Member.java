package com.example.kiostep.member.domain;

import jakarta.persistence.Column;
import jakarta.persistence.Entity;
import jakarta.persistence.GeneratedValue;
import jakarta.persistence.GenerationType;
import jakarta.persistence.Id;
import jakarta.persistence.Table;
import java.time.LocalDateTime;
import lombok.Getter;
import lombok.NoArgsConstructor;
import org.hibernate.annotations.ColumnDefault;

/**
 * F-M01 회원. 비밀번호는 원문이 아니라 BCrypt 해시만 저장한다.
 */
@Entity
@Table(name = "member")
@Getter
@NoArgsConstructor
public class Member {

    @Id
    @GeneratedValue(strategy = GenerationType.IDENTITY)
    private Long id;

    @Column(nullable = false, unique = true, length = 30)
    private String loginId;

    @Column(nullable = false, length = 100)
    private String passwordHash;

    @Column(nullable = false, length = 30)
    private String name;

    /** 출생연도. 예전에 가입한 회원은 비어 있을 수 있다. */
    private Integer birthYear;

    /** F-A01 얼굴이 출생연도와 맞는다고 확인된 적이 있는지. 지금도 유효한지는 {@link #isAgeValid}로 본다. */
    @Column(nullable = false)
    @ColumnDefault("false")
    private boolean ageVerified;

    /** F-A01 마지막으로 얼굴이 맞는다고 확인된 때. 이때부터 정해진 날수가 지나면 다시 확인해야 한다. */
    private LocalDateTime ageVerifiedAt;

    /** F-A01 얼굴을 보고 마지막으로 어림한 나이. 아직 얼굴을 확인한 적이 없으면 비어 있다. 사진은 남기지 않는다. */
    private Integer estimatedAge;

    private LocalDateTime createdAt;

    public Member(String loginId, String passwordHash, String name, Integer birthYear) {
        this.loginId = loginId;
        this.passwordHash = passwordHash;
        this.name = name;
        this.birthYear = birthYear;
        this.createdAt = LocalDateTime.now();
    }

    public void confirmAge() {
        this.ageVerified = true;
        this.ageVerifiedAt = LocalDateTime.now();
    }

    public void recordEstimatedAge(int age) {
        this.estimatedAge = age;
    }

    /**
     * F-A02 나이 확인이 지금도 유효한지. 확인한 지 [validDays]일이 지나지 않았어야 한다.
     * 유효한 회원만 크레딧을 쌓고 쓸 수 있다.
     */
    public boolean isAgeValid(LocalDateTime now, int validDays) {
        return ageVerified && ageVerifiedAt != null
                && now.isBefore(ageVerifiedAt.plusDays(validDays));
    }

    /** F-A02 확인한 적은 있지만 기한이 지나 다시 확인해야 하는지. */
    public boolean isAgeExpired(LocalDateTime now, int validDays) {
        return ageVerified && !isAgeValid(now, validDays);
    }
}
