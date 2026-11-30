package com.busanlocalfood.review.service;

import static org.assertj.core.api.Assertions.assertThat;
import static org.mockito.Mockito.mock;
import static org.mockito.Mockito.never;
import static org.mockito.Mockito.verify;
import static org.mockito.Mockito.verifyNoInteractions;
import static org.mockito.Mockito.when;

import com.busanlocalfood.ai.config.OpenRouterProperties;
import com.busanlocalfood.ai.service.ChatCompletionClient;
import com.busanlocalfood.restaurant.domain.Restaurant;
import com.busanlocalfood.restaurant.repository.RestaurantRepository;
import com.busanlocalfood.review.repository.ReviewRepository;
import com.busanlocalfood.review.repository.ReviewSummaryRepository;
import java.math.BigDecimal;
import java.util.Optional;
import org.junit.jupiter.api.BeforeEach;
import org.junit.jupiter.api.Test;
import org.springframework.transaction.PlatformTransactionManager;

/** AI 리뷰 요약의 상태 구분: 리뷰 부족, AI 미설정(꺼짐), 그리고 두 경우 모두 AI를 부르지 않는지. DB 없이 실행한다. */
class ReviewSummaryStatusTest {

    private RestaurantRepository restaurants;
    private ReviewSummaryRepository summaries;
    private ChatCompletionClient client;

    @BeforeEach
    void setUp() {
        restaurants = mock(RestaurantRepository.class);
        summaries = mock(ReviewSummaryRepository.class);
        client = mock(ChatCompletionClient.class);
        when(summaries.findByRestaurantId(1L)).thenReturn(Optional.empty());
    }

    private ReviewSummaryService service(OpenRouterProperties properties) {
        return new ReviewSummaryService(restaurants, mock(ReviewRepository.class), summaries, client, properties,
                mock(PlatformTransactionManager.class));
    }

    private void restaurantWithReviews(int count) {
        Restaurant restaurant = mock(Restaurant.class);
        when(restaurant.getReviewCount()).thenReturn(count);
        when(restaurant.getAverageRating()).thenReturn(new BigDecimal("4.0"));
        when(restaurants.findById(1L)).thenReturn(Optional.of(restaurant));
    }

    @Test
    void AI가_설정되지_않으면_꺼짐_안내를_주고_재시도_안내는_하지_않는다() {
        restaurantWithReviews(5);
        var response = service(new OpenRouterProperties("https://openrouter.ai/api/v1", "", "", 10)).summaryFor(1L);

        assertThat(response.status()).isEqualTo("UNAVAILABLE");
        assertThat(response.message()).isEqualTo(ReviewSummaryService.MESSAGE_DISABLED)
                .doesNotContain("다시 시도");
        assertThat(response.reviewCount()).isEqualTo(5);
        verifyNoInteractions(client);
    }

    @Test
    void 리뷰가_3개_미만이면_설정과_무관하게_리뷰_부족_안내다() {
        restaurantWithReviews(2);
        var response = service(new OpenRouterProperties("https://openrouter.ai/api/v1", "", "", 10)).summaryFor(1L);

        assertThat(response.status()).isEqualTo("NOT_ENOUGH_REVIEWS");
        assertThat(response.message()).isEqualTo(ReviewSummaryService.MESSAGE_NOT_ENOUGH);
        verify(summaries, never()).findByRestaurantId(1L);
        verifyNoInteractions(client);
    }

    @Test
    void 꺼짐_안내와_실패_안내는_서로_다르다() {
        assertThat(ReviewSummaryService.MESSAGE_DISABLED).isNotEqualTo(ReviewSummaryService.MESSAGE_UNAVAILABLE);
    }
}
