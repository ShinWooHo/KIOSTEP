package com.example.kiostep.member.domain;

import jakarta.persistence.Column;
import jakarta.persistence.Entity;
import jakarta.persistence.GeneratedValue;
import jakarta.persistence.GenerationType;
import jakarta.persistence.Id;
import jakarta.persistence.Table;
import java.time.LocalDate;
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

    /** 생년월일(주민등록번호 앞자리로 받음). 병원 본인 확인에서 누른 생년월일과 맞춰 본다. 예전 회원은 비어 있다. */
    private LocalDate birthDate;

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

    public Member(String loginId, String passwordHash, String name, LocalDate birthDate) {
        this(loginId, passwordHash, name, birthDate.getYear());
        this.birthDate = birthDate;
    }

    /**
     * 가입 직후 얼굴 확인에서 '생년월일 고치기'를 골랐을 때. 출생연도가 바뀌므로
     * 전에 받은 나이 확인은 지운다(새 생년월일로 다시 확인해야 한다).
     */
    public void changeBirthDate(LocalDate birthDate) {
        this.birthDate = birthDate;
        this.birthYear = birthDate.getYear();
        this.ageVerified = false;
        this.ageVerifiedAt = null;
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
