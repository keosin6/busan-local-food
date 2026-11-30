package com.busanlocalfood.support;

import static org.assertj.core.api.Assertions.assertThatCode;
import static org.assertj.core.api.Assertions.assertThatThrownBy;

import org.junit.jupiter.api.Test;
import org.junit.jupiter.params.ParameterizedTest;
import org.junit.jupiter.params.provider.ValueSource;

class TestDatabaseGuardTest {

    private static final String LOCAL_TEST = "jdbc:mysql://127.0.0.1:3306/busan_local_food_test?characterEncoding=UTF-8"
            + "&sslMode=DISABLED&allowPublicKeyRetrieval=true";

    @Test
    void 허용_값이_true이고_로컬_테스트_DB면_통과한다() {
        assertThatCode(() -> TestDatabaseGuard.check(LOCAL_TEST, "true")).doesNotThrowAnyException();
        assertThatCode(() -> TestDatabaseGuard.check("jdbc:mysql://localhost/hk_test", "true"))
                .doesNotThrowAnyException();
        assertThatCode(() -> TestDatabaseGuard.check("jdbc:mysql://[::1]:3306/hk_test", " true "))
                .doesNotThrowAnyException();
    }

    @Test
    void URL이_없으면_허용_값과_상관없이_아무것도_하지_않는다() {
        assertThatCode(() -> TestDatabaseGuard.check(null, null)).doesNotThrowAnyException();
        assertThatCode(() -> TestDatabaseGuard.check(" ", "false")).doesNotThrowAnyException();
    }

    @ParameterizedTest
    @ValueSource(strings = {"", "false", "TRUE", "yes", "1"})
    void 허용_값이_없거나_true가_아니면_테스트_DB여도_차단한다(String allow) {
        assertThatThrownBy(() -> TestDatabaseGuard.check(LOCAL_TEST, allow))
                .isInstanceOf(IllegalStateException.class).hasMessageContaining("TEST_DB_ALLOW_DESTRUCTIVE");
        assertThatThrownBy(() -> TestDatabaseGuard.check(LOCAL_TEST, null))
                .isInstanceOf(IllegalStateException.class).hasMessageContaining("TEST_DB_ALLOW_DESTRUCTIVE");
    }

    @Test
    void 시연_DB와_개발_DB는_허용_값이_true여도_차단한다() {
        assertThatThrownBy(() -> TestDatabaseGuard.check("jdbc:mysql://127.0.0.1:3306/busan_demo", "true"))
                .isInstanceOf(IllegalStateException.class).hasMessageContaining("busan_demo");
        assertThatThrownBy(() -> TestDatabaseGuard.check("jdbc:mysql://127.0.0.1:3306/busan_local_food", "true"))
                .isInstanceOf(IllegalStateException.class).hasMessageContaining("busan_local_food");
        assertThatThrownBy(() -> TestDatabaseGuard.check("jdbc:mysql://127.0.0.1:3306/", "true"))
                .isInstanceOf(IllegalStateException.class);
    }

    @ParameterizedTest
    @ValueSource(strings = {
            "jdbc:mysql://db.example.com:3306/busan_local_food_test",
            "jdbc:mysql://10.0.1.5:3306/busan_test",
            "jdbc:mysql://test-db.internal:3306/busan_test",
            "jdbc:mysql://127.0.0.1.nip.io:3306/busan_test"
    })
    void 로컬이_아닌_호스트는_테스트_이름이어도_차단한다(String url) {
        assertThatThrownBy(() -> TestDatabaseGuard.check(url, "true"))
                .isInstanceOf(IllegalStateException.class).hasMessageContaining("호스트");
    }

    @ParameterizedTest
    @ValueSource(strings = {
            "jdbc:mysql://127.0.0.1:3306/busan_prod_test",
            "jdbc:mysql://127.0.0.1:3306/production_test",
            "jdbc:mysql://127.0.0.1:3306/demo_test",
            "jdbc:mysql://127.0.0.1:3306/live_test",
            "jdbc:mysql://127.0.0.1:3306/staging_test",
            "jdbc:mysql://127.0.0.1:3306/backup_test"
    })
    void 운영_시연_백업을_뜻하는_이름은_test가_있어도_차단한다(String url) {
        assertThatThrownBy(() -> TestDatabaseGuard.check(url, "true"))
                .isInstanceOf(IllegalStateException.class).hasMessageContaining("운영·시연·백업");
    }

    @Test
    void 경로에_DB가_여러_개거나_이름이_없으면_차단한다() {
        assertThatThrownBy(() -> TestDatabaseGuard.check(
                "jdbc:mysql://127.0.0.1:3306/busan_demo/busan_test", "true"))
                .isInstanceOf(IllegalStateException.class);
        assertThatThrownBy(() -> TestDatabaseGuard.check("jdbc:mysql://127.0.0.1:3306", "true"))
                .isInstanceOf(IllegalStateException.class);
    }

    @Test
    void 호스트_목록이나_형식이_이상하면_차단한다() {
        assertThatThrownBy(() -> TestDatabaseGuard.check(
                "jdbc:mysql://127.0.0.1:3306,db.example.com:3306/busan_test", "true"))
                .isInstanceOf(IllegalStateException.class);
        assertThatThrownBy(() -> TestDatabaseGuard.check("jdbc:mysql://exa mple/busan_test", "true"))
                .isInstanceOf(IllegalStateException.class);
    }
}
