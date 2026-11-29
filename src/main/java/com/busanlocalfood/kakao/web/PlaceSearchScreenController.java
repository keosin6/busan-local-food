package com.busanlocalfood.kakao.web;

import com.busanlocalfood.kakao.service.PlaceSearchService;
import com.busanlocalfood.kakao.service.PlaceSearchService.PlaceSearchResult;
import org.springframework.stereotype.Controller;
import org.springframework.ui.Model;
import org.springframework.web.bind.annotation.GetMapping;
import org.springframework.web.bind.annotation.RequestParam;

/** 장소 검색 화면. 비회원도 볼 수 있다. 검색은 서버가 카카오를 호출한다. */
@Controller
public class PlaceSearchScreenController {

    private static final String VIEW = "places-search";

    private final PlaceSearchService service;

    public PlaceSearchScreenController(PlaceSearchService service) {
        this.service = service;
    }

    @GetMapping("/places/search")
    public String search(@RequestParam(name = "keyword", required = false) String keyword,
                         @RequestParam(name = "page", defaultValue = "1") int page,
                         Model model) {
        String shown = keyword == null ? "" : keyword.trim();
        model.addAttribute("keyword", shown);
        if (keyword == null) {
            return VIEW;
        }
        PlaceSearchResult result = service.search(keyword, page);
        model.addAttribute("result", result);
        return VIEW;
    }
}
