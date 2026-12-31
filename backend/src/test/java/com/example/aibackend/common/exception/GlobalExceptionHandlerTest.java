package com.example.aibackend.common.exception;

import com.example.aibackend.common.dto.ErrorResponse;
import org.junit.jupiter.api.Test;
import org.springframework.http.HttpStatus;
import org.springframework.http.ResponseEntity;
import org.springframework.mock.web.MockHttpServletRequest;
import org.springframework.security.access.AccessDeniedException;
import org.springframework.web.server.ResponseStatusException;

import static org.assertj.core.api.Assertions.assertThat;

class GlobalExceptionHandlerTest {

    private final GlobalExceptionHandler handler = new GlobalExceptionHandler();

    @Test
    void handlesApiExceptionWithCodeAndMessage() {
        MockHttpServletRequest req = new MockHttpServletRequest("GET", "/api/v1/content/abc");
        ResponseEntity<ErrorResponse> res = handler.handleApiException(
                new ApiException(HttpStatus.NOT_FOUND, "CONTENT_NOT_FOUND", "Không tìm thấy bài viết"), req);

        assertThat(res.getStatusCode()).isEqualTo(HttpStatus.NOT_FOUND);
        assertThat(res.getBody()).isNotNull();
        assertThat(res.getBody().error()).isEqualTo("CONTENT_NOT_FOUND");
        assertThat(res.getBody().message()).isEqualTo("Không tìm thấy bài viết");
        assertThat(res.getBody().path()).isEqualTo("/api/v1/content/abc");
    }

    @Test
    void handlesResponseStatusException() {
        MockHttpServletRequest req = new MockHttpServletRequest("POST", "/api/v1/auth/login");
        ResponseEntity<ErrorResponse> res = handler.handleResponseStatus(
                new ResponseStatusException(HttpStatus.UNAUTHORIZED, "Sai email hoặc mật khẩu"), req);

        assertThat(res.getStatusCode()).isEqualTo(HttpStatus.UNAUTHORIZED);
        assertThat(res.getBody()).isNotNull();
        assertThat(res.getBody().message()).isEqualTo("Sai email hoặc mật khẩu");
    }

    @Test
    void handlesAccessDeniedAsForbidden() {
        MockHttpServletRequest req = new MockHttpServletRequest("POST", "/api/v1/admin/content");
        ResponseEntity<ErrorResponse> res = handler.handleAccessDenied(new AccessDeniedException("denied"), req);

        assertThat(res.getStatusCode()).isEqualTo(HttpStatus.FORBIDDEN);
        assertThat(res.getBody()).isNotNull();
        assertThat(res.getBody().error()).isEqualTo("FORBIDDEN");
    }

    @Test
    void handlesUnexpectedExceptionWithoutLeakingInternalMessage() {
        MockHttpServletRequest req = new MockHttpServletRequest("GET", "/api/v1/content");
        ResponseEntity<ErrorResponse> res = handler.handleUnexpected(new RuntimeException("secret db detail"), req);

        assertThat(res.getStatusCode()).isEqualTo(HttpStatus.INTERNAL_SERVER_ERROR);
        assertThat(res.getBody()).isNotNull();
        assertThat(res.getBody().message()).doesNotContain("secret db detail");
    }
}
