package com.busanlocalfood.kakao.config;

import static org.assertj.core.api.Assertions.assertThat;

import java.util.List;
import java.util.Map;
import org.junit.jupiter.api.Test;
import org.springframework.boot.context.properties.bind.Binder;
import org.springframework.boot.context.properties.bind.Bindable;
import org.springframework.boot.env.YamlPropertySourceLoader;
import org.springframework.core.env.ConfigurableEnvironment;
import org.springframework.core.env.MapPropertySource;
import org.springframework.core.env.StandardEnvironment;
import org.springframework.core.env.PropertySource;
import org.springframework.core.io.ClassPathResource;

/** 실제 src/main/resources/application.yml을 읽어 app.kakao.local 바인딩을 확인한다. */
class KakaoLocalYamlBindingTest {

    private static final String YAML = "application.yml";

    private static ConfigurableEnvironment environment(Map<String, Object> overrides) {
        ConfigurableEnvironment env = new StandardEnvironment();
        // 테스트용 환경 변수 값은 가장 앞에 둔다. 실제 시스템 환경 변수는 건드리지 않는다.
        env.getPropertySources().addFirst(new MapPropertySource("test-overrides", overrides));
        try {
            List<PropertySource<?>> sources = new YamlPropertySourceLoader()
                    .load(YAML, new ClassPathResource(YAML));
            // 파일에 있는 YAML 소스를 뒤에 붙인다. 환경 변수 override가 우선한다.
            sources.forEach(env.getPropertySources()::addLast);
        } catch (Exception e) {
            throw new IllegalStateException("application.yml을 읽지 못했습니다.", e);
        }
        return env;
    }

    private static KakaoLocalProperties bindKakao(ConfigurableEnvironment env) {
        return Binder.get(env).bind("app.kakao.local", Bindable.of(KakaoLocalProperties.class))
                .orElseThrow(() -> new AssertionError("app.kakao.local 바인딩 실패"));
    }

    @Test
    void base_url은_app_kakao_local_아래에서_정상_연결된다() {
        KakaoLocalProperties props = bindKakao(environment(Map.of("KAKAO_REST_API_KEY", "")));

        assertThat(props.baseUrl()).isEqualTo("https://dapi.kakao.com");
        assertThat(props.timeout().toSeconds()).isEqualTo(3L);
    }

    @Test
    void KAKAO_REST_API_KEY는_설정_객체까지_전달된다() {
        KakaoLocalProperties props = bindKakao(environment(Map.of("KAKAO_REST_API_KEY", "yaml-test-key")));

        assertThat(props.apiKey()).isEqualTo("yaml-test-key");
        assertThat(props.configured()).isTrue();
    }

    @Test
    void 키가_없으면_검색_기능만_비활성화된다() {
        KakaoLocalProperties props = bindKakao(environment(Map.of("KAKAO_REST_API_KEY", "")));

        assertThat(props.apiKey()).isEmpty();
        assertThat(props.configured()).isFalse();
        // 다른 설정은 그대로 살아 있다.
        assertThat(props.baseUrl()).isEqualTo("https://dapi.kakao.com");
    }

    @Test
    void 카카오_설정은_최상위가_아니라_app_아래에만_있다() {
        ConfigurableEnvironment env = environment(Map.of("KAKAO_REST_API_KEY", "k"));

        assertThat(env.getProperty("kakao.local.base-url")).isNull();
        assertThat(env.getProperty("app.kakao.local.base-url")).isEqualTo("https://dapi.kakao.com");
    }

    @Test
    void 기존_app_설정은_모두_보존된다() {
        ConfigurableEnvironment env = environment(Map.of("KAKAO_REST_API_KEY", "k"));

        // app.ai
        assertThat(env.getProperty("app.ai.openrouter.base-url")).isEqualTo("https://openrouter.ai/api/v1");
        assertThat(env.getProperty("app.ai.openrouter.timeout-seconds")).isEqualTo("10");
        // app.aws
        assertThat(env.containsProperty("app.aws.s3.region")).isTrue();
        assertThat(env.containsProperty("app.aws.s3.bucket")).isTrue();
        // app.security
        assertThat(env.containsProperty("app.security.trusted-proxies")).isTrue();
        // app.oauth2
        assertThat(env.containsProperty("app.oauth2.google.client-id")).isTrue();
        assertThat(env.containsProperty("app.oauth2.google.client-secret")).isTrue();
        // 최상위 jwt, auth 설정
        assertThat(env.containsProperty("jwt.access-token-expiry-seconds")).isTrue();
    }
}
