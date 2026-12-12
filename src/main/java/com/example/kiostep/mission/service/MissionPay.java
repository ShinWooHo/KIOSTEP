package com.example.kiostep.mission.service;

import java.util.Random;

/**
 * 미션에서 써야 하는 결제 수단(카페·기차·패스트푸드·영화관).
 * 결제 화면의 단추는 카드 결제 / 휴대폰 결제 / 쿠폰 사용 세 가지이고, 미션은 그중 하나로 내라고 한다.
 * 앱의 PayMethod(lib/data/models.dart)와 값([code])·말이 같아야 한다.
 */
public enum MissionPay {
    CARD("card", "카드 결제", "카드로", "를"),
    PHONE("phone", "휴대폰 결제", "휴대폰으로", "를"),
    COUPON("coupon", "쿠폰 사용", "쿠폰으로", "을");

    /** 앱과 주고받고 정답에 남기는 값(card | phone | coupon). */
    public final String code;

    /** 결제 화면의 단추 이름. */
    private final String button;

    /** "~(으)로"를 붙인 말. 예: "카드로", "휴대폰으로" */
    private final String by;

    /** 단추 이름 뒤에 붙는 "을/를". */
    private final String particle;

    MissionPay(String code, String button, String by, String particle) {
        this.code = code;
        this.button = button;
        this.by = by;
        this.particle = particle;
    }

    /** 세 가지 중 하나를 무작위로 고른다. */
    public static MissionPay pick(Random random) {
        return values()[random.nextInt(values().length)];
    }

    /**
     * 카드 결제와 휴대폰 결제 중 하나를 고른다. 영화관 결제 화면에는 "쿠폰 사용" 단추가 없어
     * (휴대폰 결제 / 카드 결제 / QR 간편결제 / 영화관람권), 영화관 미션은 이 둘 중에서 정한다.
     */
    public static MissionPay pickCardOrPhone(Random random) {
        return random.nextBoolean() ? CARD : PHONE;
    }

    /** [code]가 결제 수단 값(card | phone | coupon)인지. */
    public static boolean isCode(String code) {
        for (MissionPay pay : values()) {
            if (pay.code.equals(code)) {
                return true;
            }
        }
        return false;
    }

    /** 지시문 끝에 붙는 문장. 예: "결제는 카드로 하세요." */
    public String sentence() {
        return "결제는 " + by + " 하세요.";
    }

    /** 한 줄 글. 예: "카드로 결제하기" */
    public String text() {
        return by + " 결제하기";
    }

    /** 도움말. 예: 결제 화면에서 "카드 결제"를 누르세요. */
    public String hint() {
        return "결제 화면에서 \"" + button + "\"" + particle + " 누르세요.";
    }
}
