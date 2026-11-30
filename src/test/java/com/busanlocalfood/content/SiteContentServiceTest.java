package com.busanlocalfood.content;

import static org.assertj.core.api.Assertions.assertThat;

import com.busanlocalfood.content.SiteContent.NearestSubway;
import com.busanlocalfood.content.SiteContent.Notice;
import com.busanlocalfood.content.SiteContent.PhotoCredit;
import com.busanlocalfood.content.SiteContent.Story;
import com.fasterxml.jackson.databind.DeserializationFeature;
import com.fasterxml.jackson.databind.ObjectMapper;
import com.fasterxml.jackson.datatype.jsr310.JavaTimeModule;
import java.io.IOException;
import java.nio.charset.StandardCharsets;
import java.nio.file.Files;
import java.nio.file.Path;
import java.util.ArrayList;
import java.util.Arrays;
import java.util.List;
import java.util.Set;
import java.util.regex.Matcher;
import java.util.regex.Pattern;
import org.junit.jupiter.api.BeforeAll;
import org.junit.jupiter.api.Test;
import org.springframework.core.io.ClassPathResource;

/**
 * 리소스의 공지사항·맛집 이야기·사진 출처 파일을 실제로 읽는다. 애플리케이션과 같이 알 수 없는 필드는 거부한다.
 * 개수, 순서, 이어지는 맛집 조건, 사진 파일과 출처의 짝을 확인한다.
 */
class SiteContentServiceTest {

    /** 004 카테고리 시드. 이야기의 category는 이 이름이어야 맛집 목록으로 이어진다. */
    private static final Set<String> CATEGORIES = Set.of("한식", "중식", "일식", "양식", "분식", "카페·디저트",
            "해산물", "고기·구이", "술집", "기타");

    private static SiteContentService content;

    @BeforeAll
    static void load() {
        ObjectMapper mapper = new ObjectMapper().registerModule(new JavaTimeModule())
                .enable(DeserializationFeature.FAIL_ON_UNKNOWN_PROPERTIES);
        content = new SiteContentService(mapper);
    }

    @Test
    void 공지는_5개에서_10개이고_고정_공지가_먼저_나온다() {
        List<Notice> notices = content.notices();
        assertThat(notices).hasSizeBetween(5, 10);
        assertThat(notices.stream().map(Notice::id).distinct().count()).isEqualTo(notices.size());
        int firstUnpinned = notices.indexOf(notices.stream().filter(n -> !n.pinned()).findFirst().orElseThrow());
        assertThat(notices.subList(0, firstUnpinned)).allMatch(Notice::pinned);
        assertThat(notices.subList(firstUnpinned, notices.size())).noneMatch(Notice::pinned);
        assertThat(notices).allMatch(n -> !n.body().isEmpty() && !n.title().isBlank());
    }

    @Test
    void 최신_공지와_배너는_게시일_순이다() {
        List<Notice> latest = content.latestNotices(5);
        assertThat(latest).hasSize(5);
        for (int i = 1; i < latest.size(); i++) {
            assertThat(latest.get(i - 1).publishedAt()).isAfterOrEqualTo(latest.get(i).publishedAt());
        }
        assertThat(content.bannerNotice()).contains(latest.get(0));
        assertThat(content.notice(latest.get(0).id())).contains(latest.get(0));
        assertThat(content.notice(-1)).isEmpty();
    }

    @Test
    void 이야기는_10개에서_15개이고_주소와_이어지는_맛집_조건이_있다() {
        List<Story> stories = content.stories();
        assertThat(stories).hasSizeBetween(10, 15);
        assertThat(stories.stream().map(Story::slug).distinct().count()).isEqualTo(stories.size());
        assertThat(stories).allMatch(s -> s.slug().matches("[a-z0-9-]+"));
        assertThat(stories).allMatch(s -> !s.sections().isEmpty()
                && s.sections().stream().allMatch(sec -> !sec.paragraphs().isEmpty()));
        assertThat(stories).allMatch(s -> s.related() != null
                && (s.related().keyword() != null || s.related().category() != null));
        assertThat(stories).filteredOn(s -> s.related().category() != null)
                .allMatch(s -> CATEGORIES.contains(s.related().category()));
        for (int i = 1; i < stories.size(); i++) {
            assertThat(stories.get(i - 1).publishedAt()).isAfterOrEqualTo(stories.get(i).publishedAt());
        }
    }

    @Test
    void 주제로_거르면_그_주제만_남는다() {
        String theme = content.themes().get(0);
        assertThat(content.stories(theme)).isNotEmpty().allMatch(s -> s.theme().equals(theme));
        assertThat(content.stories(null)).hasSameSizeAs(content.stories());
    }

    @Test
    void 사진은_파일과_출처가_모두_있을_때만_쓴다() {
        for (PhotoCredit credit : content.credits()) {
            assertThat(new ClassPathResource("static/images/content/" + credit.file()).exists()).isTrue();
            assertThat(credit.author()).isNotBlank();
            assertThat(credit.license()).matches("(?i)(CC0.*|Public domain|CC BY(-SA)? \\d\\.\\d.*)");
            assertThat(credit.sourceUrl()).startsWith("https://commons.wikimedia.org/");
        }
        for (Story story : content.stories()) {
            if (story.image() != null) {
                assertThat(content.creditForUrl(story.image())).isPresent();
            }
        }
    }

    @Test
    void 카카오_장소_ID로_분류와_지역_음식_태그를_찾는다() {
        var place = content.place("16722795").orElseThrow();
        assertThat(place.kakaoCategory()).isEqualTo("한식 > 국수");
        assertThat(place.regionTags()).containsExactly("해운대구", "중동");
        assertThat(place.foodTags()).contains("국수");
        assertThat(content.place(null)).isEmpty();
        assertThat(content.place("0")).isEmpty();
    }

    @Test
    void 직선거리_표시는_1km_미만은_10m_단위_이상은_0_1km_단위다() {
        assertThat(new NearestSubway("중동역", "부산2호선", 468).distanceText()).isEqualTo("약 470m");
        assertThat(new NearestSubway("중동역", "부산2호선", 994).distanceText()).isEqualTo("약 990m");
        assertThat(new NearestSubway("중동역", "부산2호선", 995).distanceText()).isEqualTo("약 1.0km");
        assertThat(new NearestSubway("센텀시티역", "부산2호선", 1450).distanceText()).isEqualTo("약 1.5km");
        assertThat(new NearestSubway("신평역", "부산1호선", 9642).distanceText()).isEqualTo("약 9.6km");
    }

    @Test
    void 초기_맛집_128곳은_가까운_지하철역과_직선거리를_갖고_소개_문구와_같다() throws IOException {
        String places = Files.readString(Path.of("src/main/resources/content/restaurant-places.json"),
                StandardCharsets.UTF_8);
        Matcher idMatcher = Pattern.compile("\"kakaoPlaceId\": \"(\\d+)\"").matcher(places);
        List<String> ids = new ArrayList<>();
        while (idMatcher.find()) {
            ids.add(idMatcher.group(1));
        }
        assertThat(ids).hasSize(128);
        String sql = Files.readString(Path.of("db/manual/010_seed_busan_restaurants.sql"), StandardCharsets.UTF_8);
        for (String id : ids) {
            NearestSubway subway = content.place(id).orElseThrow().nearestSubway();
            assertThat(subway).as("지하철역 정보: %s", id).isNotNull();
            assertThat(subway.name()).endsWith("역");
            assertThat(subway.line()).isNotBlank();
            assertThat(subway.distanceMeters()).isBetween(1, 20000);
            String block = Arrays.stream(sql.split("INSERT INTO restaurant"))
                    .filter(b -> b.contains("'" + id + "'\nFROM")).findFirst().orElseThrow();
            Matcher descMatcher = Pattern.compile("\n       '((?:[^']|'')*)',\n").matcher(block);
            assertThat(descMatcher.find()).as("소개 문구: %s", id).isTrue();
            assertThat(descMatcher.group(1)).as("소개 문구에 지하철역이 없다: %s", id).contains(
                    "가장 가까운 지하철역은 " + subway.name() + "(" + subway.line() + ")이고, 직선거리는 "
                            + subway.distanceText() + "입니다.");
        }
    }
}
