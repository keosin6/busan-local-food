package com.busanlocalfood.kakao.web;

import static org.hamcrest.Matchers.containsString;
import static org.hamcrest.Matchers.not;
import static org.mockito.ArgumentMatchers.any;
import static org.mockito.ArgumentMatchers.eq;
import static org.mockito.Mockito.when;
import static org.springframework.test.web.servlet.request.MockMvcRequestBuilders.get;
import static org.springframework.test.web.servlet.result.MockMvcResultMatchers.content;
import static org.springframework.test.web.servlet.result.MockMvcResultMatchers.status;

import com.busanlocalfood.global.config.SecurityConfig;
import com.busanlocalfood.global.config.TimeConfig;
import com.busanlocalfood.global.exception.GlobalExceptionHandler;
import com.busanlocalfood.member.jwt.JwtConfig;
import com.busanlocalfood.restaurant.web.RestaurantScreenController;
import org.junit.jupiter.api.Test;
import org.springframework.boot.test.autoconfigure.web.servlet.WebMvcTest;
import org.springframework.context.annotation.Import;

/**
 * 카카오 지도 JavaScript 키가 있을 때: 상세는 위치 지도, 등록·수정은 위치 선택 지도를 그린다.
 */
@WebMvcTest(controllers = RestaurantScreenController.class,
        properties = {
                "spring.datasource.url=jdbc:mysql://localhost:3306/busan_local_food_test",
                "spring.datasource.username=test",
                "spring.datasource.password=test-only",
                "app.kakao.map.javascript-key=test-js-key"
        })
@Import({SecurityConfig.class, GlobalExceptionHandler.class, JwtConfig.class, TimeConfig.class,
        KakaoMapModelAdvice.class})
class KakaoMapScreenHttpTest extends KakaoMapScreenTestBase {

    @Test
    void 좌표가_있는_상세는_지도와_카카오맵_링크를_보여_주고_좌표_숫자는_보여_주지_않는다() throws Exception {
        when(restaurantService.detail(eq(10L), any())).thenReturn(detail(LAT, LNG, false));

        mockMvc.perform(get("/restaurants/10"))
                .andExpect(status().isOk())
                .andExpect(content().string(containsString("data-kakao-map=\"view\"")))
                .andExpect(content().string(containsString("data-lat=\"35.1633627\"")))
                .andExpect(content().string(containsString("data-lng=\"129.1655879\"")))
                .andExpect(content().string(containsString(
                        "https://map.kakao.com/link/map/" + ENCODED_NAME + ",35.1633627,129.1655879")))
                .andExpect(content().string(containsString("sdk.js?appkey=test-js-key")))
                .andExpect(content().string(containsString("/js/kakao-map.js")))
                .andExpect(content().string(not(containsString("35.1633627, 129.1655879"))));
    }

    @Test
    void 좌표가_없는_상세는_지도와_위치_링크를_보여_주지_않는다() throws Exception {
        when(restaurantService.detail(eq(10L), any())).thenReturn(detail(null, null, false));

        mockMvc.perform(get("/restaurants/10"))
                .andExpect(status().isOk())
                .andExpect(content().string(not(containsString("data-kakao-map=\"view\""))))
                .andExpect(content().string(not(containsString("data-kakao-map-link"))));
    }

    @Test
    void 등록_화면은_위치_선택_지도와_주소로_찾기_버튼과_좌표_입력칸을_보여_준다() throws Exception {
        mockMvc.perform(get("/restaurants/new").session(loggedInSession(7L)))
                .andExpect(status().isOk())
                .andExpect(content().string(containsString("data-kakao-map=\"pick\"")))
                .andExpect(content().string(containsString("data-kakao-geocode")))
                .andExpect(content().string(containsString("data-target-address=\"address\"")))
                .andExpect(content().string(containsString("id=\"latitude\"")))
                .andExpect(content().string(containsString("id=\"longitude\"")))
                .andExpect(content().string(containsString("sdk.js?appkey=test-js-key")));
    }

    @Test
    void 수정_화면의_위치_선택_지도는_저장된_좌표를_입력칸에_채워_둔다() throws Exception {
        when(restaurantService.loadForEdit(10L, 7L)).thenReturn(detail(LAT, LNG, true));

        mockMvc.perform(get("/restaurants/10/edit").session(loggedInSession(7L)))
                .andExpect(status().isOk())
                .andExpect(content().string(containsString("data-kakao-map=\"pick\"")))
                .andExpect(content().string(containsString("value=\"35.1633627\"")))
                .andExpect(content().string(containsString("value=\"129.1655879\"")));
    }
}
