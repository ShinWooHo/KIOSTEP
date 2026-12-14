package com.example.kiostep.mission.service;

import com.example.kiostep.cafe.domain.CafeOrder;
import com.example.kiostep.cafe.repository.CafeOrderRepository;
import com.example.kiostep.credit.service.CreditService;
import com.example.kiostep.member.domain.Member;
import com.example.kiostep.member.repository.MemberRepository;
import com.example.kiostep.mission.domain.GeneratedMission;
import com.example.kiostep.mission.domain.MissionResult;
import com.example.kiostep.mission.domain.MissionStepLog;
import com.example.kiostep.mission.dto.MissionResultRequest;
import com.example.kiostep.mission.dto.MissionResultResponse;
import com.example.kiostep.mission.repository.GeneratedMissionRepository;
import com.example.kiostep.mission.repository.MissionResultRepository;
import java.time.LocalDate;
import java.util.List;
import java.util.Map;
import java.util.stream.Collectors;
import com.example.kiostep.mission.repository.MissionStepLogRepository;
import lombok.RequiredArgsConstructor;
import org.springframework.stereotype.Service;
import org.springframework.transaction.annotation.Transactional;

/**
 * 미션 서비스.
 * F-MS01 미션 결과 저장 / F-MS02 회원별 미션 기록 조회 / F-CR02 오늘의 미션 크레딧.
 */
@Service
@RequiredArgsConstructor
public class MissionService {

    private final MissionResultRepository resultRepository;
    private final GeneratedMissionRepository generatedMissionRepository;
    private final MemberRepository memberRepository;
    private final CafeOrderRepository orderRepository;
    private final CreditService creditService;
    private final MissionStepLogRepository stepLogRepository;

    /**
     * F-MS01 미션 결과 저장. 회원·주문 번호가 오면 실제로 있는지 확인하고 연결한다.
     * F-CR02 오늘의 미션을 정말 해냈으면 크레딧을 준다(하루 한 번, 나이 확인이 유효한 회원만).
     */
    @Transactional
    public MissionResultResponse saveResult(MissionResultRequest request) {
        Member member = request.memberId() == null ? null
                : memberRepository.findById(request.memberId())
                .orElseThrow(() -> new IllegalArgumentException(
                        "없는 회원입니다: " + request.memberId()));
        CafeOrder order = request.cafeOrderId() == null ? null
                : orderRepository.findById(request.cafeOrderId())
                .orElseThrow(() -> new IllegalArgumentException(
                        "없는 주문입니다: " + request.cafeOrderId()));

        // 성공한 기록에는 실패 이유를 남기지 않는다.
        String failReason = request.success() ? null : request.failReason();

        MissionResult result = resultRepository.save(new MissionResult(
                member, request.missionId(), request.businessType(),
                request.success(), request.elapsedSec(), failReason, order, request.inputMode(),
                request.missionTitle(), request.missionGoal(), request.placeName()));

        // 단계 기록은 보낸 순서대로 1, 2, 3... 번호를 붙여 저장한다.
        List<MissionResultRequest.Step> steps =
                request.steps() == null ? List.of() : request.steps();
        for (int i = 0; i < steps.size(); i++) {
            MissionResultRequest.Step s = steps.get(i);
            stepLogRepository.save(new MissionStepLog(
                    result, i + 1, s.name(), s.durationMs(), s.mistakeCount(),
                    s.touchCount(), s.voiceTry(), s.voiceOk()));
        }

        if (!request.success() || !solvedDailyMission(request, member, order)) {
            return MissionResultResponse.from(result);
        }
        CreditService.Reward reward = creditService.rewardDailyMission(member.getId());
        return MissionResultResponse.from(
                result, reward.name(),
                reward == CreditService.Reward.EARNED ? creditService.dailyMissionCredit() : 0);
    }

    /**
     * 크레딧을 줄 만한 결과인지 서버가 직접 확인한다. 앱이 보낸 "성공"만 믿지 않는다.
     * 이 회원이 오늘 받은 오늘의 미션이고, 제한 시간 안이며,
     * 카페는 이 회원의 주문이, 기차는 산 표가, 병원은 한 업무와 본인 확인이 미션의 정답과 맞아야 한다.
     * 미션이 결제 수단을 정했으면 그 수단으로 냈어야 한다(결제 수단을 보내지 않는 예전 앱은 보지 않는다).
     */
    private boolean solvedDailyMission(MissionResultRequest request, Member member, CafeOrder order) {
        if (member == null) {
            return false;
        }
        GeneratedMission mission = generatedMissionRepository.findById(request.missionId()).orElse(null);
        if (mission == null || !mission.isDaily()
                || mission.getMember() == null
                || !mission.getMember().getId().equals(member.getId())
                || !mission.getCreatedAt().toLocalDate().equals(LocalDate.now())) {
            return false;
        }
        if (mission.getTimeLimitSec() != null && request.elapsedSec() > mission.getTimeLimitSec()) {
            return false;
        }
        if (mission.isTrain()) {
            return boughtRightTicket(mission, request.train());
        }
        if (mission.isHospital()) {
            return didRightVisit(mission, request.hospital(), member);
        }
        if (mission.isExtra()) {
            // 패스트푸드·영화관·공항: 앱이 보낸 '한 일'이 남겨 둔 정답과 글자 그대로 같아야 한다.
            return sameExtraAnswer(mission.getAnswer(), request.answer());
        }
        if (order == null || order.getMember() == null
                || !order.getMember().getId().equals(member.getId())) {
            return false;
        }
        String ordered = GeneratedMission.answerOf(order.getLines().stream()
                .map(l -> new GeneratedMission.Part(
                        l.getMenuItemId(), l.getTemperature(), l.getQuantity()))
                .toList());
        String wantPay = mission.cafePay();
        return order.getDining().name().equals(mission.getDining())
                && ordered.equals(mission.cafeMenuAnswer())
                && (wantPay == null || request.pay() == null || wantPay.equals(request.pay()));
    }

    /**
     * 패스트푸드·영화관·공항에서 한 일이 정답과 같은지.
     * 정답의 마지막 칸이 결제 수단일 때, 결제 수단을 보내지 않는 예전 앱의 답(마지막 칸이 없는 글)도 받아 준다.
     * 다른 결제 수단을 적어 보낸 답은 받지 않는다.
     */
    static boolean sameExtraAnswer(String want, String did) {
        if (did == null) {
            return false;
        }
        if (want.equals(did)) {
            return true;
        }
        int cut = want.lastIndexOf('|');
        return cut > 0 && MissionPay.isCode(want.substring(cut + 1))
                && want.substring(0, cut).equals(did);
    }

    /**
     * 산 기차표가 미션의 정답과 맞는지. 출발역·도착역·날짜·인원은 똑같아야 하고,
     * 열차 종류와 출발 시각은 미션이 정했을 때만 본다(앱의 채점 기준과 같다).
     * 출발역을 보내지 않는 예전 앱은 늘 서울에서 떠났으므로 서울로 본다.
     * 미션이 떠나는 시각을 정했으면 그 시각의 열차여야 한다(시각을 보내지 않는 예전 앱은 시만 본다).
     * 미션이 결제 수단을 정했으면 그 수단으로 냈어야 한다(결제 수단을 보내지 않는 예전 앱은 보지 않는다).
     */
    private static boolean boughtRightTicket(GeneratedMission mission,
                                             MissionResultRequest.TrainTicket ticket) {
        if (ticket == null) {
            return false;
        }
        GeneratedMission.TrainAnswer want = GeneratedMission.TrainAnswer.parse(mission.getAnswer());
        LocalDate day = mission.getCreatedAt().toLocalDate().plusDays(want.dayOffset());
        String departure = ticket.departure() == null
                ? GeneratedMission.TrainAnswer.OLD_DEPARTURE : ticket.departure();
        return want.departure().equals(departure)
                && want.arrival().equals(ticket.arrival())
                && day.equals(ticket.date())
                && want.adults() == ticket.adults()
                && want.children() == ticket.children()
                && want.seniors() == ticket.seniors()
                && (want.kind() == null || want.kind().equals(ticket.kind()))
                && (want.departBeforeHour() == null || ticket.departHour() < want.departBeforeHour())
                && (want.departFromHour() == null || ticket.departHour() >= want.departFromHour())
                && (want.departTime() == null || leavesAt(want.departTime(), ticket))
                && (want.pay() == null || ticket.pay() == null || want.pay().equals(ticket.pay()));
    }

    /** 산 표의 열차가 [time]("09:12")에 떠나는지. */
    private static boolean leavesAt(String time, MissionResultRequest.TrainTicket ticket) {
        return ticket.departTime() != null
                ? time.equals(ticket.departTime())
                : Integer.parseInt(time.substring(0, 2)) == ticket.departHour();
    }

    /**
     * 병원에서 한 일이 미션의 정답과 맞는지. 업무와 예약 여부가 같아야 하고,
     * 진료과는 미션이 정했을 때만 본다(앱의 채점 기준과 같다).
     * 본인 확인에서 누른 생년월일이 가입할 때 적은 생년월일과 같아야 한다.
     */
    private static boolean didRightVisit(GeneratedMission mission,
                                         MissionResultRequest.HospitalVisit visit, Member member) {
        if (visit == null || member.getBirthYear() == null) {
            return false;
        }
        GeneratedMission.HospitalAnswer want =
                GeneratedMission.HospitalAnswer.parse(mission.getAnswer());
        return want.service().equals(visit.service())
                && want.reserved() == visit.reserved()
                && (want.departmentId() == null || want.departmentId().equals(visit.departmentId()))
                && rightBirth(visit, member);
    }

    /**
     * 본인 확인에서 누른 생년월일이 회원의 것과 맞는지. 생년월일을 적고 가입한 회원은 6자리가 모두 같아야 하고,
     * 출생연도만 있는 예전 회원(또는 6자리를 보내지 않는 예전 앱)은 앞 두 자리만 본다.
     */
    private static boolean rightBirth(MissionResultRequest.HospitalVisit visit, Member member) {
        if (member.getBirthDate() != null && visit.birth() != null) {
            return member.getBirthDate().format(YYMMDD).equals(visit.birth());
        }
        return member.getBirthYear() % 100 == visit.birthYy();
    }

    private static final java.time.format.DateTimeFormatter YYMMDD =
            java.time.format.DateTimeFormatter.ofPattern("yyMMdd");

    /** F-MS02 한 회원의 미션 기록을 최근 것부터, 단계별 기록과 함께 돌려준다. */
    @Transactional(readOnly = true)
    public List<MissionResultResponse> getResults(Long memberId) {
        List<MissionResult> results = resultRepository.findByMemberIdOrderByIdDesc(memberId);
        if (results.isEmpty()) {
            return List.of();
        }
        // 단계 기록은 한 번에 읽어 미션 기록마다 나눈다.
        Map<Long, List<MissionStepLog>> steps = stepLogRepository
                .findByMissionResultIdInOrderByStepOrderAsc(
                        results.stream().map(MissionResult::getId).toList())
                .stream()
                .collect(Collectors.groupingBy(s -> s.getMissionResult().getId()));
        return results.stream()
                .map(r -> MissionResultResponse.from(r, steps.getOrDefault(r.getId(), List.of())))
                .toList();
    }
}