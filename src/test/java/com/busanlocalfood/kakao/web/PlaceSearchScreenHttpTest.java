package com.busanlocalfood.kakao.web;

import static org.assertj.core.api.Assertions.assertThat;
import static org.mockito.ArgumentMatchers.anyInt;
import static org.mockito.ArgumentMatchers.anyString;
import static org.mockito.Mockito.when;
import static org.springframework.test.web.servlet.request.MockMvcRequestBuilders.get;
import static org.springframework.test.web.servlet.result.MockMvcResultMatchers.redirectedUrl;
import static org.springframework.test.web.servlet.result.MockMvcResultMatchers.status;
import static org.springframework.test.web.servlet.result.MockMvcResultMatchers.view;

import com.busanlocalfood.global.config.SecurityConfig;
import com.busanlocalfood.global.config.TimeConfig;
import com.busanlocalfood.member.jwt.JwtConfig;
import com.busanlocalfood.member.ratelimit.AuthRateLimitService;
import com.busanlocalfood.member.ratelimit.ClientIpResolver;
import com.busanlocalfood.global.exception.GlobalExceptionHandler;
import com.busanlocalfood.kakao.service.PlaceSearchService;
import com.busanlocalfood.kakao.service.PlaceSearchService.PlaceSearchResult;
import com.busanlocalfood.kakao.service.PlaceSearchService.Status;
import java.util.List;
import org.junit.jupiter.api.BeforeEach;
import org.junit.jupiter.api.Test;
import org.springframework.beans.factory.annotation.Autowired;
import org.springframework.boot.test.autoconfigure.web.servlet.WebMvcTest;
import org.springframework.context.annotation.Bean;
import org.springframework.context.annotation.Configuration;
import org.springframework.context.annotation.Import;
import org.springframework.test.context.bean.override.mockito.MockitoBean;
import org.springframework.test.web.servlet.MockMvc;
import org.springframework.test.web.servlet.MvcResult;

/** /places/search가 비회원에게 열려 있고, 응답에 키나 카카오 원본이 새지 않는지 확인한다. */
@WebMvcTest(controllers = PlaceSearchScreenController.class, properties = {
        "spring.datasource.url=jdbc:mysql://localhost:3306/busan_local_food_test",
        "spring.datasource.username=test",
        "spring.datasource.password=test-only"
})
@Import({SecurityConfig.class, GlobalExceptionHandler.class, JwtConfig.class, TimeConfig.class, PlaceSearchScreenController.class, com.busanlocalfood.member.web.ScreenAuthAdvice.class,
        PlaceSearchScreenHttpTest.ClientIpConfig.class})
class PlaceSearchScreenHttpTest {

    private static final String JWT_SECRET = randomBase64Key();

    @org.springframework.test.context.DynamicPropertySource
    static void jwtSecret(org.springframework.test.context.DynamicPropertyRegistry registry) {
        registry.add("jwt.secret", () -> JWT_SECRET);
    }

    private static String randomBase64Key() {
        byte[] bytes = new byte[32];
        new java.security.SecureRandom().nextBytes(bytes);
        return java.util.Base64.getEncoder().encodeToString(bytes);
    }

    @Autowired
    private MockMvc mockMvc;

    @MockitoBean
    private PlaceSearchService placeSearchService;

    @MockitoBean
    private com.busanlocalfood.admin.service.AdminQueryService adminQueries;

    @MockitoBean
    private AuthRateLimitService rateLimit;

    @BeforeEach
    void setUp() {
        when(placeSearchService.search(anyString(), anyInt())).thenReturn(
                new PlaceSearchResult(Status.NOT_CONFIGURED, "카카오 REST API 키가 설정되지 않아 장소 검색을 쓸 수 없습니다.",
                        "", 1, false, 0, List.of()));
    }

    @Test
    void 비회원도_장소_검색_화면에_로그인_없이_접근한다() throws Exception {
        mockMvc.perform(get("/places/search"))
                .andExpect(status().isOk())
                .andExpect(view().name("places-search"));
    }

    @Test
    void 비회원_요청이_로그인_페이지로_리다이렉트되지_않는다() throws Exception {
        MvcResult result = mockMvc.perform(get("/places/search").param("keyword", "해운대")).andReturn();

        assertThat(result.getResponse().getRedirectedUrl()).isNull();
        assertThat(result.getResponse().getStatus()).isEqualTo(200);
    }

    @Test
    void 응답_HTML에는_카카오_키나_원본_호출_정보가_없다() throws Exception {
        MvcResult result = mockMvc.perform(get("/places/search").param("keyword", "남포동")).andReturn();
        String body = result.getResponse().getContentAsString();

        assertThat(body).doesNotContain("KakaoAK");
        assertThat(body).doesNotContain("KAKAO_REST_API_KEY");
        assertThat(body).doesNotContain("dapi.kakao.com/v2");
        assertThat(body).contains("장소 검색");
    }

    @Configuration
    static class ClientIpConfig {

        @Bean
        ClientIpResolver clientIpResolver() {
            return new ClientIpResolver(List.of("10.0.0.1"));
        }
    }
}
