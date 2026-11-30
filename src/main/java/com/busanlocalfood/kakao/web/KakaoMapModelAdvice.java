package com.busanlocalfood.kakao.web;

import com.busanlocalfood.admin.web.AdminScreenController;
import com.busanlocalfood.restaurant.web.RestaurantScreenController;
import org.springframework.beans.factory.annotation.Value;
import org.springframework.web.bind.annotation.ControllerAdvice;
import org.springframework.web.bind.annotation.ModelAttribute;

/**
 * 맛집 상세와 등록·수정 화면에 카카오 지도 JavaScript 키를 넘긴다 (환경변수 KAKAO_JAVASCRIPT_KEY).
 *
 * <p>JavaScript 키는 브라우저가 지도 SDK를 부를 때 쓰는 공개 키다. 카카오 개발자 콘솔에 등록한 사이트 도메인에서만 동작한다.
 * REST API 키(KAKAO_REST_API_KEY)와는 다르며, REST 키는 화면에 내보내지 않는다.
 * 키가 없으면 모델 값은 null이고, 화면은 지도 대신 카카오맵 링크와 좌표 입력칸만 보여 준다.
 */
@ControllerAdvice(assignableTypes = {RestaurantScreenController.class, AdminScreenController.class})
public class KakaoMapModelAdvice {

    private final String javascriptKey;

    public KakaoMapModelAdvice(@Value("${app.kakao.map.javascript-key:}") String javascriptKey) {
        this.javascriptKey = javascriptKey == null || javascriptKey.isBlank() ? null : javascriptKey.trim();
    }

    @ModelAttribute("kakaoMapKey")
    public String kakaoMapKey() {
        return javascriptKey;
    }
}
