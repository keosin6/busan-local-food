package com.busanlocalfood.kakao.web;

import static org.mockito.ArgumentMatchers.any;
import static org.mockito.ArgumentMatchers.anyInt;
import static org.mockito.ArgumentMatchers.anyLong;
import static org.mockito.Mockito.when;

import com.busanlocalfood.image.service.RestaurantImageService;
import com.busanlocalfood.member.jwt.AccessTokenVerifier;
import com.busanlocalfood.member.ratelimit.AuthRateLimitService;
import com.busanlocalfood.member.ratelimit.ClientIpResolver;
import com.busanlocalfood.member.service.MemberAccountService;
import com.busanlocalfood.restaurant.dto.RestaurantDtos.CategoryRef;
import com.busanlocalfood.restaurant.dto.RestaurantDtos.OwnerRef;
import com.busanlocalfood.restaurant.dto.RestaurantDtos.PageResponse;
import com.busanlocalfood.restaurant.dto.RestaurantDtos.RestaurantDetail;
import com.busanlocalfood.restaurant.service.RestaurantService;
import java.math.BigDecimal;
import java.util.List;
import org.junit.jupiter.api.BeforeEach;
import org.springframework.beans.factory.annotation.Autowired;
import org.springframework.mock.web.MockHttpSession;
import org.springframework.security.authentication.UsernamePasswordAuthenticationToken;
import org.springframework.security.core.authority.SimpleGrantedAuthority;
import org.springframework.security.core.context.SecurityContextImpl;
import org.springframework.security.web.context.HttpSessionSecurityContextRepository;
import org.springframework.test.context.DynamicPropertyRegistry;
import org.springframework.test.context.DynamicPropertySource;
import org.springframework.test.context.bean.override.mockito.MockitoBean;
import org.springframework.test.web.servlet.MockMvc;

/**
 * 카카오 지도 화면 테스트의 공통 준비. 서비스는 목이고 데이터베이스와 카카오에 접속하지 않는다.
 * 하위 클래스가 @WebMvcTest의 properties로 지도 키 유무를 정한다.
 */
abstract class KakaoMapScreenTestBase {

    static final String MAP_NAME = "지도 맛집";
    static final BigDecimal LAT = new BigDecimal("35.1633627");
    static final BigDecimal LNG = new BigDecimal("129.1655879");
    /** "지도 맛집"을 URL 경로 조각으로 인코딩한 값. */
    static final String ENCODED_NAME = "%EC%A7%80%EB%8F%84%20%EB%A7%9B%EC%A7%91";

    private static final String JWT_SECRET = randomBase64Key();

    @DynamicPropertySource
    static void jwtSecret(DynamicPropertyRegistry registry) {
        registry.add("jwt.secret", () -> JWT_SECRET);
    }

    private static String randomBase64Key() {
        byte[] key = new byte[32];
        new java.security.SecureRandom().nextBytes(key);
        return java.util.Base64.getEncoder().encodeToString(key);
    }

    @Autowired
    MockMvc mockMvc;

    @MockitoBean
    RestaurantService restaurantService;
    @MockitoBean
    com.busanlocalfood.review.service.ReviewService reviewService;
    @MockitoBean
    com.busanlocalfood.review.service.ReviewSummaryService reviewSummaryService;
    @MockitoBean
    RestaurantImageService imageService;
    @MockitoBean
    MemberAccountService memberAccountService;
    @MockitoBean
    AuthRateLimitService rateLimitService;
    @MockitoBean
    ClientIpResolver clientIpResolver;
    @MockitoBean
    AccessTokenVerifier accessTokenVerifier;
    @MockitoBean
    com.busanlocalfood.content.SiteContentService siteContentService;
    @MockitoBean
    com.busanlocalfood.admin.service.AdminQueryService adminQueries;
    @MockitoBean
    com.busanlocalfood.admin.service.AdminStorageRetryService adminStorageRetry;
    @MockitoBean
    com.busanlocalfood.recommendation.service.RestaurantRecommendationService recommendations;
    @MockitoBean
    com.busanlocalfood.favorite.service.FavoriteService favoriteService;

    static MockHttpSession loggedInSession(long memberId) {
        MockHttpSession session = new MockHttpSession();
        session.setAttribute(HttpSessionSecurityContextRepository.SPRING_SECURITY_CONTEXT_KEY,
                new SecurityContextImpl(new UsernamePasswordAuthenticationToken(
                        memberId, null, List.of(new SimpleGrantedAuthority("ROLE_USER")))));
        return session;
    }

    static RestaurantDetail detail(BigDecimal lat, BigDecimal lng, boolean owner) {
        return new RestaurantDetail(10L, MAP_NAME, new CategoryRef(1L, "한식"), "부산 해운대구 중동2로10번길 21", null, "설명",
                lat, lng, new BigDecimal("0.0"), 0, new OwnerRef(7L, "작성자"), List.of(), 0, false, owner,
                null, null);
    }

    @BeforeEach
    void stubs() {
        when(restaurantService.categories()).thenReturn(List.of());
        when(reviewSummaryService.summaryFor(anyLong())).thenReturn(
                new com.busanlocalfood.review.dto.ReviewDtos.SummaryResponse("NOT_ENOUGH_REVIEWS", null, 0, null, null,
                        "리뷰 3개 이상이 되면 AI 요약을 볼 수 있습니다."));
        when(reviewService.list(anyLong(), any(), anyInt(), anyInt()))
                .thenReturn(new PageResponse<>(List.of(), 0, 10, 0, 0));
    }
}
