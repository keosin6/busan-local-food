package com.busanlocalfood.kakao.service;

import static org.assertj.core.api.Assertions.assertThat;
import static org.assertj.core.api.Assertions.assertThatThrownBy;
import static org.hamcrest.Matchers.containsString;
import static org.springframework.test.web.client.match.MockRestRequestMatchers.header;
import static org.springframework.test.web.client.match.MockRestRequestMatchers.method;
import static org.springframework.test.web.client.match.MockRestRequestMatchers.requestTo;
import static org.springframework.test.web.client.response.MockRestResponseCreators.withServerError;
import static org.springframework.test.web.client.response.MockRestResponseCreators.withSuccess;
import static org.springframework.test.web.client.response.MockRestResponseCreators.withUnauthorizedRequest;

import com.busanlocalfood.kakao.config.KakaoLocalConfig;
import com.busanlocalfood.kakao.config.KakaoLocalProperties;
import com.sun.net.httpserver.HttpServer;
import java.net.InetSocketAddress;
import java.time.Duration;
import org.junit.jupiter.api.Test;
import org.springframework.http.HttpMethod;
import org.springframework.http.MediaType;
import org.springframework.test.web.client.MockRestServiceServer;
import org.springframework.web.client.RestClient;

class KakaoPlaceClientTest {

    private static final String BASE = "https://dapi.kakao.com";
    private static final String KEY = "test-kakao-key-only";
    private static final String OK_BODY = """
            {"meta":{"total_count":1,"pageable_count":1,"is_end":true},
             "documents":[{"id":"100","place_name":"테스트 식당","category_name":"음식점 > 한식",
               "phone":"051-000-0000","address_name":"부산 해운대구 우동 1","road_address_name":"부산 해운대구 해운대로 1",
               "x":"129.1600","y":"35.1630","place_url":"https://place.map.kakao.com/100"}]}
            """;

    private static KakaoPlaceClient clientWith(RestClient restClient, String key) {
        KakaoLocalProperties props = new KakaoLocalProperties(BASE, key, 3);
        return new KakaoPlaceClient(restClient, props);
    }

    private static RestClient restClientWithMock(MockRestServiceServer[] holder) {
        RestClient.Builder builder = RestClient.builder().baseUrl(BASE);
        holder[0] = MockRestServiceServer.bindTo(builder).build();
        return builder.build();
    }

    @Test
    void 정상_응답을_읽고_키는_Authorization_헤더에만_실린다() {
        MockRestServiceServer[] holder = new MockRestServiceServer[1];
        RestClient rc = restClientWithMock(holder);
        holder[0].expect(requestTo(containsString("/v2/local/search/keyword.json")))
                .andExpect(method(HttpMethod.GET))
                .andExpect(header("Authorization", "KakaoAK " + KEY))
                .andRespond(withSuccess(OK_BODY, MediaType.APPLICATION_JSON));

        KakaoKeywordResponse response = clientWith(rc, KEY).keywordSearch("해운대 맛집", 1, 15);

        assertThat(response.documents()).hasSize(1);
        assertThat(response.documents().get(0).placeName()).isEqualTo("테스트 식당");
        assertThat(response.meta().isEnd()).isTrue();
        holder[0].verify();
    }

    @Test
    void 카카오가_401이면_UnavailableException이고_메시지에_키가_없다() {
        MockRestServiceServer[] holder = new MockRestServiceServer[1];
        RestClient rc = restClientWithMock(holder);
        holder[0].expect(requestTo(containsString("/v2/local/search/keyword.json")))
                .andRespond(withUnauthorizedRequest());

        assertThatThrownBy(() -> clientWith(rc, KEY).keywordSearch("서면", 1, 15))
                .isInstanceOf(KakaoPlaceClient.UnavailableException.class)
                .satisfies(e -> assertThat(e.getMessage()).doesNotContain(KEY));
    }

    @Test
    void 카카오가_500이면_UnavailableException이다() {
        MockRestServiceServer[] holder = new MockRestServiceServer[1];
        RestClient rc = restClientWithMock(holder);
        holder[0].expect(requestTo(containsString("/v2/local/search/keyword.json")))
                .andRespond(withServerError());

        assertThatThrownBy(() -> clientWith(rc, KEY).keywordSearch("남포동", 1, 15))
                .isInstanceOf(KakaoPlaceClient.UnavailableException.class);
    }

    @Test
    void 키가_없으면_카카오를_호출하지_않고_NotConfigured다() {
        MockRestServiceServer[] holder = new MockRestServiceServer[1];
        RestClient rc = restClientWithMock(holder);
        // 기대 호출을 하나도 세우지 않는다. 호출이 일어나면 실패한다.
        KakaoPlaceClient client = clientWith(rc, "");

        assertThat(client.configured()).isFalse();
        assertThatThrownBy(() -> client.keywordSearch("광안리", 1, 15))
                .isInstanceOf(KakaoPlaceClient.NotConfiguredException.class);
        holder[0].verify();
    }

    @Test
    void 응답이_제한_시간을_넘으면_UnavailableException이다() throws Exception {
        HttpServer server = HttpServer.create(new InetSocketAddress("127.0.0.1", 0), 0);
        server.createContext("/v2/local/search/keyword.json", exchange -> {
            try {
                Thread.sleep(2500);
            } catch (InterruptedException e) {
                Thread.currentThread().interrupt();
            }
            byte[] body = OK_BODY.getBytes(java.nio.charset.StandardCharsets.UTF_8);
            exchange.getResponseHeaders().add("Content-Type", "application/json");
            exchange.sendResponseHeaders(200, body.length);
            try (var out = exchange.getResponseBody()) {
                out.write(body);
            } finally {
                exchange.close();
            }
        });
        server.start();
        try {
            String base = "http://127.0.0.1:" + server.getAddress().getPort();
            KakaoLocalProperties props = new KakaoLocalProperties(base, KEY, 1);
            RestClient rc = new KakaoLocalConfig().kakaoRestClient(props);
            KakaoPlaceClient client = new KakaoPlaceClient(rc, props);

            assertThatThrownBy(() -> client.keywordSearch("전포동", 1, 15))
                    .isInstanceOf(KakaoPlaceClient.UnavailableException.class);
        } finally {
            server.stop(0);
        }
    }

    @Test
    void 제한_시간_기본값은_3초다() {
        assertThat(new KakaoLocalProperties(BASE, KEY, null).timeout()).isEqualTo(Duration.ofSeconds(3));
    }

    @Test
    void 설정_객체의_문자열에는_키가_나오지_않는다() {
        assertThat(new KakaoLocalProperties(BASE, KEY, 3).toString()).doesNotContain(KEY).contains("****");
    }
}
