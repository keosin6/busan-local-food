package com.busanlocalfood.kakao.config;

import static org.assertj.core.api.Assertions.assertThat;

import org.junit.jupiter.api.Test;

class KakaoLocalPropertiesTest {

    @Test
    void 키가_비었으면_설정되지_않은_것이다() {
        assertThat(new KakaoLocalProperties("https://dapi.kakao.com", "", 3).configured()).isFalse();
        assertThat(new KakaoLocalProperties("https://dapi.kakao.com", "  ", 3).configured()).isFalse();
        assertThat(new KakaoLocalProperties("https://dapi.kakao.com", "k", 3).configured()).isTrue();
    }
}
