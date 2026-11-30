package com.busanlocalfood.seed;

import static org.assertj.core.api.Assertions.assertThat;

import java.io.IOException;
import java.nio.charset.StandardCharsets;
import java.nio.file.Files;
import java.nio.file.Path;
import org.junit.jupiter.api.Test;

/**
 * 엔티티가 읽는 컬럼이 수동 SQL로 만들어지는지, 적용 순서가 맞는지 확인한다.
 * 009가 빠진 운영 DB에서 신규 JAR의 GET /가 500이 된 사고(Unknown column 'kakao_place_id')를 막는 회귀 테스트다.
 * DB에 접속하지 않고 파일만 읽는다.
 */
class MigrationDependencyTest {

    private static final Path MANUAL = Path.of("db/manual");
    private static final Path ENTITY = Path.of("src/main/java/com/busanlocalfood/restaurant/domain/Restaurant.java");
    private static final Path CHECK = Path.of("deploy/scripts/check-schema.sh");

    @Test
    void 엔티티가_읽는_카카오_장소_ID_컬럼은_수동_SQL_009가_만든다() throws IOException {
        String entity = Files.readString(ENTITY, StandardCharsets.UTF_8);
        assertThat(entity).contains("@Column(name = \"kakao_place_id\"");

        String migration = Files.readString(MANUAL.resolve("009_add_restaurant_kakao_place_id.sql"),
                StandardCharsets.UTF_8);
        assertThat(migration).contains("ADD COLUMN kakao_place_id");
    }

    @Test
    void 초기_맛집_데이터_010은_컬럼을_만드는_009보다_뒤에_적용된다() throws IOException {
        // 010은 kakao_place_id 컬럼에 값을 넣는다. 009보다 먼저 적용하면 실패한다.
        try (var files = Files.list(MANUAL)) {
            var names = files.map(p -> p.getFileName().toString()).sorted().toList();
            assertThat(names.indexOf("009_add_restaurant_kakao_place_id.sql"))
                    .isGreaterThanOrEqualTo(0);
            assertThat(names.indexOf("009_add_restaurant_kakao_place_id.sql"))
                    .isLessThan(names.indexOf("010_seed_busan_restaurants.sql"));
        }
    }

    @Test
    void 배포_전_점검_스크립트도_같은_컬럼을_확인한다() throws IOException {
        String check = Files.readString(CHECK, StandardCharsets.UTF_8);
        assertThat(check).contains("restaurant.kakao_place_id|009_add_restaurant_kakao_place_id.sql");
    }
}
