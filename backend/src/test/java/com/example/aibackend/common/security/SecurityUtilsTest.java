package com.example.aibackend.common.security;

import com.example.aibackend.common.exception.ApiException;
import org.junit.jupiter.api.AfterEach;
import org.junit.jupiter.api.Test;
import org.springframework.http.HttpStatus;
import org.springframework.security.authentication.UsernamePasswordAuthenticationToken;
import org.springframework.security.core.authority.SimpleGrantedAuthority;
import org.springframework.security.core.context.SecurityContextHolder;

import java.util.List;
import java.util.UUID;

import static org.assertj.core.api.Assertions.assertThat;
import static org.assertj.core.api.Assertions.assertThatThrownBy;

class SecurityUtilsTest {

    @AfterEach
    void clearContext() {
        SecurityContextHolder.clearContext();
    }

    @Test
    void returnsCurrentUserIdAndChecksRoles() {
        UUID userId = UUID.randomUUID();
        SecurityContextHolder.getContext().setAuthentication(new UsernamePasswordAuthenticationToken(
                userId.toString(),
                null,
                List.of(new SimpleGrantedAuthority("ROLE_CONTENT_EDITOR"))
        ));

        assertThat(SecurityUtils.requireCurrentUserId()).isEqualTo(userId);
        assertThat(SecurityUtils.hasRole("CONTENT_EDITOR")).isTrue();
        assertThat(SecurityUtils.hasRole("SYSTEM_ADMIN")).isFalse();
        assertThat(SecurityUtils.isContentAdmin()).isTrue();
    }

    @Test
    void throwsUnauthorizedWhenNotAuthenticated() {
        assertThat(SecurityUtils.getCurrentUserId()).isEmpty();
        assertThatThrownBy(SecurityUtils::requireCurrentUserId)
                .isInstanceOf(ApiException.class)
                .extracting(ex -> ((ApiException) ex).getStatus())
                .isEqualTo(HttpStatus.UNAUTHORIZED);
    }
}
