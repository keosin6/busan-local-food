package com.busanlocalfood.content;

import com.busanlocalfood.content.SiteContent.Notice;
import com.busanlocalfood.content.SiteContent.PhotoCredit;
import com.busanlocalfood.content.SiteContent.PlaceInfo;
import com.busanlocalfood.content.SiteContent.Story;
import com.fasterxml.jackson.core.type.TypeReference;
import com.fasterxml.jackson.databind.ObjectMapper;
import java.io.IOException;
import java.io.InputStream;
import java.util.Comparator;
import java.util.List;
import java.util.Map;
import java.util.Optional;
import java.util.function.Function;
import java.util.stream.Collectors;
import org.springframework.core.io.ClassPathResource;
import org.springframework.stereotype.Service;

/**
 * 공지사항·맛집 이야기·사진 출처를 기동할 때 한 번 읽어 메모리에 둔다. 파일 형식이 틀리면 기동이 실패한다.
 * 이야기의 대표 사진은 파일이 실제로 있을 때만 주소를 준다. 없으면 null이고 화면은 대체 표시를 쓴다.
 */
@Service
public class SiteContentService {

    static final String NOTICES = "content/notices.json";
    static final String STORIES = "content/stories.json";
    static final String CREDITS = "content/photo-credits.json";
    static final String PLACES = "content/restaurant-places.json";
    static final String IMAGE_DIR = "static/images/content/";
    static final String IMAGE_URL = "/images/content/";

    private final List<Notice> notices;
    private final List<Story> stories;
    private final List<PhotoCredit> credits;
    private final Map<String, PhotoCredit> creditsByFile;
    private final Map<String, PlaceInfo> placesByKakaoId;

    public SiteContentService(ObjectMapper objectMapper) {
        this.notices = read(objectMapper, NOTICES, new TypeReference<List<Notice>>() { }).stream()
                .sorted(Comparator.comparing(Notice::pinned).reversed()
                        .thenComparing(Notice::publishedAt, Comparator.reverseOrder())
                        .thenComparing(Notice::id, Comparator.reverseOrder()))
                .toList();
        this.credits = read(objectMapper, CREDITS, new TypeReference<List<PhotoCredit>>() { }).stream()
                .filter(c -> new ClassPathResource(IMAGE_DIR + c.file()).exists())
                .toList();
        this.creditsByFile = credits.stream()
                .collect(Collectors.toMap(PhotoCredit::file, Function.identity(), (a, b) -> a));
        this.placesByKakaoId = read(objectMapper, PLACES, new TypeReference<List<PlaceInfo>>() { }).stream()
                .collect(Collectors.toMap(PlaceInfo::kakaoPlaceId, Function.identity(), (a, b) -> a));
        this.stories = read(objectMapper, STORIES, new TypeReference<List<Story>>() { }).stream()
                .map(s -> s.withImage(s.image() != null && creditsByFile.containsKey(s.image())
                        ? IMAGE_URL + s.image() : null))
                .sorted(Comparator.comparing(Story::publishedAt, Comparator.reverseOrder()))
                .toList();
    }

    /** 고정 공지를 먼저, 그다음 최신순. */
    public List<Notice> notices() {
        return notices;
    }

    /** 메인 화면용 최신 공지. 고정 여부와 상관없이 게시일 순이다. */
    public List<Notice> latestNotices(int count) {
        return notices.stream()
                .sorted(Comparator.comparing(Notice::publishedAt, Comparator.reverseOrder())
                        .thenComparing(Notice::id, Comparator.reverseOrder()))
                .limit(Math.max(count, 0))
                .toList();
    }

    /** 메인 상단 안내 배너. 게시일이 가장 최근인 공지다 (같은 날이면 번호가 큰 것). */
    public Optional<Notice> bannerNotice() {
        return latestNotices(1).stream().findFirst();
    }

    public Optional<Notice> notice(int id) {
        return notices.stream().filter(n -> n.id() == id).findFirst();
    }

    public List<Story> stories() {
        return stories;
    }

    public List<Story> stories(String theme) {
        if (theme == null || theme.isBlank()) {
            return stories;
        }
        return stories.stream().filter(s -> s.theme().equals(theme)).toList();
    }

    /** 이야기 주제 목록. 처음 나온 순서대로 중복 없이. */
    public List<String> themes() {
        return stories.stream().map(Story::theme).distinct().toList();
    }

    public List<Story> latestStories(int count) {
        return stories.stream().limit(Math.max(count, 0)).toList();
    }

    public Optional<Story> story(String slug) {
        return stories.stream().filter(s -> s.slug().equals(slug)).findFirst();
    }

    /** 카카오 장소 ID의 분류와 태그. 초기 데이터가 아닌 맛집(ID 없음)은 비어 있다. */
    public Optional<PlaceInfo> place(String kakaoPlaceId) {
        return kakaoPlaceId == null ? Optional.empty() : Optional.ofNullable(placesByKakaoId.get(kakaoPlaceId));
    }

    /** 실제 파일이 있는 사진의 출처만 돌려준다. */
    public List<PhotoCredit> credits() {
        return credits;
    }

    /** 사진 파일 이름(예: milmyeon.jpg)의 출처. 파일이 없으면 비어 있다. */
    public Optional<PhotoCredit> credit(String file) {
        return Optional.ofNullable(creditsByFile.get(file));
    }

    /** 이미지 주소(/images/content/x.jpg)의 출처. 메인 화면과 이야기 상세의 사진 캡션에 쓴다. */
    public Optional<PhotoCredit> creditForUrl(String url) {
        if (url == null || !url.startsWith(IMAGE_URL)) {
            return Optional.empty();
        }
        return credit(url.substring(IMAGE_URL.length()));
    }

    private static <T> List<T> read(ObjectMapper objectMapper, String path, TypeReference<List<T>> type) {
        ClassPathResource resource = new ClassPathResource(path);
        if (!resource.exists()) {
            return List.of();
        }
        try (InputStream in = resource.getInputStream()) {
            return List.copyOf(objectMapper.readValue(in, type));
        } catch (IOException e) {
            throw new IllegalStateException("콘텐츠 파일을 읽지 못했습니다: " + path, e);
        }
    }
}
