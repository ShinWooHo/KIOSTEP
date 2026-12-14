package com.example.kiostep.mission.service;

import com.example.kiostep.credit.service.CreditService;
import com.example.kiostep.member.domain.Member;
import com.example.kiostep.member.repository.MemberRepository;
import com.example.kiostep.mission.domain.GeneratedMission;
import com.example.kiostep.mission.dto.GeneratedMissionResponse;
import com.example.kiostep.mission.repository.GeneratedMissionRepository;
import java.util.List;
import java.util.concurrent.ThreadLocalRandom;
import lombok.RequiredArgsConstructor;
import org.springframework.stereotype.Service;

/**
 * F-MS03 병원 미션 만들기. 앱의 병원 연습 화면(외래 무인창구)에 있는 업무와 진료과로만 만든다.
 *
 * 업무는 네 가지다: 예약 확인(도착 알리기), 당일 접수(진료과 고르기), 진료비 수납, 처방전 발급.
 * 진료과가 여덟 개라 당일 접수에 치우치지 않도록, 먼저 업무를 고르고 그다음 진료과를 고른다.
 * 만든 미션은 정답과 함께 남겨 두어, 크레딧이 걸린 오늘의 미션을 서버가 다시 채점할 수 있게 한다(F-CR02).
 * 병원 미션은 본인 확인에서 누른 생년월일이 회원의 출생연도와 맞아야 해낸 것으로 본다.
 */
@Service
@RequiredArgsConstructor
public class HospitalMissionGenerator {

    /** 진료과: (앱의 진료과 번호, 이름). 앱의 MockHospitalData.departments와 같다. */
    private record Department(String id, String name) {}

    static final List<String> DEPARTMENT_IDS = List.of(
            "internal", "ortho", "eye", "ent", "derma", "family", "dental", "rehab");

    private static final List<Department> DEPARTMENTS = List.of(
            new Department("internal", "내과"),
            new Department("ortho", "정형외과"),
            new Department("eye", "안과"),
            new Department("ent", "이비인후과"),
            new Department("derma", "피부과"),
            new Department("family", "가정의학과"),
            new Department("dental", "치과"),
            new Department("rehab", "재활의학과"));

    /** 앱 화면에 나오는 예약 시각과 본인 부담금. 앱의 MockHospitalData와 같다. */
    private static final String APPOINTMENT_TIME = "오전 10:30";
    private static final String PATIENT_AMOUNT = "12,300원";

    /** 본인 확인은 모든 병원 미션에 있다. */
    private static final String IDENTIFY_HINT =
            "본인 확인에서는 가입할 때 적은 출생연도로 시작하는 생년월일을 누르세요.";

    private final GeneratedMissionRepository generatedMissionRepository;
    private final MemberRepository memberRepository;
    private final CreditService creditService;

    /**
     * 병원 미션 하나를 만든다.
     *
     * @param memberId 미션을 받는 회원. 로그인 없이 받으면 null
     * @param daily    오늘의 미션으로 받는 것인지. 회원이 받은 오늘의 미션만 크레딧을 준다
     */
    public GeneratedMissionResponse generateHospital(Long memberId, boolean daily) {
        Member member = memberId == null ? null
                : memberRepository.findById(memberId)
                        .orElseThrow(() -> new IllegalArgumentException("없는 회원입니다: " + memberId));
        ThreadLocalRandom random = ThreadLocalRandom.current();

        String title;
        String situation;
        String goal;
        String level = "easy";
        Integer timeLimitSec = null;
        List<String> texts;
        List<String> hints;
        GeneratedMission.HospitalAnswer answer;

        switch (random.nextInt(4)) {
            case 0 -> {
                title = "예약한 진료에 도착했어요";
                situation = "오늘 " + APPOINTMENT_TIME + "에 내과 예약이 있어요.";
                goal = "예약 내역을 확인하고 병원에 도착했다고 알려 주세요.";
                texts = List.of("예약 확인 누르기", "본인 확인하기", "도착 확인 누르기");
                hints = List.of("첫 화면에서 ‘예약 확인’을 눌러 보세요.", IDENTIFY_HINT);
                answer = new GeneratedMission.HospitalAnswer("reception", true, null);
            }
            case 1 -> {
                Department d = DEPARTMENTS.get(random.nextInt(DEPARTMENTS.size()));
                title = d.name() + " 당일 접수";
                situation = "예약 없이 병원에 왔어요.";
                goal = d.name() + "에 진료를 접수하고 대기 번호를 확인하세요.";
                texts = List.of("진료 접수 누르기", "본인 확인하기", d.name() + " 고르기");
                hints = List.of("‘진료 접수’를 누르고 본인 확인을 마친 뒤 진료과를 골라 보세요.", IDENTIFY_HINT);
                answer = new GeneratedMission.HospitalAnswer("reception", false, d.id());
            }
            case 2 -> {
                title = "진료를 마치고 카드로 수납하기";
                situation = "진료를 마치고 수납 안내를 받았어요.";
                goal = "본인 부담금 " + PATIENT_AMOUNT + "을 카드로 내고 영수증과 처방전을 받으세요.";
                level = "normal";
                timeLimitSec = 180;
                texts = List.of("진료비 수납 누르기", "본인 확인하기", "카드로 " + PATIENT_AMOUNT + " 내기");
                hints = List.of("‘진료비 수납’을 누르세요.", "카드를 넣은 뒤 회수하면 서류가 나와요.", IDENTIFY_HINT);
                answer = new GeneratedMission.HospitalAnswer("payment", false, null);
            }
            default -> {
                title = "약국에 가져갈 처방전 받기";
                situation = "수납을 마쳤어요. 약국에 제출할 처방전이 필요해요.";
                goal = "서류 발급에서 오늘의 원외 처방전 한 장을 출력하세요.";
                texts = List.of("서류 발급 누르기", "본인 확인하기", "처방전 출력 누르기");
                hints = List.of("첫 화면의 진료 후 업무에서 ‘서류 발급’을 찾아보세요.", IDENTIFY_HINT);
                answer = new GeneratedMission.HospitalAnswer("certificate", false, null);
            }
        }

        String id = "ai-hospital-" + System.currentTimeMillis() / 1000 + random.nextInt(10, 100);
        // 회원이 받은 오늘의 미션만 크레딧이 걸린다.
        boolean rewarded = daily && member != null;
        generatedMissionRepository.save(
                GeneratedMission.hospital(id, member, timeLimitSec, answer, rewarded));
        return new GeneratedMissionResponse(
                id, "hospital", null, null, title, situation, goal,
                level, timeLimitSec, hints, null, List.of(), false,
                rewarded ? creditService.dailyMissionCredit() : 0,
                null,
                new GeneratedMissionResponse.Hospital(
                        answer.service(), answer.reserved(), answer.departmentId(), texts));
    }
}
