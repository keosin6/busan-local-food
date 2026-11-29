package com.busanlocalfood.support;

import java.net.URI;
import java.util.Locale;
import org.junit.jupiter.api.extension.BeforeAllCallback;
import org.junit.jupiter.api.extension.ExtensionContext;

/**
 * DB 연동 테스트가 테스트 전용 DB에서만 돌도록 막는 안전장치. 모든 테스트 클래스에 자동 적용된다
 * (src/test/resources/junit-platform.properties의 확장 자동 등록).
 *
 * <p>여러 DB 테스트가 준비 단계에서 테이블 행을 지우므로, 개발·운영 DB를 TEST_DB_URL로 잘못 지정하면 데이터가 사라진다.
 * TEST_DB_URL이 있을 때 DB 이름(경로의 마지막 부분)에 "test"가 들어 있지 않으면 테스트를 시작하지 않고 실패시킨다.
 * TEST_DB_URL이 없으면 DB 테스트는 원래대로 건너뛰므로 아무것도 하지 않는다.
 */
public class TestDatabaseGuard implements BeforeAllCallback {

    static final String ENV = "TEST_DB_URL";

    @Override
    public void beforeAll(ExtensionContext context) {
        check(System.getenv(ENV));
    }

    static void check(String url) {
        if (url == null || url.isBlank()) {
            return;
        }
        String name = databaseName(url);
        if (name == null || !name.toLowerCase(Locale.ROOT).contains("test")) {
            throw new IllegalStateException("TEST_DB_URL의 데이터베이스 이름에 'test'가 없습니다 (" + name + "). "
                    + "DB 연동 테스트는 테이블 행을 지우므로 테스트 전용 DB에서만 실행합니다.");
        }
    }

    /** jdbc:mysql://host:port/db?옵션 에서 db를 꺼낸다. 형식을 알 수 없으면 null이다. */
    static String databaseName(String url) {
        String raw = url.startsWith("jdbc:") ? url.substring("jdbc:".length()) : url;
        try {
            String path = URI.create(raw).getPath();
            if (path == null || path.length() <= 1) {
                return null;
            }
            return path.substring(path.lastIndexOf('/') + 1);
        } catch (IllegalArgumentException e) {
            return null;
        }
    }
}
