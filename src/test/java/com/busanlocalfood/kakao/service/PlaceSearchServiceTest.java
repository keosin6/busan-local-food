package com.busanlocalfood.kakao.service;

import static org.assertj.core.api.Assertions.assertThat;
import static org.mockito.ArgumentMatchers.anyInt;
import static org.mockito.ArgumentMatchers.anyString;
import static org.mockito.Mockito.mock;
import static org.mockito.Mockito.never;
import static org.mockito.Mockito.verify;
import static org.mockito.Mockito.when;

import com.busanlocalfood.kakao.service.KakaoKeywordResponse.Document;
import com.busanlocalfood.kakao.service.KakaoKeywordResponse.Meta;
import com.busanlocalfood.kakao.service.PlaceSearchService.PlaceSearchResult;
import com.busanlocalfood.kakao.service.PlaceSearchService.Status;
import java.util.List;
import org.junit.jupiter.api.Test;

class PlaceSearchServiceTest {

    private final KakaoPlaceClient client = mock(KakaoPlaceClient.class);
    private final PlaceSearchService service = new PlaceSearchService(client);

    private static Document doc(String id, String name, String x, String y) {
        return new Document(id, name, "음식점 > 한식", "051-111-2222", "부산 중구 남포동 1", "부산 중구 중앙대로 1",
                x, y, "https://place.map.kakao.com/" + id);
    }

    @Test
    void 정상_검색은_좌표를_경도_위도_순서로_옮기고_다음_페이지_여부를_알려_준다() {
        when(client.configured()).thenReturn(true);
        when(client.keywordSearch(anyString(), anyInt(), anyInt())).thenReturn(new KakaoKeywordResponse(
                new Meta(40, 40, false), List.of(doc("1", "맛집A", "129.0300", "35.0970"))));

        PlaceSearchResult result = service.search("남포동 맛집", 1);

        assertThat(result.status()).isEqualTo(Status.OK);
        assertThat(result.items()).hasSize(1);
        var item = result.items().get(0);
        assertThat(item.name()).isEqualTo("맛집A");
        assertThat(item.longitude()).isEqualTo(129.03);
        assertThat(item.latitude()).isEqualTo(35.097);
        assertThat(item.roadAddress()).isEqualTo("부산 중구 중앙대로 1");
        assertThat(item.address()).isEqualTo("부산 중구 남포동 1");
        assertThat(item.placeUrl()).isEqualTo("https://place.map.kakao.com/1");
        assertThat(result.hasNext()).isTrue();
        assertThat(result.totalCount()).isEqualTo(40);
    }

    @Test
    void 결과가_없으면_EMPTY와_자연스러운_안내를_준다() {
        when(client.configured()).thenReturn(true);
        when(client.keywordSearch(anyString(), anyInt(), anyInt())).thenReturn(new KakaoKeywordResponse(
                new Meta(0, 0, true), List.of()));

        PlaceSearchResult result = service.search("없는곳xyz", 1);

        assertThat(result.status()).isEqualTo(Status.EMPTY);
        assertThat(result.message()).contains("찾지 못했습니다");
        assertThat(result.items()).isEmpty();
    }

    @Test
    void 검색어가_비었거나_50자를_넘으면_호출하지_않는다() {
        assertThat(service.search("   ", 1).status()).isEqualTo(Status.INVALID);
        assertThat(service.search(null, 1).status()).isEqualTo(Status.INVALID);
        assertThat(service.search("가".repeat(51), 1).status()).isEqualTo(Status.INVALID);
        verify(client, never()).keywordSearch(anyString(), anyInt(), anyInt());
    }

    @Test
    void 키가_없으면_NOT_CONFIGURED이고_카카오를_호출하지_않는다() {
        when(client.configured()).thenReturn(false);

        PlaceSearchResult result = service.search("서면", 1);

        assertThat(result.status()).isEqualTo(Status.NOT_CONFIGURED);
        verify(client, never()).keywordSearch(anyString(), anyInt(), anyInt());
    }

    @Test
    void 카카오_장애는_예외가_아니라_UNAVAILABLE_상태로_돌아온다() {
        when(client.configured()).thenReturn(true);
        when(client.keywordSearch(anyString(), anyInt(), anyInt()))
                .thenThrow(new KakaoPlaceClient.UnavailableException("장애"));

        PlaceSearchResult result = service.search("광안리", 2);

        assertThat(result.status()).isEqualTo(Status.UNAVAILABLE);
        assertThat(result.items()).isEmpty();
        assertThat(result.page()).isEqualTo(2);
    }

    @Test
    void 페이지는_1에서_45_사이로_줄이고_크기는_15로_고정한다() {
        when(client.configured()).thenReturn(true);
        when(client.keywordSearch(anyString(), anyInt(), anyInt())).thenReturn(new KakaoKeywordResponse(
                new Meta(1, 1, true), List.of(doc("1", "맛집A", "129.0", "35.0"))));

        assertThat(service.search("전포동", 999).page()).isEqualTo(45);
        assertThat(service.search("전포동", -5).page()).isEqualTo(1);
        verify(client).keywordSearch("전포동", 45, 15);
        verify(client).keywordSearch("전포동", 1, 15);
    }

    @Test
    void 좌표가_숫자가_아니거나_이름이_없는_항목은_건너뛴다() {
        List<PlaceSearchService.PlaceItem> items = PlaceSearchService.toItems(new KakaoKeywordResponse(null, List.of(
                doc("1", "정상", "129.0", "35.0"),
                doc("2", "좌표깨짐", "abc", "35.0"),
                doc("3", " ", "129.0", "35.0"),
                doc("4", "좌표없음", null, null))));

        assertThat(items).extracting(PlaceSearchService.PlaceItem::name).containsExactly("정상");
    }

    @Test
    void 메타가_없어도_항목으로_총개수를_대신한다() {
        when(client.configured()).thenReturn(true);
        when(client.keywordSearch(anyString(), anyInt(), anyInt())).thenReturn(new KakaoKeywordResponse(
                null, List.of(doc("1", "맛집A", "129.0", "35.0"))));

        PlaceSearchResult result = service.search("해운대", 1);

        assertThat(result.totalCount()).isEqualTo(1);
        assertThat(result.hasNext()).isFalse();
    }
}
