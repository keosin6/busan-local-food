package com.busanlocalfood.seed;

import static org.assertj.core.api.Assertions.assertThat;

import java.io.IOException;
import java.nio.charset.StandardCharsets;
import java.nio.file.Files;
import java.nio.file.Path;
import java.util.ArrayList;
import java.util.HashMap;
import java.util.HashSet;
import java.util.List;
import java.util.Map;
import java.util.Set;
import java.util.regex.Matcher;
import java.util.regex.Pattern;
import org.junit.jupiter.api.Test;

/**
 * 초기 맛집 데이터(SQL 010)와 로컬 시연 데이터 파일의 형태를 DB 없이 확인한다.
 * 실제 삽입과 재실행은 DB 연동 테스트와 PR 설명의 수동 확인으로 검증한다.
 */
class SeedSqlFileTest {

    private static final Path SEED = Path.of("db/manual/010_seed_busan_restaurants.sql");
    private static final Path DEMO = Path.of("db/demo/local_demo_data.sql");
    private static final List<String> DISTRICTS = List.of("해운대구", "수영구", "부산진구", "중구", "동구", "동래구",
            "남구", "연제구", "금정구", "사하구", "사상구", "북구", "강서구", "기장군", "영도구", "서구");
    private static final Pattern ROW = Pattern.compile(
            "-- (\\S+) · (\\S+) · 카카오 (\\d+)\\nINSERT INTO restaurant \\(member_id, category_id, name, address, phone, "
                    + "description, latitude, longitude, kakao_place_id\\)\\nSELECT m\\.id, c\\.id, '((?:[^']|'')*)', "
                    + "'((?:[^']|'')*)'");

    private static List<String[]> rows() throws IOException {
        String sql = Files.readString(SEED, StandardCharsets.UTF_8);
        List<String[]> rows = new ArrayList<>();
        Matcher m = ROW.matcher(sql);
        while (m.find()) {
            rows.add(new String[] {m.group(1), m.group(2), m.group(3), m.group(4), m.group(5)});
        }
        return rows;
    }

    @Test
    void 맛집은_100곳에서_150곳이고_카카오_장소_ID가_겹치지_않는다() throws IOException {
        List<String[]> rows = rows();
        String sql = Files.readString(SEED, StandardCharsets.UTF_8);
        assertThat(rows).hasSizeBetween(100, 150);
        assertThat(sql.split("INSERT INTO restaurant", -1).length - 1).isEqualTo(rows.size());
        Set<String> ids = new HashSet<>();
        for (String[] row : rows) {
            assertThat(ids.add(row[2])).as("카카오 장소 ID 중복: %s", row[2]).isTrue();
        }
    }

    @Test
    void 모든_행은_카카오_ID와_이름_주소로_중복을_막는다() throws IOException {
        String sql = Files.readString(SEED, StandardCharsets.UTF_8);
        for (String[] row : rows()) {
            assertThat(sql).contains("WHERE NOT EXISTS (SELECT 1 FROM restaurant r WHERE r.kakao_place_id = '"
                    + row[2] + "')");
        }
        assertThat(sql).doesNotContainIgnoringCase("DELETE ").doesNotContainIgnoringCase("UPDATE ")
                .doesNotContainIgnoringCase("TRUNCATE").doesNotContainIgnoringCase("DROP ");
    }

    @Test
    void 구군과_음식_종류가_고르게_들어간다() throws IOException {
        Map<String, Integer> byDistrict = new HashMap<>();
        Map<String, Integer> byCategory = new HashMap<>();
        for (String[] row : rows()) {
            byDistrict.merge(row[0], 1, Integer::sum);
            byCategory.merge(row[1], 1, Integer::sum);
            assertThat(row[4]).as("주소가 해당 구·군으로 시작해야 한다").startsWith("부산 " + row[0] + " ");
        }
        assertThat(byDistrict.keySet()).containsExactlyInAnyOrderElementsOf(DISTRICTS);
        assertThat(byDistrict.values()).allMatch(n -> n >= 5);
        assertThat(byCategory).hasSizeGreaterThanOrEqualTo(7);
        int max = byCategory.values().stream().max(Integer::compare).orElseThrow();
        assertThat(max).isLessThanOrEqualTo(rows().size() / 4);
    }

    @Test
    void 로컬_시연_파일은_세션_변수_없이는_아무것도_넣지_않는다() throws IOException {
        String sql = Files.readString(DEMO, StandardCharsets.UTF_8);
        assertThat(sql).contains("SET @hankki_local_demo = IFNULL(@hankki_local_demo, 0);");
        String[] statements = sql.replaceAll("(?m)^--.*$", "").split(";");
        int writes = 0;
        for (String statement : statements) {
            String s = statement.strip();
            if (s.startsWith("INSERT") || s.startsWith("UPDATE")) {
                writes++;
                assertThat(s).as("가드 없는 쓰기 문장: %s", s).contains("@hankki_local_demo = 1");
            }
        }
        assertThat(writes).isGreaterThan(20);
        assertThat(sql).doesNotContain("kakao_place_id");
    }

    @Test
    void 맛집_정보_파일은_시드의_모든_카카오_ID를_빠짐없이_한_번씩_담는다() throws IOException {
        String places = Files.readString(Path.of("src/main/resources/content/restaurant-places.json"),
                StandardCharsets.UTF_8);
        Matcher m = Pattern.compile("\"kakaoPlaceId\": \"(\\d+)\"").matcher(places);
        List<String> ids = new ArrayList<>();
        while (m.find()) {
            ids.add(m.group(1));
        }
        List<String> seedIds = rows().stream().map(r -> r[2]).toList();
        assertThat(ids).doesNotHaveDuplicates().containsExactlyInAnyOrderElementsOf(seedIds);
    }

    @Test
    void 소개_문구는_서로_다르고_확인할_수_없는_메뉴나_평가를_말하지_않는다() throws IOException {
        String sql = Files.readString(SEED, StandardCharsets.UTF_8);
        Matcher m = Pattern.compile("\n       '((?:[^']|'')*)',\n").matcher(sql);
        Set<String> descriptions = new HashSet<>();
        while (m.find()) {
            String d = m.group(1);
            assertThat(d).contains("카카오맵").doesNotContain("맛있", "유명", "인기", "추천", "대표 메뉴", "즐겨 찾는");
            descriptions.add(d);
        }
        assertThat(descriptions).hasSize(rows().size());
    }
}
