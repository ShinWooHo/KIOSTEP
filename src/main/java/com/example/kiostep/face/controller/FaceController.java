package com.example.kiostep.face.controller;

import com.example.kiostep.face.dto.AgeVerifyResponse;
import com.example.kiostep.member.service.MemberService;
import io.swagger.v3.oas.annotations.Operation;
import io.swagger.v3.oas.annotations.tags.Tag;
import java.io.IOException;
import lombok.RequiredArgsConstructor;
import org.springframework.http.MediaType;
import org.springframework.web.bind.annotation.PostMapping;
import org.springframework.web.bind.annotation.RequestMapping;
import org.springframework.web.bind.annotation.RequestParam;
import org.springframework.web.bind.annotation.RequestPart;
import org.springframework.web.bind.annotation.RestController;
import org.springframework.web.multipart.MultipartFile;

/** 얼굴 사진 API. */
@Tag(name = "Face", description = "얼굴로 나이 확인")
@RestController
@RequestMapping("/api/face")
@RequiredArgsConstructor
public class FaceController {

    private final MemberService memberService;

    /** F-A01 얼굴 사진이 회원의 출생연도와 맞는지 확인한다. 맞아야 크레딧을 쌓을 수 있다. 사진은 저장하지 않는다. */
    @Operation(summary = "얼굴로 나이 확인(크레딧 자격·음성 안내 추천)")
    @PostMapping(value = "/age-verify", consumes = MediaType.MULTIPART_FORM_DATA_VALUE)
    public AgeVerifyResponse ageVerify(@RequestParam("memberId") Long memberId,
                                       @RequestPart("image") MultipartFile image) throws IOException {
        if (image.isEmpty()) {
            throw new IllegalArgumentException("사진이 비어 있습니다.");
        }
        return memberService.verifyAge(memberId, image.getBytes());
    }
}
