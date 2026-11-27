package com.example.kiostep.face.dto;

/**
 * F-A01 얼굴로 나이대 확인 결과.
 *
 * @param faceFound      사진에서 얼굴을 찾아 나이를 어림했는지. AI가 꺼져 있거나 답을 못 하면 false.
 * @param estimatedAge   어림한 나이. 얼굴을 못 찾았으면 null.
 * @param recommendVoice 음성 안내를 권할지(어림한 나이가 기준 나이 이상).
 */
public record AgeCheckResponse(boolean faceFound, Integer estimatedAge, boolean recommendVoice) {

    public static AgeCheckResponse unknown() {
        return new AgeCheckResponse(false, null, false);
    }
}
