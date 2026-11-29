package com.busanlocalfood.global.config;

import static org.assertj.core.api.Assertions.assertThat;

import java.util.List;
import org.junit.jupiter.api.Test;
import org.springframework.boot.env.YamlPropertySourceLoader;
import org.springframework.core.env.PropertySource;
import org.springframework.core.io.ClassPathResource;
import org.springframework.mock.web.MockFilterChain;
import org.springframework.mock.web.MockHttpServletRequest;
import org.springframework.mock.web.MockHttpServletResponse;
import org.springframework.http.server.ServletServerHttpRequest;
import org.springframework.web.filter.ForwardedHeaderFilter;
import org.springframework.web.util.UriComponentsBuilder;
import jakarta.servlet.http.HttpServletRequest;

/**
 * 운영 프로필의 프록시 헤더 설정을 확인한다.
 * Nginx가 X-Forwarded-Proto: https를 보내면 Spring Security가 만드는 OAuth2 redirect_uri의 scheme이 https여야 한다.
 */
class ProdForwardedHeadersTest {

    private static final String PUBLIC_HOST = "busanlocalfood.duckdns.org";

    @Test
    void 운영_설정은_바인딩_주소와_포트를_유지하고_프록시_헤더를_읽는다() throws Exception {
        List<PropertySource<?>> sources = new YamlPropertySourceLoader()
                .load("application-prod.yml", new ClassPathResource("application-prod.yml"));
        PropertySource<?> prod = sources.get(0);

        assertThat(prod.getProperty("server.address")).isEqualTo("127.0.0.1");
        assertThat(prod.getProperty("server.port")).isEqualTo(8080);
        assertThat(prod.getProperty("server.forward-headers-strategy")).isEqualTo("framework");
    }

    @Test
    void 프록시가_https를_알리면_redirect_기준_주소가_https_도메인이다() throws Exception {
        HttpServletRequest proxied = applyForwardedHeaders(true);

        String base = baseUrl(proxied);

        assertThat(base).isEqualTo("https://" + PUBLIC_HOST);
        assertThat(base + "/login/oauth2/code/google")
                .isEqualTo("https://" + PUBLIC_HOST + "/login/oauth2/code/google");
    }

    @Test
    void 프록시_헤더를_읽지_않으면_redirect_기준_주소가_http가_된다() throws Exception {
        // 설정이 없던 이전 상태를 재현한다. 이 경우 실제 운영 증상(http callback 생성)이 나온다.
        HttpServletRequest direct = applyForwardedHeaders(false);

        assertThat(baseUrl(direct)).startsWith("http://");
    }

    /** Spring Boot가 forward-headers-strategy=framework일 때 등록하는 필터와 같은 동작을 적용한다. */
    private static HttpServletRequest applyForwardedHeaders(boolean trustForwarded) throws Exception {
        MockHttpServletRequest request = new MockHttpServletRequest("GET", "/oauth2/authorization/google");
        request.setScheme("http");
        request.setServerName("127.0.0.1");
        request.setServerPort(8080);
        request.setRemoteAddr("127.0.0.1");
        request.addHeader("Host", PUBLIC_HOST);
        if (trustForwarded) {
            request.addHeader("X-Forwarded-Proto", "https");
            request.addHeader("X-Forwarded-Host", PUBLIC_HOST);
            request.addHeader("X-Forwarded-Port", "443");
        }
        if (!trustForwarded) {
            return request;
        }
        MockHttpServletResponse response = new MockHttpServletResponse();
        MockFilterChain chain = new MockFilterChain();
        new ForwardedHeaderFilter().doFilter(request, response, chain);
        return (HttpServletRequest) chain.getRequest();
    }

    /** Spring Security의 {baseUrl} 확장과 같은 방식: 요청의 scheme, host, port로 만든다. */
    private static String baseUrl(HttpServletRequest request) {
        return UriComponentsBuilder.fromHttpRequest(new ServletServerHttpRequest(request))
                .replacePath(null).replaceQuery(null).build().toUriString();
    }
}
