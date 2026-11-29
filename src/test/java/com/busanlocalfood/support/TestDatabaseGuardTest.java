package com.busanlocalfood.support;

import static org.assertj.core.api.Assertions.assertThat;
import static org.assertj.core.api.Assertions.assertThatCode;
import static org.assertj.core.api.Assertions.assertThatThrownBy;

import org.junit.jupiter.api.Test;

class TestDatabaseGuardTest {

    @Test
    void DB_이름을_URL에서_꺼낸다() {
        assertThat(TestDatabaseGuard.databaseName(
                "jdbc:mysql://127.0.0.1:3306/busan_local_food_test?characterEncoding=UTF-8")).isEqualTo("busan_local_food_test");
        assertThat(TestDatabaseGuard.databaseName("jdbc:mysql://localhost/hk_test")).isEqualTo("hk_test");
        assertThat(TestDatabaseGuard.databaseName("jdbc:mysql://localhost:3306/")).isNull();
    }

    @Test
    void 테스트_DB_이름이면_통과하고_URL이_없으면_아무것도_하지_않는다() {
        assertThatCode(() -> TestDatabaseGuard.check(
                "jdbc:mysql://127.0.0.1:3306/busan_local_food_test?sslMode=DISABLED")).doesNotThrowAnyException();
        assertThatCode(() -> TestDatabaseGuard.check(null)).doesNotThrowAnyException();
        assertThatCode(() -> TestDatabaseGuard.check(" ")).doesNotThrowAnyException();
    }

    @Test
    void 개발_운영_DB_이름이면_테스트를_시작하지_않는다() {
        assertThatThrownBy(() -> TestDatabaseGuard.check("jdbc:mysql://localhost:3306/busan_local_food"))
                .isInstanceOf(IllegalStateException.class).hasMessageContaining("busan_local_food");
        assertThatThrownBy(() -> TestDatabaseGuard.check("jdbc:mysql://localhost:3306/"))
                .isInstanceOf(IllegalStateException.class);
    }
}
