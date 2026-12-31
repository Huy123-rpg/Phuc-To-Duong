package com.example.aibackend.security;

import com.example.aibackend.common.repository.UserGlobalRoleRepository;
import jakarta.servlet.FilterChain;
import org.junit.jupiter.api.AfterEach;
import org.junit.jupiter.api.Test;
import org.springframework.mock.web.MockHttpServletRequest;
import org.springframework.mock.web.MockHttpServletResponse;
import org.springframework.security.core.Authentication;
import org.springframework.security.core.GrantedAuthority;
import org.springframework.security.core.context.SecurityContextHolder;

import java.util.List;
import java.util.UUID;

import static org.assertj.core.api.Assertions.assertThat;
import static org.mockito.Mockito.*;

class JwtAuthenticationFilterTest {

    private static final String TEST_SECRET = "test-secret-key-at-least-32-bytes-long-123456";

    @AfterEach
    void clearContext() {
        SecurityContextHolder.clearContext();
    }

    @Test
    void validJwtLoadsGlobalRolesIntoSecurityContext() throws Exception {
        JwtService jwtService = new JwtService(TEST_SECRET, 900_000L);
        UserGlobalRoleRepository roleRepo = mock(UserGlobalRoleRepository.class);
        UUID userId = UUID.randomUUID();
        String token = jwtService.generateAccessToken(userId, "editor@example.com", UUID.randomUUID().toString());
        when(roleRepo.findRoleCodesByUserId(userId)).thenReturn(List.of("CONTENT_EDITOR", "SUPPORT"));

        JwtAuthenticationFilter filter = new JwtAuthenticationFilter(jwtService, roleRepo);
        MockHttpServletRequest req = new MockHttpServletRequest("GET", "/api/v1/admin/content");
        req.addHeader("Authorization", "Bearer " + token);
        MockHttpServletResponse res = new MockHttpServletResponse();
        FilterChain chain = mock(FilterChain.class);

        filter.doFilter(req, res, chain);

        Authentication auth = SecurityContextHolder.getContext().getAuthentication();
        assertThat(auth).isNotNull();
        assertThat(auth.getPrincipal()).isEqualTo(userId.toString());
        assertThat(auth.getAuthorities())
                .extracting(GrantedAuthority::getAuthority)
                .containsExactlyInAnyOrder("ROLE_CONTENT_EDITOR", "ROLE_SUPPORT");
        verify(chain).doFilter(req, res);
    }

    @Test
    void invalidJwtClearsContextAndContinuesChain() throws Exception {
        JwtService jwtService = new JwtService(TEST_SECRET, 900_000L);
        UserGlobalRoleRepository roleRepo = mock(UserGlobalRoleRepository.class);

        JwtAuthenticationFilter filter = new JwtAuthenticationFilter(jwtService, roleRepo);
        MockHttpServletRequest req = new MockHttpServletRequest("GET", "/api/v1/content");
        req.addHeader("Authorization", "Bearer not-a-valid-jwt");
        MockHttpServletResponse res = new MockHttpServletResponse();
        FilterChain chain = mock(FilterChain.class);

        filter.doFilter(req, res, chain);

        assertThat(SecurityContextHolder.getContext().getAuthentication()).isNull();
        verifyNoInteractions(roleRepo);
        verify(chain).doFilter(req, res);
    }
}
