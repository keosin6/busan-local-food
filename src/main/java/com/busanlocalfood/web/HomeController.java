package com.busanlocalfood.web;

import com.busanlocalfood.content.SiteContent.PhotoCredit;
import com.busanlocalfood.content.SiteContentService;
import com.busanlocalfood.favorite.service.FavoriteService;
import com.busanlocalfood.favorite.web.FavoriteNotices;
import com.busanlocalfood.member.web.ScreenSession;
import com.busanlocalfood.restaurant.dto.RestaurantDtos.CategoryResponse;
import com.busanlocalfood.restaurant.dto.RestaurantDtos.PageResponse;
import com.busanlocalfood.restaurant.dto.RestaurantDtos.RestaurantSummary;
import com.busanlocalfood.restaurant.service.RestaurantService;
import java.time.LocalDate;
import java.time.ZoneId;
import java.util.ArrayList;
import java.util.LinkedHashSet;
import java.util.List;
import java.util.Set;
import org.springframework.stereotype.Controller;
import org.springframework.ui.Model;
import org.springframework.web.bind.annotation.GetMapping;
import org.springframework.web.bind.annotation.RequestParam;
import org.springframework.web.util.UriComponentsBuilder;

/**
 * 공개 메인 홈 `/` (FUNCTION_SPEC F1-08). 누구나 볼 수 있다.
 * 검색, 지역 탐색, 안내 배너, 서비스 소개, 오늘의 추천, 리뷰가 많은 맛집, 지역별·음식 종류별 맛집, 최근 등록 맛집,
 * 사진으로 보는 부산 음식, 맛집 이야기, 공지사항, 추천 검색어를 차례로 보여 준다.
 * 로그인 회원에게만 카드의 찜 버튼 상태를 계산한다. 홈은 AI를 부르지 않는다.
 */
@Controller
public class HomeController {

    static final String VIEW = "home";
    static final int LATEST_COUNT = 8;
    static final int PICK_COUNT = 6;
    static final int POPULAR_COUNT = 8;
    static final int SHELF_COUNT = 8;
    static final int STORY_COUNT = 6;
    static final int NOTICE_COUNT = 5;
    static final ZoneId SERVICE_ZONE = ZoneId.of("Asia/Seoul");

    /** 부산 16개 구·군. 지역 메뉴는 주소 검색으로 이어진다. */
    static final List<String> DISTRICTS = List.of("해운대구", "수영구", "부산진구", "중구", "동구", "동래구", "남구",
            "연제구", "금정구", "사하구", "사상구", "북구", "강서구", "기장군", "영도구", "서구");

    /** '지역별 추천 맛집' 탭에 먼저 보여 줄 지역. 나머지 지역은 지역 메뉴에서 고른다. */
    static final List<String> FEATURED_DISTRICTS = List.of("해운대구", "수영구", "부산진구", "중구", "동래구", "기장군");

    /** 운영팀이 고른 추천 검색어. 실제 검색 기록을 집계한 순위가 아니다. */
    static final List<SearchLink> SUGGESTED = List.of(
            SearchLink.keyword("돼지국밥", "국밥"), SearchLink.keyword("밀면", "밀면"),
            SearchLink.category("회·해산물", "해산물"), SearchLink.category("곱창·고기", "고기·구이"),
            SearchLink.keyword("만두", "만두"), SearchLink.category("짬뽕·중식", "중식"),
            SearchLink.category("돈까스·초밥", "일식"), SearchLink.category("커피·디저트", "카페·디저트"));

    /**
     * '부산 대표 음식 맛집' 탭. 가게 이름 검색어 또는 카테고리로 고른다. 리뷰·평점과 무관해서 리뷰가 없어도 채워진다.
     * 운영팀의 품질 평가가 아니라 음식 종류로 묶은 목록이다.
     */
    static final List<SearchLink> SIGNATURE = List.of(
            SearchLink.keyword("돼지국밥", "국밥"), SearchLink.keyword("밀면", "밀면"),
            SearchLink.category("회·해산물", "해산물"), SearchLink.keyword("만두", "만두"),
            SearchLink.category("곱창·고기구이", "고기·구이"));

    private final RestaurantService restaurantService;
    private final FavoriteService favoriteService;
    private final SiteContentService content;

    public HomeController(RestaurantService restaurantService, FavoriteService favoriteService,
                          SiteContentService content) {
        this.restaurantService = restaurantService;
        this.favoriteService = favoriteService;
        this.content = content;
    }

    @GetMapping("/")
    public String home(@RequestParam(name = "favorite", required = false) String favorite,
                       @RequestParam(name = "favoriteError", required = false) String favoriteError,
                       Model model) {
        List<CategoryResponse> categories = restaurantService.categories();
        List<RestaurantSummary> latest = restaurantService.latest(LATEST_COUNT);
        List<RestaurantSummary> picks = restaurantService.picksOfDay(LocalDate.now(SERVICE_ZONE), PICK_COUNT);
        List<RestaurantSummary> popular = restaurantService.mostReviewed(POPULAR_COUNT);
        List<Shelf> regionShelves = regionShelves();
        List<Shelf> categoryShelves = categoryShelves(categories);
        List<Shelf> signatureShelves = signatureShelves(categories);

        Set<Long> shownIds = new LinkedHashSet<>();
        latest.forEach(r -> shownIds.add(r.id()));
        Long viewerId = ScreenSession.currentMemberId().orElse(null);
        Set<Long> favorited = viewerId == null || shownIds.isEmpty() ? Set.of()
                : favoriteService.favoritedAmong(viewerId, List.copyOf(shownIds));

        model.addAttribute("latest", latest);
        model.addAttribute("picks", picks);
        model.addAttribute("popular", popular);
        model.addAttribute("regionShelves", regionShelves);
        model.addAttribute("categoryShelves", categoryShelves);
        model.addAttribute("signatureShelves", signatureShelves);
        model.addAttribute("categories", categories);
        model.addAttribute("districts", DISTRICTS);
        model.addAttribute("suggested", resolve(SUGGESTED, categories));
        model.addAttribute("bannerNotice", content.bannerNotice().orElse(null));
        model.addAttribute("notices", content.latestNotices(NOTICE_COUNT));
        model.addAttribute("stories", content.latestStories(STORY_COUNT));
        model.addAttribute("photos", photoTiles(content.credits(), categories));
        model.addAttribute("favoritedIds", favorited);
        model.addAttribute("favoriteNotice", FavoriteNotices.notice(favorite, favoriteError));
        // 카드 프래그먼트가 쓰는 값. 홈은 목록 조건이 없으므로 고정 값을 준다.
        model.addAttribute("restaurants", latest);
        model.addAttribute("listFrom", "home");
        model.addAttribute("keyword", "");
        model.addAttribute("sort", "latest");
        model.addAttribute("page", 0);
        model.addAttribute("pageSize", LATEST_COUNT);
        return VIEW;
    }

    private List<Shelf> regionShelves() {
        List<Shelf> shelves = new ArrayList<>();
        for (String district : FEATURED_DISTRICTS) {
            List<RestaurantSummary> items = contentOf(restaurantService.list(null, district, "latest", 0, SHELF_COUNT));
            if (!items.isEmpty()) {
                shelves.add(new Shelf("region-" + shelves.size(), district, listUrl(null, district), items));
            }
        }
        return shelves;
    }

    private List<Shelf> categoryShelves(List<CategoryResponse> categories) {
        List<Shelf> shelves = new ArrayList<>();
        for (CategoryResponse category : categories) {
            List<RestaurantSummary> items = contentOf(
                    restaurantService.list(category.id(), null, "latest", 0, SHELF_COUNT));
            if (!items.isEmpty()) {
                shelves.add(new Shelf("category-" + category.id(), category.name(), listUrl(category.id(), null),
                        items));
            }
        }
        return shelves;
    }

    private List<Shelf> signatureShelves(List<CategoryResponse> categories) {
        List<Shelf> shelves = new ArrayList<>();
        for (SearchLink link : SIGNATURE) {
            Long categoryId = link.categoryName() == null ? null : categories.stream()
                    .filter(c -> c.name().equals(link.categoryName())).map(CategoryResponse::id).findFirst().orElse(null);
            if (link.categoryName() != null && categoryId == null) {
                continue;
            }
            List<RestaurantSummary> items = contentOf(
                    restaurantService.list(categoryId, link.keyword(), "latest", 0, SHELF_COUNT));
            if (!items.isEmpty()) {
                shelves.add(new Shelf("signature-" + shelves.size(), link.label(), listUrl(categoryId, link.keyword()),
                        items));
            }
        }
        return shelves;
    }

    private static List<RestaurantSummary> contentOf(PageResponse<RestaurantSummary> page) {
        return page == null || page.content() == null ? List.of() : page.content();
    }

    private static List<SearchLink> resolve(List<SearchLink> links, List<CategoryResponse> categories) {
        List<SearchLink> out = new ArrayList<>();
        for (SearchLink link : links) {
            if (link.categoryName() == null) {
                out.add(link.withUrl(listUrl(null, link.keyword())));
                continue;
            }
            categories.stream().filter(c -> c.name().equals(link.categoryName())).findFirst()
                    .ifPresent(c -> out.add(link.withUrl(listUrl(c.id(), null))));
        }
        return out;
    }

    /** 사진 출처의 link("keyword:..." 또는 "category:...")를 맛집 목록 주소로 바꾼다. 모르는 형식은 전체 목록이다. */
    static List<PhotoTile> photoTiles(List<PhotoCredit> credits, List<CategoryResponse> categories) {
        List<PhotoTile> tiles = new ArrayList<>();
        for (PhotoCredit credit : credits) {
            String link = credit.link() == null ? "" : credit.link();
            String href = "/restaurants";
            if (link.startsWith("keyword:")) {
                href = listUrl(null, link.substring("keyword:".length()));
            } else if (link.startsWith("category:")) {
                String name = link.substring("category:".length());
                href = categories.stream().filter(c -> c.name().equals(name)).findFirst()
                        .map(c -> listUrl(c.id(), null)).orElse(href);
            }
            tiles.add(new PhotoTile(credit.url(), credit.subject(), credit.author() + " · " + credit.license(), href));
        }
        return tiles;
    }

    static String listUrl(Long categoryId, String keyword) {
        UriComponentsBuilder b = UriComponentsBuilder.fromPath("/restaurants");
        if (categoryId != null) {
            b.queryParam("category", categoryId);
        }
        if (keyword != null) {
            b.queryParam("keyword", keyword);
        }
        return b.encode().build().toUriString();
    }

    /** 사진으로 보는 부산 음식의 타일 한 장. credit은 작성자와 라이선스다. */
    public record PhotoTile(String url, String subject, String credit, String href) {
    }

    /** 메인 화면의 가로 목록 한 줄. key는 탭 요소 ID에 쓴다. */
    public record Shelf(String key, String label, String moreUrl, List<RestaurantSummary> items) {
    }

    /** 추천 검색어. 이름·주소 검색어 또는 카테고리 이름 중 하나로 목록 주소를 만든다. */
    public record SearchLink(String label, String keyword, String categoryName, String url) {
        static SearchLink keyword(String label, String keyword) {
            return new SearchLink(label, keyword, null, null);
        }

        static SearchLink category(String label, String categoryName) {
            return new SearchLink(label, null, categoryName, null);
        }

        SearchLink withUrl(String resolved) {
            return new SearchLink(label, keyword, categoryName, resolved);
        }
    }
}
