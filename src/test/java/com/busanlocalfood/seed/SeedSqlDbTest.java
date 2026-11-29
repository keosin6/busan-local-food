package com.busanlocalfood.seed;

import static org.assertj.core.api.Assertions.assertThat;
import static org.junit.jupiter.api.Assumptions.assumeTrue;

import java.nio.charset.StandardCharsets;
import java.nio.file.Files;
import java.nio.file.Path;
import java.sql.Connection;
import java.util.ArrayList;
import java.util.HashSet;
import java.util.LinkedHashMap;
import java.util.List;
import java.util.Map;
import java.util.Set;
import java.util.UUID;
import java.util.regex.Matcher;
import java.util.regex.Pattern;
import java.util.stream.Collectors;
import javax.sql.DataSource;
import org.junit.jupiter.api.AfterEach;
import org.junit.jupiter.api.BeforeEach;
import org.junit.jupiter.api.Test;
import org.junit.jupiter.api.condition.EnabledIfEnvironmentVariable;
import org.springframework.beans.factory.annotation.Autowired;
import org.springframework.boot.test.autoconfigure.jdbc.AutoConfigureTestDatabase;
import org.springframework.boot.test.autoconfigure.jdbc.AutoConfigureTestDatabase.Replace;
import org.springframework.boot.test.autoconfigure.jdbc.JdbcTest;
import org.springframework.core.io.FileSystemResource;
import org.springframework.core.io.support.EncodedResource;
import org.springframework.jdbc.core.JdbcTemplate;
import org.springframework.jdbc.core.namedparam.MapSqlParameterSource;
import org.springframework.jdbc.core.namedparam.NamedParameterJdbcTemplate;
import org.springframework.jdbc.datasource.init.ScriptUtils;
import org.springframework.transaction.annotation.Propagation;
import org.springframework.transaction.annotation.Transactional;

/**
 * 초기 맛집 데이터 SQL 010을 실제 DB에 두 번 실행한다 (MySQL 8, SQL 001~009 적용 후).
 * 재실행해도 행이 늘지 않는지, 이름·주소가 같은 기존 맛집을 건드리지 않는지, 작성자 규칙이 맞는지 확인한다.
 *
 * <p>이 테스트는 DB의 기존 데이터를 지우지 않는다. 시작 전에 각 테이블의 행 수와 맛집 행의 내용을 기록하고,
 * 끝나면 이 테스트가 만든 행(이번 실행의 고유 접두어를 가진 회원, 시작 전에 없던 맛집 ID)과 그 행을 참조하는
 * 리뷰·찜·이미지·삭제 작업만 지운다. 마지막에 행 수와 기존 맛집 내용이 시작 전과 같은지 검증한다.
 * 환경 변수 TEST_DB_URL이 없으면 건너뛴다.
 */
@JdbcTest(properties = {
        "spring.datasource.url=${TEST_DB_URL}",
        "spring.datasource.username=${TEST_DB_USERNAME}",
        "spring.datasource.password=${TEST_DB_PASSWORD}"
})
@AutoConfigureTestDatabase(replace = Replace.NONE)
@EnabledIfEnvironmentVariable(named = "TEST_DB_URL", matches = ".+")
@Transactional(propagation = Propagation.NOT_SUPPORTED)
class SeedSqlDbTest {

    private static final Path SEED = Path.of("db/manual/010_seed_busan_restaurants.sql");
    private static final List<String> TABLES = List.of("member", "restaurant", "review", "favorite",
            "restaurant_image", "storage_delete_task", "ai_review_summary");
    private static final Pattern ROW = Pattern.compile(
            "-- \\S+ · \\S+ · 카카오 (\\d+)\\nINSERT INTO restaurant [^\\n]*\\nSELECT m\\.id, c\\.id, "
                    + "'((?:[^']|'')*)', '((?:[^']|'')*)'");

    @Autowired
    private JdbcTemplate jdbc;

    @Autowired
    private NamedParameterJdbcTemplate named;

    @Autowired
    private DataSource dataSource;

    /** 이번 실행에서 만든 회원을 구분하는 고유 접두어. 기존 회원과 겹치지 않는다. */
    private final String runTag = "seedtest-" + UUID.randomUUID().toString().substring(0, 8);

    private Map<String, Long> countsBefore;
    private Set<Long> restaurantIdsBefore;
    private List<Long> storageTaskIdsBefore;
    private String restaurantChecksumBefore;

    @BeforeEach
    void recordExistingData() {
        countsBefore = counts();
        restaurantIdsBefore = new HashSet<>(jdbc.queryForList("SELECT id FROM restaurant", Long.class));
        storageTaskIdsBefore = jdbc.queryForList("SELECT id FROM storage_delete_task", Long.class);
        restaurantChecksumBefore = restaurantChecksum(restaurantIdsBefore);
    }

    @AfterEach
    void removeOnlyRowsCreatedByThisTest() {
        List<Long> createdRestaurants = jdbc.queryForList("SELECT id FROM restaurant", Long.class).stream()
                .filter(id -> !restaurantIdsBefore.contains(id)).toList();
        List<Long> createdMembers = jdbc.queryForList("SELECT id FROM member WHERE email LIKE ?", Long.class,
                runTag + "%");
        if (!createdRestaurants.isEmpty()) {
            MapSqlParameterSource ids = new MapSqlParameterSource("ids", createdRestaurants);
            // 삭제 작업은 맛집 ID가 아니라 S3 키로 남는다. 이 테스트가 만든 맛집의 이미지 키이면서
            // 시작 전에 없던 작업만 지운다.
            List<String> keys = named.queryForList(
                    "SELECT s3_key FROM restaurant_image WHERE restaurant_id IN (:ids)", ids, String.class);
            if (!keys.isEmpty()) {
                named.update("DELETE FROM storage_delete_task WHERE s3_key IN (:keys) AND id NOT IN (:before)",
                        new MapSqlParameterSource("keys", keys).addValue("before",
                                storageTaskIdsBefore.isEmpty() ? List.of(-1L) : storageTaskIdsBefore));
            }
            named.update("DELETE FROM restaurant_image WHERE restaurant_id IN (:ids)", ids);
            named.update("DELETE FROM ai_review_summary WHERE restaurant_id IN (:ids)", ids);
            named.update("DELETE FROM favorite WHERE restaurant_id IN (:ids)", ids);
            named.update("DELETE FROM review WHERE restaurant_id IN (:ids)", ids);
            named.update("DELETE FROM restaurant WHERE id IN (:ids)", ids);
        }
        if (!createdMembers.isEmpty()) {
            MapSqlParameterSource ids = new MapSqlParameterSource("ids", createdMembers);
            named.update("DELETE FROM favorite WHERE member_id IN (:ids)", ids);
            named.update("DELETE FROM review WHERE member_id IN (:ids)", ids);
            named.update("DELETE FROM refresh_token WHERE member_id IN (:ids)", ids);
            named.update("DELETE FROM member WHERE id IN (:ids)", ids);
        }
        // 정리 뒤 기존 데이터가 시작 전과 같아야 한다.
        assertThat(counts()).isEqualTo(countsBefore);
        assertThat(restaurantChecksum(restaurantIdsBefore)).isEqualTo(restaurantChecksumBefore);
    }

    private Map<String, Long> counts() {
        Map<String, Long> counts = new LinkedHashMap<>();
        for (String table : TABLES) {
            counts.put(table, jdbc.queryForObject("SELECT COUNT(*) FROM " + table, Long.class));
        }
        return counts;
    }

    /** 기존 맛집 행의 내용 요약. 시드가 기존 행을 고치지 않았는지 비교한다. */
    private String restaurantChecksum(Set<Long> ids) {
        if (ids.isEmpty()) {
            return "";
        }
        return named.queryForList("SELECT CONCAT_WS('|', id, member_id, category_id, name, address, "
                        + "IFNULL(phone, ''), description, IFNULL(kakao_place_id, ''), average_rating, review_count) "
                        + "FROM restaurant WHERE id IN (:ids) ORDER BY id",
                new MapSqlParameterSource("ids", ids), String.class).stream().collect(Collectors.joining("\n"));
    }

    private void runSeed() throws Exception {
        try (Connection connection = dataSource.getConnection()) {
            ScriptUtils.executeSqlScript(connection,
                    new EncodedResource(new FileSystemResource(SEED), StandardCharsets.UTF_8));
        }
    }

    private long count(String sql, Object... args) {
        Long n = jdbc.queryForObject(sql, Long.class, args);
        return n == null ? 0 : n;
    }

    private record SeedRow(String kakaoId, String name, String address) {
    }

    private static List<SeedRow> seedRows() throws Exception {
        String sql = Files.readString(SEED, StandardCharsets.UTF_8);
        List<SeedRow> rows = new ArrayList<>();
        Matcher m = ROW.matcher(sql);
        while (m.find()) {
            rows.add(new SeedRow(m.group(1), m.group(2).replace("''", "'"), m.group(3).replace("''", "'")));
        }
        return rows;
    }

    private void insertMember(String suffix, String nickname, String role) {
        jdbc.update("INSERT INTO member (email, password_hash, nickname, role) VALUES (?, 'hash', ?, ?)",
                runTag + "-" + suffix + "@example.com", nickname, role);
    }

    @Test
    void 두_번_실행해도_행이_늘지_않고_기존_맛집과_회원은_그대로다() throws Exception {
        List<SeedRow> rows = seedRows();
        assertThat(rows).hasSizeBetween(100, 150);
        Set<String> existingKakaoIds = new HashSet<>(jdbc.queryForList(
                "SELECT kakao_place_id FROM restaurant WHERE kakao_place_id IS NOT NULL", String.class));

        String nick = runTag.substring(runTag.length() - 8);
        insertMember("user", "u" + nick, "USER");
        insertMember("admin", "a" + nick, "ADMIN");
        long userId = count("SELECT id FROM member WHERE email = ?", runTag + "-user@example.com");
        // 시드가 고를 작성자. 기존 관리자가 있으면 그 사람이고, 없으면 이번에 만든 관리자다.
        long expectedAuthor = count("SELECT id FROM member ORDER BY (role = 'ADMIN') DESC, id LIMIT 1");

        // 회원이 먼저 등록한 같은 가게(이름·주소 같음, 카카오 ID 없음). 시드는 이 행을 건너뛰고 고치지 않아야 한다.
        SeedRow clash = rows.stream()
                .filter(r -> !existingKakaoIds.contains(r.kakaoId()))
                .filter(r -> count("SELECT COUNT(*) FROM restaurant WHERE name = ? AND address = ?",
                        r.name(), r.address()) == 0)
                .findFirst().orElse(null);
        assumeTrue(clash != null, "시드의 모든 가게가 이미 DB에 있어 겹침 경우를 만들 수 없다");
        jdbc.update("INSERT INTO restaurant (member_id, category_id, name, address, description) "
                        + "VALUES (?, (SELECT id FROM category WHERE name = '기타'), ?, ?, '회원이 쓴 소개')",
                userId, clash.name(), clash.address());
        long clashId = count("SELECT id FROM restaurant WHERE name = ? AND address = ?", clash.name(),
                clash.address());

        long expectedNew = rows.stream()
                .filter(r -> !existingKakaoIds.contains(r.kakaoId()))
                .filter(r -> !r.kakaoId().equals(clash.kakaoId()))
                .filter(r -> count("SELECT COUNT(*) FROM restaurant WHERE name = ? AND address = ?",
                        r.name(), r.address()) == 0)
                .count();
        long before = count("SELECT COUNT(*) FROM restaurant");

        runSeed();
        long afterFirst = count("SELECT COUNT(*) FROM restaurant");
        runSeed();
        long afterSecond = count("SELECT COUNT(*) FROM restaurant");

        assertThat(afterFirst - before).isEqualTo(expectedNew);
        assertThat(afterSecond).isEqualTo(afterFirst);
        for (SeedRow row : rows) {
            assertThat(count("SELECT COUNT(*) FROM restaurant WHERE kakao_place_id = ?", row.kakaoId()))
                    .as("카카오 장소 ID %s", row.kakaoId())
                    .isEqualTo(row.kakaoId().equals(clash.kakaoId()) ? 0 : 1);
        }
        assertThat(count("SELECT COUNT(*) FROM restaurant WHERE name = ? AND address = ?", clash.name(),
                clash.address())).isEqualTo(1);
        assertThat(jdbc.queryForObject("SELECT description FROM restaurant WHERE id = ?", String.class, clashId))
                .isEqualTo("회원이 쓴 소개");
        assertThat(jdbc.queryForObject("SELECT kakao_place_id FROM restaurant WHERE id = ?", String.class,
                clashId)).isNull();

        List<Long> created = jdbc.queryForList("SELECT id FROM restaurant WHERE kakao_place_id IS NOT NULL",
                Long.class).stream().filter(id -> !restaurantIdsBefore.contains(id)).toList();
        assertThat(created).hasSize((int) expectedNew);
        if (!created.isEmpty()) {
            MapSqlParameterSource ids = new MapSqlParameterSource("ids", created);
            assertThat(named.queryForObject("SELECT COUNT(*) FROM restaurant WHERE id IN (:ids) AND member_id <> "
                    + expectedAuthor, ids, Long.class)).isZero();
            assertThat(named.queryForObject("SELECT COUNT(*) FROM restaurant WHERE id IN (:ids) "
                    + "AND (review_count <> 0 OR average_rating <> 0)", ids, Long.class)).isZero();
        }
        // 한글이 깨지지 않고 저장된다.
        assertThat(jdbc.queryForObject("SELECT name FROM restaurant WHERE id = ?", String.class, clashId))
                .isEqualTo(clash.name());
    }

    @Test
    void 카카오_장소_ID는_UNIQUE라서_같은_값을_두_번_넣을_수_없다() {
        insertMember("uniq", "q" + runTag.substring(runTag.length() - 8), "USER");
        long memberId = count("SELECT id FROM member WHERE email = ?", runTag + "-uniq@example.com");
        String placeId = "9" + Math.abs(runTag.hashCode());
        String insert = "INSERT INTO restaurant (member_id, category_id, name, address, description, kakao_place_id) "
                + "VALUES (?, (SELECT id FROM category WHERE name = '기타'), ?, '부산', '설명', ?)";
        jdbc.update(insert, memberId, runTag + "-a", placeId);
        org.assertj.core.api.Assertions.assertThatThrownBy(() -> jdbc.update(insert, memberId, runTag + "-b", placeId))
                .isInstanceOf(org.springframework.dao.DataIntegrityViolationException.class);
        // NULL은 여러 행이 가질 수 있다 (화면·API로 등록한 맛집).
        jdbc.update("INSERT INTO restaurant (member_id, category_id, name, address, description) "
                + "VALUES (?, (SELECT id FROM category WHERE name = '기타'), ?, '부산', '설명')", memberId, runTag + "-c");
        jdbc.update("INSERT INTO restaurant (member_id, category_id, name, address, description) "
                + "VALUES (?, (SELECT id FROM category WHERE name = '기타'), ?, '부산', '설명')", memberId, runTag + "-d");
    }

    @Test
    void 회원이_없는_DB에서는_아무_행도_넣지_않는다() throws Exception {
        assumeTrue(count("SELECT COUNT(*) FROM member") == 0,
                "기존 회원이 있는 DB에서는 이 경우를 만들 수 없다. 회원을 지우지 않고 건너뛴다");
        runSeed();
        assertThat(count("SELECT COUNT(*) FROM restaurant")).isEqualTo(countsBefore.get("restaurant"));
    }
}
