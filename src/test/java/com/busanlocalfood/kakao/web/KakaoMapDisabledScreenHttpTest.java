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
 * 카카오 지도 JavaScript 키가 없을 때: SDK를 부르지 않고, 상세는 카카오맵 링크만, 등록은 좌표 입력칸만 보여 준다.
 */
@WebMvcTest(controllers = RestaurantScreenController.class,
        properties = {
                "spring.datasource.url=jdbc:mysql://localhost:3306/busan_local_food_test",
                "spring.datasource.username=test",
                "spring.datasource.password=test-only",
                "app.kakao.map.javascript-key="
        })
@Import({SecurityConfig.class, GlobalExceptionHandler.class, JwtConfig.class, TimeConfig.class,
        KakaoMapModelAdvice.class})
class KakaoMapDisabledScreenHttpTest extends KakaoMapScreenTestBase {

    @Test
    void 키가_없으면_상세는_지도_없이_카카오맵_링크만_보여_준다() throws Exception {
        when(restaurantService.detail(eq(10L), any())).thenReturn(detail(LAT, LNG, false));

        mockMvc.perform(get("/restaurants/10"))
                .andExpect(status().isOk())
                .andExpect(content().string(containsString(
                        "https://map.kakao.com/link/map/" + ENCODED_NAME + ",35.1633627,129.1655879")))
                .andExpect(content().string(not(containsString("data-kakao-map=\"view\""))))
                .andExpect(content().string(not(containsString("dapi.kakao.com/v2/maps/sdk.js"))))
                .andExpect(content().string(not(containsString("/js/kakao-map.js"))));
    }

    @Test
    void 키가_없으면_등록_화면은_지도_없이_좌표_입력칸만_보여_준다() throws Exception {
        mockMvc.perform(get("/restaurants/new").session(loggedInSession(7L)))
                .andExpect(status().isOk())
                .andExpect(content().string(not(containsString("data-kakao-map=\"pick\""))))
                .andExpect(content().string(not(containsString("data-kakao-geocode"))))
                .andExpect(content().string(containsString("id=\"latitude\"")))
                .andExpect(content().string(containsString("id=\"longitude\"")));
    }
}
