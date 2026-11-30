package com.busanlocalfood.content;

import com.busanlocalfood.content.SiteContent.Notice;
import com.busanlocalfood.content.SiteContent.Related;
import com.busanlocalfood.content.SiteContent.Story;
import com.busanlocalfood.restaurant.dto.RestaurantDtos.CategoryResponse;
import com.busanlocalfood.restaurant.dto.RestaurantDtos.PageResponse;
import com.busanlocalfood.restaurant.dto.RestaurantDtos.RestaurantSummary;
import com.busanlocalfood.restaurant.service.RestaurantService;
import java.util.List;
import java.util.Optional;
import org.springframework.beans.factory.annotation.Value;
import org.springframework.stereotype.Controller;
import org.springframework.ui.Model;
import org.springframework.web.bind.annotation.GetMapping;
import org.springframework.web.bind.annotation.PathVariable;
import org.springframework.web.bind.annotation.RequestParam;
import org.springframework.web.util.UriComponentsBuilder;

/**
 * 공개 콘텐츠 화면: 공지사항, 맛집 이야기, 서비스 소개·이용 안내·고객센터·운영 정책.
 * 글은 SiteContentService가 리소스 파일에서 읽는다. 누구나 볼 수 있고 쓰기 기능은 없다.
 */
@Controller
public class ContentScreenController {

    static final int RELATED_COUNT = 8;

    private final SiteContentService content;
    private final RestaurantService restaurantService;
    private final String contactEmail;

    public ContentScreenController(SiteContentService content, RestaurantService restaurantService,
                                   @Value("${app.site.contact-email:}") String contactEmail) {
        this.content = content;
        this.restaurantService = restaurantService;
        this.contactEmail = contactEmail == null ? "" : contactEmail.trim();
    }

    @GetMapping("/notices")
    public String notices(Model model) {
        model.addAttribute("notices", content.notices());
        return "notice-list";
    }

    @GetMapping("/notices/{id}")
    public String notice(@PathVariable("id") int id, Model model) {
        Optional<Notice> notice = content.notice(id);
        if (notice.isEmpty()) {
            return "redirect:/notices";
        }
        model.addAttribute("notice", notice.get());
        model.addAttribute("others", content.latestNotices(6).stream().filter(n -> n.id() != id).limit(5).toList());
        return "notice-detail";
    }

    @GetMapping("/stories")
    public String stories(@RequestParam(name = "theme", required = false) String theme, Model model) {
        String selected = theme != null && content.themes().contains(theme) ? theme : null;
        model.addAttribute("stories", content.stories(selected));
        model.addAttribute("themes", content.themes());
        model.addAttribute("theme", selected);
        return "story-list";
    }

    @GetMapping("/stories/{slug}")
    public String story(@PathVariable("slug") String slug, Model model) {
        Optional<Story> found = content.story(slug);
        if (found.isEmpty()) {
            return "redirect:/stories";
        }
        Story story = found.get();
        Related related = story.related();
        Long categoryId = related == null ? null : categoryIdOf(related.category());
        String keyword = related == null ? null : related.keyword();
        List<RestaurantSummary> restaurants = related == null || (categoryId == null && keyword == null) ? List.of()
                : contentOf(restaurantService.list(categoryId, keyword, "latest", 0, RELATED_COUNT));
        model.addAttribute("story", story);
        model.addAttribute("credit", content.creditForUrl(story.image()).orElse(null));
        model.addAttribute("related", related);
        model.addAttribute("relatedRestaurants", restaurants);
        model.addAttribute("relatedUrl", listUrl(categoryId, keyword));
        model.addAttribute("others", content.stories().stream().filter(s -> !s.slug().equals(slug)).limit(3).toList());
        return "story-detail";
    }

    @GetMapping("/about")
    public String about(Model model) {
        model.addAttribute("sitePage", "about");
        return "site-about";
    }

    @GetMapping("/guide")
    public String guide(Model model) {
        model.addAttribute("sitePage", "guide");
        return "site-guide";
    }

    @GetMapping("/support")
    public String support(Model model) {
        model.addAttribute("sitePage", "support");
        model.addAttribute("contactEmail", contactEmail.isEmpty() ? null : contactEmail);
        return "site-support";
    }

    @GetMapping("/policy")
    public String policy(Model model) {
        model.addAttribute("sitePage", "policy");
        model.addAttribute("credits", content.credits());
        return "site-policy";
    }

    private Long categoryIdOf(String name) {
        if (name == null) {
            return null;
        }
        List<CategoryResponse> categories = restaurantService.categories();
        return categories == null ? null : categories.stream().filter(c -> c.name().equals(name))
                .map(CategoryResponse::id).findFirst().orElse(null);
    }

    private static List<RestaurantSummary> contentOf(PageResponse<RestaurantSummary> page) {
        return page == null || page.content() == null ? List.of() : page.content();
    }

    private static String listUrl(Long categoryId, String keyword) {
        UriComponentsBuilder b = UriComponentsBuilder.fromPath("/restaurants");
        if (categoryId != null) {
            b.queryParam("category", categoryId);
        }
        if (keyword != null) {
            b.queryParam("keyword", keyword);
        }
        return b.encode().build().toUriString();
    }
}
