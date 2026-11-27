package com.example.kiostep.mission.service;

import com.example.kiostep.cafe.domain.CafeOrder;
import com.example.kiostep.cafe.repository.CafeOrderRepository;
import com.example.kiostep.member.domain.Member;
import com.example.kiostep.member.repository.MemberRepository;
import com.example.kiostep.mission.domain.MissionResult;
import com.example.kiostep.mission.domain.MissionStepLog;
import com.example.kiostep.mission.dto.MissionResultRequest;
import com.example.kiostep.mission.dto.MissionResultResponse;
import com.example.kiostep.mission.repository.MissionResultRepository;
import java.util.List;
import com.example.kiostep.mission.repository.MissionStepLogRepository;
import lombok.RequiredArgsConstructor;
import org.springframework.stereotype.Service;
import org.springframework.transaction.annotation.Transactional;

/**
 * 미션 서비스.
 * F-MS01 미션 결과 저장 / F-MS02 회원별 미션 기록 조회.
 */
@Service
@RequiredArgsConstructor
public class MissionService {

    private final MissionResultRepository resultRepository;
    private final MemberRepository memberRepository;
    private final CafeOrderRepository orderRepository;
    private final MissionStepLogRepository stepLogRepository;

    /** F-MS01 미션 결과 저장. 회원·주문 번호가 오면 실제로 있는지 확인하고 연결한다. */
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
                request.success(), request.elapsedSec(), failReason, order, request.inputMode())
                );

        // 단계 기록은 보낸 순서대로 1, 2, 3... 번호를 붙여 저장한다.
        List<MissionResultRequest.Step> steps =
                request.steps() == null ? List.of() : request.steps();
        for (int i = 0; i < steps.size(); i++) {
            MissionResultRequest.Step s = steps.get(i);
            stepLogRepository.save(new MissionStepLog(
                    result, i + 1, s.name(), s.durationMs(), s.mistakeCount(),
                    s.touchCount(), s.voiceTry(), s.voiceOk()));
        }
        return MissionResultResponse.from(result);
    }

    /** F-MS02 한 회원의 미션 기록을 최근 것부터 돌려준다. */
    @Transactional(readOnly = true)
    public List<MissionResultResponse> getResults(Long memberId) {
        return resultRepository.findByMemberIdOrderByIdDesc(memberId)
                .stream().map(MissionResultResponse::from).toList();
    }
}
