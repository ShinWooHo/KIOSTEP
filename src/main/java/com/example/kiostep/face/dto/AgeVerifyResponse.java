package com.example.kiostep.face.dto;

/**
 * F-A01 얼굴로 나이 확인 결과.
 *
 * @param faceFound      사진에서 얼굴을 찾아 나이를 어림했는지. AI가 꺼져 있거나 답을 못 하면 false.
 * @param estimatedAge   어림한 나이. 얼굴을 못 찾았으면 null.
 * @param ageVerified    어림한 나이가 회원의 출생연도와 맞는지. 맞아야 크레딧을 쌓을 수 있다.
 * @param recommendVoice 음성 안내와 직관적인 화면을 권할지. 나이가 확인된 사람에게만 권한다(ageVerified와 같다).
 */
public record AgeVerifyResponse(
        boolean faceFound, Integer estimatedAge, boolean ageVerified, boolean recommendVoice) {}
