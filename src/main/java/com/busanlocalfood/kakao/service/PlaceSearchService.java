package com.busanlocalfood.kakao.service;

import java.util.ArrayList;
import java.util.List;
import org.springframework.stereotype.Service;

/**
 * 카카오 장소 검색 서비스. 검색어와 페이지를 검사하고, 카카오 응답을 화면용 항목으로 바꾼다.
 * 카카오 장애는 예외로 나가지 않고 상태(UNAVAILABLE)로 돌아온다. 기존 맛집 조회 기능과 분리되어 있다.
 */
@Service
public class PlaceSearchService {

    public static final int PAGE_SIZE = 15;
    public static final int MAX_PAGE = 45;
    public static final int MAX_KEYWORD_LENGTH = 50;

    public enum Status { OK, EMPTY, INVALID, NOT_CONFIGURED, UNAVAILABLE }

    /** 화면에 보여 줄 장소 한 건. 카카오의 원본 객체를 그대로 노출하지 않는다. */
    public record PlaceItem(String id, String name, String category, String roadAddress, String address,
                            String phone, double latitude, double longitude, String placeUrl) {
    }

    public record PlaceSearchResult(Status status, String message, String keyword, int page, boolean hasNext,
                                    int totalCount, List<PlaceItem> items) {
    }

    private final KakaoPlaceClient client;

    public PlaceSearchService(KakaoPlaceClient client) {
        this.client = client;
    }

    public PlaceSearchResult search(String rawKeyword, int rawPage) {
        String keyword = rawKeyword == null ? "" : rawKeyword.trim();
        int page = clampPage(rawPage);
        if (keyword.isEmpty() || keyword.length() > MAX_KEYWORD_LENGTH) {
            return new PlaceSearchResult(Status.INVALID, "검색어는 1~50자로 입력해 주세요.", keyword, page, false, 0,
                    List.of());
        }
        if (!client.configured()) {
            return new PlaceSearchResult(Status.NOT_CONFIGURED,
                    "장소 검색은 지금 사용할 수 없습니다. 관리자에게 카카오 API 설정을 요청해 주세요.", keyword, page, false, 0,
                    List.of());
        }
        KakaoKeywordResponse response;
        try {
            response = client.keywordSearch(keyword, page, PAGE_SIZE);
        } catch (KakaoPlaceClient.UnavailableException | KakaoPlaceClient.NotConfiguredException e) {
            return new PlaceSearchResult(Status.UNAVAILABLE,
                    "장소 검색을 불러오지 못했습니다. 잠시 후 다시 시도해 주세요.", keyword, page, false, 0, List.of());
        }
        List<PlaceItem> items = toItems(response);
        int total = response.meta() == null || response.meta().totalCount() == null ? items.size()
                : response.meta().totalCount();
        boolean hasNext = response.meta() != null && Boolean.FALSE.equals(response.meta().isEnd()) && page < MAX_PAGE;
        if (items.isEmpty()) {
            return new PlaceSearchResult(Status.EMPTY, "\"" + keyword + "\"에 대한 장소를 찾지 못했습니다. 다른 검색어를 입력해 보세요.",
                    keyword, page, false, 0, List.of());
        }
        return new PlaceSearchResult(Status.OK, null, keyword, page, hasNext, total, items);
    }

    static int clampPage(int page) {
        return Math.max(1, Math.min(page, MAX_PAGE));
    }

    /** 좌표가 숫자가 아니거나 이름이 없는 항목은 건너뛴다. */
    static List<PlaceItem> toItems(KakaoKeywordResponse response) {
        List<PlaceItem> items = new ArrayList<>();
        if (response == null || response.documents() == null) {
            return items;
        }
        for (KakaoKeywordResponse.Document d : response.documents()) {
            Double longitude = parseCoordinate(d.x());
            Double latitude = parseCoordinate(d.y());
            if (d.placeName() == null || d.placeName().isBlank() || longitude == null || latitude == null) {
                continue;
            }
            items.add(new PlaceItem(d.id(), d.placeName(), d.categoryName(), d.roadAddressName(), d.addressName(),
                    d.phone(), latitude, longitude, d.placeUrl()));
        }
        return items;
    }

    private static Double parseCoordinate(String value) {
        if (value == null || value.isBlank()) {
            return null;
        }
        try {
            return Double.parseDouble(value);
        } catch (NumberFormatException e) {
            return null;
        }
    }
}
