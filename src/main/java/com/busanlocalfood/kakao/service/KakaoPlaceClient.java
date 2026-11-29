package com.busanlocalfood.kakao.service;

import com.busanlocalfood.kakao.config.KakaoLocalProperties;
import org.springframework.stereotype.Component;
import org.springframework.web.client.RestClient;
import org.springframework.web.client.RestClientException;

/**
 * 카카오 로컬 "키워드로 장소 검색"을 호출한다. 서버에서만 실행한다.
 * 예외 메시지에는 키, 검색어 원문, 응답 본문을 넣지 않는다.
 */
@Component
public class KakaoPlaceClient {

    static final String KEYWORD_PATH = "/v2/local/search/keyword.json";

    private final RestClient restClient;
    private final KakaoLocalProperties properties;

    public KakaoPlaceClient(RestClient kakaoRestClient, KakaoLocalProperties properties) {
        this.restClient = kakaoRestClient;
        this.properties = properties;
    }

    public boolean configured() {
        return properties.configured();
    }

    /** 키워드로 한 페이지를 가져온다. 설정이 없으면 호출하지 않고 NotConfiguredException을 던진다. */
    public KakaoKeywordResponse keywordSearch(String keyword, int page, int size) {
        if (!properties.configured()) {
            throw new NotConfiguredException();
        }
        try {
            KakaoKeywordResponse response = restClient.get()
                    .uri(uriBuilder -> uriBuilder.path(KEYWORD_PATH)
                            .queryParam("query", keyword)
                            .queryParam("page", page)
                            .queryParam("size", size)
                            .build())
                    .header("Authorization", "KakaoAK " + properties.apiKey())
                    .retrieve()
                    .body(KakaoKeywordResponse.class);
            if (response == null) {
                throw new UnavailableException("카카오 응답이 비어 있습니다.");
            }
            return response;
        } catch (RestClientException e) {
            // 연결 실패, 제한 시간 초과, 4xx/5xx 모두 같은 안내로 묶는다. 원인 메시지는 버린다.
            throw new UnavailableException("카카오 장소 검색 호출이 실패하거나 제한 시간을 넘었습니다.");
        }
    }

    /** 키가 설정되지 않았다. */
    public static final class NotConfiguredException extends RuntimeException {
        private static final long serialVersionUID = 1L;

        NotConfiguredException() {
            super("카카오 REST API 키가 설정되지 않았습니다.");
        }
    }

    /** 카카오 호출 실패, 제한 시간 초과, 응답 없음. */
    public static final class UnavailableException extends RuntimeException {
        private static final long serialVersionUID = 1L;

        public UnavailableException(String safeMessage) {
            super(safeMessage);
        }
    }
}
