package com.busanlocalfood.kakao.config;

import java.time.Duration;
import org.springframework.boot.context.properties.ConfigurationProperties;

/**
 * 카카오 로컬 API 설정 (application.yml의 app.kakao.local). REST API 키는 환경변수 KAKAO_REST_API_KEY로만 받는다.
 * toString은 키를 가린다. 키는 HTML, JSON 응답, 로그 어디에도 나가지 않는다.
 */
@ConfigurationProperties(prefix = "app.kakao.local")
public record KakaoLocalProperties(String baseUrl, String apiKey, Integer timeoutSeconds) {

    private static final int DEFAULT_TIMEOUT_SECONDS = 3;

    /** 키가 있어야 카카오를 호출한다. 없으면 검색 기능만 안내 문구를 보여 준다. */
    public boolean configured() {
        return notBlank(baseUrl) && notBlank(apiKey);
    }

    public Duration timeout() {
        return Duration.ofSeconds(timeoutSeconds == null ? DEFAULT_TIMEOUT_SECONDS : timeoutSeconds);
    }

    @Override
    public String toString() {
        return "KakaoLocalProperties[baseUrl=" + baseUrl + ", apiKey=" + (notBlank(apiKey) ? "****" : "(없음)")
                + ", timeoutSeconds=" + timeout().toSeconds() + "]";
    }

    private static boolean notBlank(String value) {
        return value != null && !value.isBlank();
    }
}
