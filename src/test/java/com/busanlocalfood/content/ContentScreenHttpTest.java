package com.busanlocalfood.content;

import static org.hamcrest.Matchers.containsString;
import static org.hamcrest.Matchers.not;
import static org.mockito.ArgumentMatchers.any;
import static org.mockito.ArgumentMatchers.anyInt;
import static org.mockito.ArgumentMatchers.eq;
import static org.mockito.ArgumentMatchers.isNull;
import static org.mockito.Mockito.verify;
import static org.mockito.Mockito.when;
import static org.springframework.test.web.servlet.request.MockMvcRequestBuilders.get;
import static org.springframework.test.web.servlet.result.MockMvcResultMatchers.content;
import static org.springframework.test.web.servlet.result.MockMvcResultMatchers.redirectedUrl;
import static org.springframework.test.web.servlet.result.MockMvcResultMatchers.status;

import com.busanlocalfood.global.config.SecurityConfig;
import com.busanlocalfood.global.config.TimeConfig;
import com.busanlocalfood.global.exception.GlobalExceptionHandler;
import com.busanlocalfood.member.jwt.AccessTokenVerifier;
import com.busanlocalfood.member.jwt.JwtConfig;
import com.busanlocalfood.member.ratelimit.AuthRateLimitService;
import com.busanlocalfood.member.ratelimit.ClientIpResolver;
import com.busanlocalfood.member.service.MemberAccountService;
import com.busanlocalfood.restaurant.dto.RestaurantDtos.CategoryRef;
import com.busanlocalfood.restaurant.dto.RestaurantDtos.CategoryResponse;
import com.busanlocalfood.restaurant.dto.RestaurantDtos.PageResponse;
import com.busanlocalfood.restaurant.dto.RestaurantDtos.RestaurantSummary;
import com.busanlocalfood.restaurant.service.RestaurantService;
import java.math.BigDecimal;
import java.security.SecureRandom;
import java.time.LocalDateTime;
import java.util.Base64;
import java.util.List;
import org.junit.jupiter.api.BeforeEach;
import org.junit.jupiter.api.Test;
import org.springframework.beans.factory.annotation.Autowired;
import org.springframework.boot.test.autoconfigure.web.servlet.WebMvcTest;
import org.springframework.context.annotation.Import;
import org.springframework.test.context.DynamicPropertyRegistry;
import org.springframework.test.context.DynamicPropertySource;
import org.springframework.test.context.bean.override.mockito.MockitoBean;
import org.springframework.test.web.servlet.MockMvc;

/**
 * 공지사항·맛집 이야기·안내 화면. 콘텐츠는 실제 리소스 파일을, 맛집은 목 서비스를 쓴다. 데이터베이스 없이 실행한다.
 */
@WebMvcTest(controllers = ContentScreenController.class, properties = {
        "spring.datasource.url=jdbc:mysql://localhost:3306/busan_local_food_test",
        "spring.datasource.username=test",
        "spring.datasource.password=test-only"
})
@Import({SecurityConfig.class, GlobalExceptionHandler.class, JwtConfig.class, TimeConfig.class,
        SiteContentService.class})
class ContentScreenHttpTest {

    private static final String JWT_SECRET = randomBase64Key();

    @DynamicPropertySource
    static void jwtSecret(DynamicPropertyRegistry registry) {
        registry.add("jwt.secret", () -> JWT_SECRET);
    }

    private static String randomBase64Key() {
        byte[] key = new byte[32];
        new SecureRandom().nextBytes(key);
        return Base64.getEncoder().encodeToString(key);
    }

    @Autowired
    private MockMvc mockMvc;

    @Autowired
    private SiteContentService siteContent;

    @MockitoBean
    private com.busanlocalfood.admin.service.AdminQueryService adminQueries;

    @MockitoBean
    private com.busanlocalfood.admin.service.AdminStorageRetryService adminStorageRetry;

    @MockitoBean
    private RestaurantService restaurantService;

    @MockitoBean
    private MemberAccountService memberAccountService;

    @MockitoBean
    private AuthRateLimitService rateLimitService;

    @MockitoBean
    private ClientIpResolver clientIpResolver;

    @MockitoBean
    private AccessTokenVerifier accessTokenVerifier;

    @BeforeEach
    void stubs() {
        when(restaurantService.categories()).thenReturn(List.of(
                new CategoryResponse(1L, "한식", 1), new CategoryResponse(5L, "분식", 5)));
    }

    private static RestaurantSummary summary(long id, String name) {
        return new RestaurantSummary(id, name, new CategoryRef(1L, "한식"), "부산 수영구 광안해변로 1",
                new BigDecimal("0.0"), 0, null, LocalDateTime.of(2026, 11, 30, 9, 0));
    }

    @Test
    void 공지_목록은_비회원도_보고_고정_공지가_먼저_나온다() throws Exception {
        String pinned = siteContent.notices().get(0).title();
        mockMvc.perform(get("/notices"))
                .andExpect(status().isOk())
                .andExpect(content().string(containsString("공지사항")))
                .andExpect(content().string(containsString(pinned)))
                .andExpect(content().string(containsString("고정 · ")));
    }

    @Test
    void 공지_상세는_본문을_보여주고_없는_번호는_목록으로_보낸다() throws Exception {
        var notice = siteContent.latestNotices(1).get(0);
        mockMvc.perform(get("/notices/{id}", notice.id()))
                .andExpect(status().isOk())
                .andExpect(content().string(containsString(notice.body().get(0))))
                .andExpect(content().string(containsString("부산 한끼 운영팀")));
        mockMvc.perform(get("/notices/9999")).andExpect(redirectedUrl("/notices"));
    }

    @Test
    void 이야기_목록은_주제로_거를_수_있고_모르는_주제는_전체를_보여준다() throws Exception {
        String theme = siteContent.themes().get(0);
        String other = siteContent.stories().stream().filter(s -> !s.theme().equals(theme)).findFirst()
                .orElseThrow().title();
        mockMvc.perform(get("/stories").param("theme", theme))
                .andExpect(status().isOk())
                .andExpect(content().string(not(containsString(other))));
        mockMvc.perform(get("/stories").param("theme", "없는주제"))
                .andExpect(status().isOk())
                .andExpect(content().string(containsString(other)));
    }

    @Test
    void 이야기_상세는_키워드로_등록된_맛집을_이어서_보여준다() throws Exception {
        when(restaurantService.list(isNull(), eq("밀면"), eq("latest"), eq(0), anyInt()))
                .thenReturn(new PageResponse<>(List.of(summary(3L, "광안밀면")), 0, 8, 1, 1));
        mockMvc.perform(get("/stories/milmyeon"))
                .andExpect(status().isOk())
                .andExpect(content().string(containsString("여름이면 생각나는 부산 밀면")))
                .andExpect(content().string(containsString("광안밀면")))
                .andExpect(content().string(containsString("href=\"/restaurants/3\"")))
                .andExpect(content().string(containsString("수영구")));
    }

    @Test
    void 이야기_상세는_카테고리_이름을_ID로_바꿔_맛집을_찾는다() throws Exception {
        when(restaurantService.list(eq(5L), isNull(), eq("latest"), eq(0), anyInt()))
                .thenReturn(new PageResponse<>(List.of(), 0, 8, 0, 0));
        mockMvc.perform(get("/stories/eomuk"))
                .andExpect(status().isOk())
                .andExpect(content().string(containsString("아직 이어지는 맛집이 없습니다.")))
                .andExpect(content().string(containsString("href=\"/restaurants?category=5\"")));
        verify(restaurantService).list(eq(5L), isNull(), eq("latest"), eq(0), anyInt());
    }

    @Test
    void 없는_이야기는_목록으로_보낸다() throws Exception {
        mockMvc.perform(get("/stories/no-such-story")).andExpect(redirectedUrl("/stories"));
    }

    @Test
    void 안내_화면은_모두_공개다() throws Exception {
        mockMvc.perform(get("/about")).andExpect(status().isOk())
                .andExpect(content().string(containsString("부산에서 한 끼, 어디서 먹을까")));
        mockMvc.perform(get("/guide")).andExpect(status().isOk())
                .andExpect(content().string(containsString("부산 한끼 이용 방법")));
        mockMvc.perform(get("/policy")).andExpect(status().isOk())
                .andExpect(content().string(containsString("id=\"photo-credits\"")))
                .andExpect(content().string(containsString("카카오 장소 정보")));
    }

    @Test
    void 문의_메일이_설정되지_않으면_고객센터는_자주_묻는_질문만_보여준다() throws Exception {
        mockMvc.perform(get("/support"))
                .andExpect(status().isOk())
                .andExpect(content().string(containsString("자주 묻는 질문")))
                .andExpect(content().string(not(containsString("mailto:"))));
    }

    @Test
    void 하단에는_서비스_안내와_정책_링크가_있다() throws Exception {
        mockMvc.perform(get("/about"))
                .andExpect(content().string(containsString("href=\"/guide\"")))
                .andExpect(content().string(containsString("href=\"/support\"")))
                .andExpect(content().string(containsString("href=\"/policy\"")))
                .andExpect(content().string(containsString("href=\"/notices\"")));
    }
}
