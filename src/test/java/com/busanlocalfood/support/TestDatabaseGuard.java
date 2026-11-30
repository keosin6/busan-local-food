package com.busanlocalfood.support;

import java.net.URI;
import java.util.List;
import java.util.Locale;
import org.junit.jupiter.api.extension.BeforeAllCallback;
import org.junit.jupiter.api.extension.ExtensionContext;

/**
 * DB 연동 테스트가 테스트 전용 DB에서만 돌도록 막는 안전장치. 모든 테스트 클래스에 자동 적용된다
 * (src/test/resources/junit-platform.properties의 확장 자동 등록).
 *
 * <p>여러 DB 테스트가 준비 단계에서 테이블 행을 지우므로, 개발·운영·시연 DB를 TEST_DB_URL로 잘못 지정하면 데이터가 사라진다.
 * TEST_DB_URL이 설정된 경우에만 아래를 모두 확인하고, 하나라도 어긋나면 테스트를 시작하지 않고 실패시킨다.
 * <ol>
 *   <li>TEST_DB_ALLOW_DESTRUCTIVE가 정확히 "true"여야 한다. 없거나 다른 값이면 차단한다.</li>
 *   <li>호스트는 루프백(localhost, 127.0.0.1, ::1)이어야 한다.</li>
 *   <li>데이터베이스 이름은 경로에 한 개만 있어야 하고, "test"를 포함해야 한다.</li>
 *   <li>이름에 운영·시연·백업 등을 뜻하는 말(prod, production, demo, live, staging, backup)이 있으면 안 된다.</li>
 * </ol>
 * TEST_DB_URL이 없으면 DB 테스트는 원래대로 건너뛰므로 아무것도 하지 않는다.
 */
public class TestDatabaseGuard implements BeforeAllCallback {

    static final String ENV = "TEST_DB_URL";
    static final String ALLOW_ENV = "TEST_DB_ALLOW_DESTRUCTIVE";
    static final List<String> LOOPBACK_HOSTS = List.of("localhost", "127.0.0.1", "[::1]", "::1");
    static final List<String> FORBIDDEN_NAME_PARTS = List.of("prod", "production", "demo", "live", "staging", "backup");

    @Override
    public void beforeAll(ExtensionContext context) {
        check(System.getenv(ENV), System.getenv(ALLOW_ENV));
    }

    static void check(String url, String allowDestructive) {
        if (url == null || url.isBlank()) {
            return;
        }
        if (!"true".equals(allowDestructive == null ? null : allowDestructive.trim())) {
            throw new IllegalStateException(ALLOW_ENV + "=true가 설정되지 않았습니다. DB 연동 테스트는 테이블 행을 지우므로, "
                    + "테스트 전용 DB를 확인한 뒤에만 이 값을 true로 지정합니다.");
        }
        String raw = url.startsWith("jdbc:") ? url.substring("jdbc:".length()) : url;
        URI uri;
        try {
            uri = URI.create(raw);
        } catch (IllegalArgumentException e) {
            throw new IllegalStateException(ENV + " 형식을 알 수 없어 실행하지 않습니다.");
        }
        String host = uri.getHost();
        if (host == null || !LOOPBACK_HOSTS.contains(host.toLowerCase(Locale.ROOT))) {
            throw new IllegalStateException(ENV + "의 호스트가 로컬(localhost, 127.0.0.1)이 아닙니다. "
                    + "테스트 DB는 로컬 MySQL에서만 씁니다.");
        }
        String path = uri.getPath() == null ? "" : uri.getPath();
        String name = path.startsWith("/") ? path.substring(1) : path;
        if (name.isEmpty() || name.contains("/")) {
            throw new IllegalStateException(ENV + "에 데이터베이스 이름이 하나 있어야 합니다.");
        }
        String lower = name.toLowerCase(Locale.ROOT);
        if (!lower.contains("test")) {
            throw new IllegalStateException("TEST_DB_URL의 데이터베이스 이름에 'test'가 없습니다 (" + name + "). "
                    + "DB 연동 테스트는 테이블 행을 지우므로 테스트 전용 DB에서만 실행합니다.");
        }
        for (String part : FORBIDDEN_NAME_PARTS) {
            if (lower.contains(part)) {
                throw new IllegalStateException("TEST_DB_URL의 데이터베이스 이름(" + name + ")에 '" + part
                        + "'가 있어 운영·시연·백업 DB일 수 있습니다. 실행하지 않습니다.");
            }
        }
    }
}
