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

    /** F-A01 얼굴이 출생연도와 맞는다고 확인됐는지. 확인된 회원만 크레딧을 쌓을 수 있다. */
    @Column(nullable = false)
    @ColumnDefault("false")
    private boolean ageVerified;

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
    }

    public void recordEstimatedAge(int age) {
        this.estimatedAge = age;
    }
}
