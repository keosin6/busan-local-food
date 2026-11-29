package com.busanlocalfood.kakao.service;

import com.fasterxml.jackson.annotation.JsonIgnoreProperties;
import com.fasterxml.jackson.annotation.JsonProperty;
import java.util.List;

/**
 * 카카오 "키워드로 장소 검색" 응답 중 사용하는 부분만 옮긴 모델.
 * 필드명은 카카오 응답의 snake_case 키를 그대로 따른다. 모르는 필드는 무시한다.
 * x는 경도(longitude), y는 위도(latitude)이며, 응답에서 문자열로 온다.
 */
@JsonIgnoreProperties(ignoreUnknown = true)
public record KakaoKeywordResponse(Meta meta, List<Document> documents) {

    @JsonIgnoreProperties(ignoreUnknown = true)
    public record Meta(@JsonProperty("total_count") Integer totalCount,
                       @JsonProperty("pageable_count") Integer pageableCount,
                       @JsonProperty("is_end") Boolean isEnd) {
    }

    @JsonIgnoreProperties(ignoreUnknown = true)
    public record Document(String id,
                           @JsonProperty("place_name") String placeName,
                           @JsonProperty("category_name") String categoryName,
                           @JsonProperty("phone") String phone,
                           @JsonProperty("address_name") String addressName,
                           @JsonProperty("road_address_name") String roadAddressName,
                           String x,
                           String y,
                           @JsonProperty("place_url") String placeUrl) {
    }
}
