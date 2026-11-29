package com.busanlocalfood.restaurant.service;

import static org.assertj.core.api.Assertions.assertThat;
import static org.mockito.ArgumentMatchers.any;
import static org.mockito.ArgumentMatchers.anyCollection;
import static org.mockito.ArgumentMatchers.anyList;
import static org.mockito.ArgumentMatchers.eq;
import static org.mockito.Mockito.mock;
import static org.mockito.Mockito.verify;
import static org.mockito.Mockito.when;

import com.busanlocalfood.image.service.ImageUrls;
import com.busanlocalfood.image.service.StorageCleanup;
import com.busanlocalfood.image.repository.RestaurantImageRepository;
import com.busanlocalfood.member.domain.Member;
import com.busanlocalfood.member.repository.MemberRepository;
import com.busanlocalfood.restaurant.domain.Category;
import com.busanlocalfood.restaurant.domain.Restaurant;
import com.busanlocalfood.restaurant.dto.RestaurantDtos.RestaurantSummary;
import com.busanlocalfood.restaurant.repository.CategoryRepository;
import com.busanlocalfood.restaurant.repository.RestaurantRepository;
import java.time.LocalDate;
import java.util.Collection;
import java.util.List;
import java.util.Optional;
import java.util.stream.LongStream;
import org.junit.jupiter.api.BeforeEach;
import org.junit.jupiter.api.Test;
import org.springframework.data.domain.Pageable;
import org.springframework.test.util.ReflectionTestUtils;
import org.springframework.transaction.PlatformTransactionManager;

/** 메인 화면의 오늘의 추천, 리뷰가 많은 맛집, 카카오맵 링크. 리포지토리는 목이다. DB 없이 실행한다. */
class RestaurantHomeQueryTest {

    private RestaurantRepository restaurants;
    private RestaurantImageRepository images;
    private RestaurantService service;
    private Category category;
    private Member owner;

    @BeforeEach
    void setUp() {
        restaurants = mock(RestaurantRepository.class);
        images = mock(RestaurantImageRepository.class);
        service = new RestaurantService(restaurants, mock(CategoryRepository.class), mock(MemberRepository.class),
                images, mock(com.busanlocalfood.review.repository.ReviewRepository.class),
                mock(com.busanlocalfood.review.repository.ReviewSummaryRepository.class),
                mock(com.busanlocalfood.favorite.repository.FavoriteRepository.class), mock(StorageCleanup.class),
                mock(ImageUrls.class), mock(PlatformTransactionManager.class));
        category = mock(Category.class);
        when(category.getId()).thenReturn(1L);
        when(category.getName()).thenReturn("한식");
        owner = Member.create("owner@example.com", "hash", "작성자", null);
        when(images.findByRestaurantIdInOrderBySortOrderAscIdAsc(anyList())).thenReturn(List.of());
        List<Long> ids = LongStream.rangeClosed(1, 40).boxed().toList();
        when(restaurants.findAllIds()).thenReturn(ids);
        when(restaurants.findByIdIn(anyCollection())).thenAnswer(inv -> {
            Collection<Long> wanted = inv.getArgument(0);
            // 저장소는 순서를 보장하지 않으므로 거꾸로 돌려준다. 서비스가 고른 순서로 다시 맞춰야 한다.
            return wanted.stream().sorted((a, b) -> Long.compare(b, a)).map(this::restaurant).toList();
        });
    }

    private Restaurant restaurant(long id) {
        Restaurant r = Restaurant.create(owner, category,
                new Restaurant.RestaurantFields("맛집" + id, "부산 해운대구", null, "설명", null, null));
        ReflectionTestUtils.setField(r, "id", id);
        return r;
    }

    private static List<Long> idsOf(List<RestaurantSummary> items) {
        return items.stream().map(RestaurantSummary::id).toList();
    }

    @Test
    void 오늘의_추천은_같은_날에는_같고_날이_바뀌면_달라진다() {
        List<Long> first = idsOf(service.picksOfDay(LocalDate.of(2026, 11, 30), 6));
        List<Long> again = idsOf(service.picksOfDay(LocalDate.of(2026, 11, 30), 6));
        List<Long> nextDay = idsOf(service.picksOfDay(LocalDate.of(2026, 12, 1), 6));

        assertThat(first).hasSize(6).doesNotHaveDuplicates().isEqualTo(again);
        assertThat(nextDay).hasSize(6).isNotEqualTo(first);
    }

    @Test
    void 오늘의_추천은_저장소_순서와_상관없이_고른_순서를_지킨다() {
        List<Long> picked = idsOf(service.picksOfDay(LocalDate.of(2026, 11, 30), 6));
        assertThat(picked).isNotEqualTo(picked.stream().sorted((a, b) -> Long.compare(b, a)).toList());
    }

    @Test
    void 맛집이_없으면_오늘의_추천은_비어_있고_맛집을_읽지_않는다() {
        when(restaurants.findAllIds()).thenReturn(List.of());
        assertThat(service.picksOfDay(LocalDate.of(2026, 11, 30), 6)).isEmpty();
        verify(restaurants, org.mockito.Mockito.never()).findByIdIn(any());
    }

    @Test
    void 리뷰가_많은_맛집은_리뷰가_있는_맛집만_개수만큼_읽는다() {
        when(restaurants.findByReviewCountGreaterThanOrderByReviewCountDescAverageRatingDescIdDesc(eq(0),
                any(Pageable.class))).thenReturn(List.of(restaurant(3), restaurant(7)));

        assertThat(idsOf(service.mostReviewed(8))).containsExactly(3L, 7L);
        verify(restaurants).findByReviewCountGreaterThanOrderByReviewCountDescAverageRatingDescIdDesc(eq(0),
                eq(Pageable.ofSize(8)));
    }

    @Test
    void 카카오맵_주소는_숫자_장소_ID만_만든다() {
        when(restaurants.findKakaoPlaceIdById(1L)).thenReturn(Optional.of("16722795"));
        when(restaurants.findKakaoPlaceIdById(2L)).thenReturn(Optional.of("12/../evil"));
        when(restaurants.findKakaoPlaceIdById(3L)).thenReturn(Optional.empty());

        assertThat(service.kakaoPlaceUrl(1L)).contains("https://place.map.kakao.com/16722795");
        assertThat(service.kakaoPlaceUrl(2L)).isEmpty();
        assertThat(service.kakaoPlaceUrl(3L)).isEmpty();
    }
}
