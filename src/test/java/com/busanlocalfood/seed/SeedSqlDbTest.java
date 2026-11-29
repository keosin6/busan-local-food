package com.busanlocalfood.seed;

import static org.assertj.core.api.Assertions.assertThat;

import java.nio.charset.StandardCharsets;
import java.nio.file.Files;
import java.nio.file.Path;
import java.sql.Connection;
import java.util.regex.Matcher;
import java.util.regex.Pattern;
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
import org.springframework.jdbc.datasource.init.ScriptUtils;
import org.springframework.transaction.annotation.Propagation;
import org.springframework.transaction.annotation.Transactional;

/**
 * 초기 맛집 데이터 SQL 010을 실제 DB에 두 번 실행한다 (MySQL 8, SQL 001~009 적용 후).
 * 재실행해도 행이 늘지 않는지, 이름·주소가 같은 기존 맛집을 건드리지 않는지, 작성자가 관리자로 들어가는지 확인한다.
 * 환경 변수 TEST_DB_URL이 없으면 건너뛴다. 테스트가 만든 행은 끝나면 지운다.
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
    private static final Pattern FIRST_ROW = Pattern.compile(
            "SELECT m\\.id, c\\.id, '((?:[^']|'')*)', '((?:[^']|'')*)'");

    @Autowired
    private JdbcTemplate jdbc;

    @Autowired
    private DataSource dataSource;

    @BeforeEach
    @AfterEach
    void clean() {
        jdbc.update("DELETE FROM storage_delete_task");
        jdbc.update("DELETE FROM favorite");
        jdbc.update("DELETE FROM review");
        jdbc.update("DELETE FROM restaurant_image");
        jdbc.update("DELETE FROM restaurant");
        jdbc.update("DELETE FROM member WHERE email LIKE 'seed-%'");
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

    @Test
    void 두_번_실행해도_행이_늘지_않고_기존_맛집과_회원은_그대로다() throws Exception {
        String sql = Files.readString(SEED, StandardCharsets.UTF_8);
        Matcher first = FIRST_ROW.matcher(sql);
        assertThat(first.find()).isTrue();
        String name = first.group(1).replace("''", "'");
        String address = first.group(2).replace("''", "'");
        long seedRows = sql.split("INSERT INTO restaurant", -1).length - 1;

        jdbc.update("INSERT INTO member (email, password_hash, nickname, role) VALUES (?, 'hash', ?, 'USER')",
                "seed-user@example.com", "시드일반회원");
        jdbc.update("INSERT INTO member (email, password_hash, nickname, role) VALUES (?, 'hash', ?, 'ADMIN')",
                "seed-admin@example.com", "시드관리자");
        long userId = count("SELECT id FROM member WHERE email = 'seed-user@example.com'");
        long adminId = count("SELECT id FROM member WHERE email = 'seed-admin@example.com'");
        // 회원이 먼저 등록한 같은 가게(이름·주소 같음, 카카오 ID 없음). 시드는 이 행을 건너뛰고 고치지 않아야 한다.
        jdbc.update("INSERT INTO restaurant (member_id, category_id, name, address, description) "
                + "VALUES (?, (SELECT id FROM category WHERE name = '기타'), ?, ?, '회원이 쓴 소개')",
                userId, name, address);

        runSeed();
        long afterFirst = count("SELECT COUNT(*) FROM restaurant");
        runSeed();
        long afterSecond = count("SELECT COUNT(*) FROM restaurant");

        assertThat(afterFirst).isEqualTo(seedRows);
        assertThat(afterSecond).isEqualTo(afterFirst);
        assertThat(count("SELECT COUNT(*) FROM restaurant WHERE kakao_place_id IS NOT NULL")).isEqualTo(seedRows - 1);
        assertThat(count("SELECT COUNT(DISTINCT kakao_place_id) FROM restaurant WHERE kakao_place_id IS NOT NULL"))
                .isEqualTo(seedRows - 1);
        assertThat(count("SELECT COUNT(*) FROM restaurant WHERE name = ? AND address = ?", name, address))
                .isEqualTo(1);
        assertThat(jdbc.queryForObject("SELECT description FROM restaurant WHERE name = ? AND address = ?",
                String.class, name, address)).isEqualTo("회원이 쓴 소개");
        assertThat(count("SELECT COUNT(*) FROM restaurant WHERE kakao_place_id IS NOT NULL AND member_id <> ?",
                adminId)).isZero();
        assertThat(count("SELECT COUNT(*) FROM restaurant WHERE review_count <> 0 OR average_rating <> 0"))
                .isZero();
        assertThat(count("SELECT COUNT(*) FROM member WHERE email LIKE 'seed-%'")).isEqualTo(2);
    }

    @Test
    void 회원이_없으면_아무_행도_넣지_않는다() throws Exception {
        long members = count("SELECT COUNT(*) FROM member");
        if (members > 0) {
            // 다른 테스트가 남긴 회원이 있는 DB에서는 이 경우를 만들 수 없다. 회원을 지우지 않고 넘어간다.
            return;
        }
        runSeed();
        assertThat(count("SELECT COUNT(*) FROM restaurant")).isZero();
    }
}
