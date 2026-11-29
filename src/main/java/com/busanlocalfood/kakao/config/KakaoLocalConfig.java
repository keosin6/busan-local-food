package com.busanlocalfood.kakao.config;

import org.springframework.boot.context.properties.EnableConfigurationProperties;
import org.springframework.context.annotation.Bean;
import org.springframework.context.annotation.Configuration;
import org.springframework.http.client.SimpleClientHttpRequestFactory;
import org.springframework.web.client.RestClient;

/** 카카오 로컬 API 호출용 RestClient. 연결과 읽기 모두 짧은 제한 시간을 둔다. 서버에서만 호출한다. */
@Configuration
@EnableConfigurationProperties(KakaoLocalProperties.class)
public class KakaoLocalConfig {

    @Bean
    public RestClient kakaoRestClient(KakaoLocalProperties properties) {
        SimpleClientHttpRequestFactory factory = new SimpleClientHttpRequestFactory();
        factory.setConnectTimeout(properties.timeout());
        factory.setReadTimeout(properties.timeout());
        return RestClient.builder()
                .baseUrl(properties.baseUrl() == null ? "" : properties.baseUrl())
                .requestFactory(factory)
                .build();
    }
}
