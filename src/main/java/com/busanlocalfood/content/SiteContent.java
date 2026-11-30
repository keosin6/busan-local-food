package com.busanlocalfood.content;

import java.time.LocalDate;
import java.util.List;

/**
 * 공지사항, 맛집 이야기, 사진 출처. DB가 아니라 src/main/resources/content의 JSON 파일에서 읽는다.
 * 운영팀이 직접 쓰는 글이라 화면에서 고치지 않고, 바꿀 때는 파일을 고쳐 배포한다.
 */
public final class SiteContent {

    private SiteContent() {
    }

    /** 공지사항 한 건. pinned는 목록 위에 고정한다. */
    public record Notice(int id, String category, String title, LocalDate publishedAt, boolean pinned,
                         List<String> body) {
        /** 목록과 메인 화면에 쓰는 첫 문단 일부. */
        public String preview() {
            String first = body == null || body.isEmpty() ? "" : body.get(0);
            return first.length() <= 80 ? first : first.substring(0, 80) + "…";
        }
    }

    /** 맛집 이야기 한 편. image는 static/images/content 아래 파일 이름이다. 파일이 없으면 null로 바꿔 쓴다. */
    public record Story(String slug, String theme, String title, String summary, LocalDate publishedAt,
                        String image, String imageAlt, List<Section> sections, Related related) {
        Story withImage(String resolved) {
            return new Story(slug, theme, title, summary, publishedAt, resolved, imageAlt, sections, related);
        }
    }

    public record Section(String heading, List<String> paragraphs) {
    }

    /**
     * 초기 데이터 맛집의 카카오 정보 (content/restaurant-places.json). 카카오 장소 ID로 맛집과 잇는다.
     * kakaoCategory는 카카오 분류, regionTags는 구·동, foodTags는 음식 종류다. 모두 카카오 응답에서 온 값이다.
     * nearestSubway는 카카오 카테고리 검색(지하철역)으로 구한 가장 가까운 역이며, 없으면 null이다.
     */
    public record PlaceInfo(String kakaoPlaceId, String kakaoCategory, List<String> regionTags,
                            List<String> foodTags, NearestSubway nearestSubway) {
    }

    /**
     * 가장 가까운 지하철역. distanceMeters는 맛집 좌표에서 역까지의 직선거리(m)다. 도보 거리가 아니다.
     * 소개 문구(db/manual/010)와 같은 규칙으로 표시한다. 바꾸면 두 곳을 함께 고친다.
     */
    public record NearestSubway(String name, String line, int distanceMeters) {

        /** 1km 미만은 10m 단위, 그 이상은 0.1km 단위로 줄인 "약 470m", "약 1.5km" 형태. */
        public String distanceText() {
            if (distanceMeters < 995) {
                return "약 " + ((distanceMeters + 5) / 10 * 10) + "m";
            }
            int tenths = (distanceMeters + 50) / 100;
            return "약 " + (tenths / 10) + "." + (tenths % 10) + "km";
        }
    }

    /** 이야기와 이어지는 맛집 목록 조건. keyword(이름·주소 검색)와 category(카테고리 이름) 중 하나 이상을 쓴다. */
    public record Related(String label, String keyword, String category) {
    }

    /**
     * 자유 라이선스 사진의 출처. file은 static/images/content 아래 파일 이름이다.
     * subject는 사진 속 음식·장소 이름이다. 특정 가게의 사진이 아니다.
     * link는 메인 화면에서 누르면 갈 맛집 목록 조건으로, "keyword:국밥"처럼 검색어를 쓰거나
     * "category:분식"처럼 카테고리 이름을 쓴다. 카테고리 ID는 DB마다 다를 수 있어 이름으로 적는다.
     */
    public record PhotoCredit(String file, String subject, String title, String author, String license,
                              String licenseUrl, String sourceUrl, String link) {
        public String url() {
            return SiteContentService.IMAGE_URL + file;
        }
    }
}
