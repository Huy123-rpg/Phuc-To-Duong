package com.example.aibackend.service;

import com.example.aibackend.dto.*;
import com.example.aibackend.entity.AppUser;
import com.example.aibackend.entity.UserProfile;
import com.example.aibackend.entity.UserSession;
import com.example.aibackend.repository.AppUserRepository;
import com.example.aibackend.repository.UserProfileRepository;
import com.example.aibackend.repository.UserSessionRepository;
import com.example.aibackend.security.JwtService;
import org.springframework.beans.factory.annotation.Value;
import org.springframework.http.HttpStatus;
import org.springframework.security.crypto.password.PasswordEncoder;
import org.springframework.stereotype.Service;
import org.springframework.transaction.annotation.Transactional;
import org.springframework.web.server.ResponseStatusException;

import java.time.OffsetDateTime;
import java.time.ZoneOffset;
import java.util.Locale;
import java.util.UUID;

@Service
public class AuthService {

    private final AppUserRepository userRepo;
    private final UserProfileRepository profileRepo;
    private final UserSessionRepository sessionRepo;
    private final PasswordEncoder passwordEncoder;
    private final JwtService jwtService;
    private final long refreshExpirationMs;

    public AuthService(
            AppUserRepository userRepo,
            UserProfileRepository profileRepo,
            UserSessionRepository sessionRepo,
            PasswordEncoder passwordEncoder,
            JwtService jwtService,
            @Value("${jwt.refresh-expiration-ms}") long refreshExpirationMs) {
        this.userRepo = userRepo;
        this.profileRepo = profileRepo;
        this.sessionRepo = sessionRepo;
        this.passwordEncoder = passwordEncoder;
        this.jwtService = jwtService;
        this.refreshExpirationMs = refreshExpirationMs;
    }

    @Transactional
    public AuthResponse register(RegisterRequest req) {
        String normalizedEmail = req.email().trim().toLowerCase(Locale.ROOT);
        if (userRepo.existsByEmailNormalizedAndDeletedAtIsNull(normalizedEmail)) {
            throw new ResponseStatusException(HttpStatus.CONFLICT, "Email đã tồn tại");
        }

        AppUser user = new AppUser();
        user.setEmail(req.email().trim());
        user.setEmailNormalized(normalizedEmail);
        user.setPasswordHash(passwordEncoder.encode(req.password()));
        user.setStatus("ACTIVE");
        user = userRepo.save(user);

        UserProfile profile = new UserProfile();
        profile.setUserId(user.getId());
        profile.setDisplayName(req.displayName().trim());
        profileRepo.save(profile);

        return createSessionAndTokens(user, profile.getDisplayName(), null, null);
    }

    @Transactional
    public AuthResponse login(LoginRequest req) {
        String normalizedEmail = req.email().trim().toLowerCase(Locale.ROOT);
        AppUser user = userRepo.findByEmailNormalizedAndDeletedAtIsNull(normalizedEmail)
                .orElseThrow(() -> new ResponseStatusException(HttpStatus.UNAUTHORIZED, "Sai email hoặc mật khẩu"));

        if (!"ACTIVE".equals(user.getStatus()) || user.getPasswordHash() == null
                || !passwordEncoder.matches(req.password(), user.getPasswordHash())) {
            throw new ResponseStatusException(HttpStatus.UNAUTHORIZED, "Sai email hoặc mật khẩu");
        }

        user.setLastLoginAt(OffsetDateTime.now(ZoneOffset.UTC));
        userRepo.save(user);

        String displayName = getDisplayName(user.getId(), user.getEmail());

        return createSessionAndTokens(user, displayName, req.deviceId(), req.deviceName());
    }

    @Transactional
    public AuthResponse refresh(RefreshRequest req) {
        String hash = JwtService.sha256Hex(req.refreshToken());
        UserSession session = sessionRepo.findByRefreshTokenHashAndRevokedAtIsNull(hash)
                .orElseThrow(() -> new ResponseStatusException(HttpStatus.UNAUTHORIZED, "Refresh token không hợp lệ"));

        OffsetDateTime now = OffsetDateTime.now(ZoneOffset.UTC);
        if (session.getExpiresAt().isBefore(now)) {
            session.setRevokedAt(now);
            session.setRevokeReason("EXPIRED");
            sessionRepo.save(session);
            throw new ResponseStatusException(HttpStatus.UNAUTHORIZED, "Refresh token đã hết hạn");
        }

        session.setRevokedAt(now);
        session.setRevokeReason("ROTATED");
        sessionRepo.save(session);

        AppUser user = userRepo.findById(session.getUserId())
                .orElseThrow(() -> new ResponseStatusException(HttpStatus.UNAUTHORIZED, "Tài khoản không tồn tại"));
        String displayName = getDisplayName(user.getId(), user.getEmail());

        return createSessionAndTokens(user, displayName, session.getDeviceId(), session.getDeviceName());
    }

    private String getDisplayName(UUID userId, String fallbackEmail) {
        return profileRepo.findById(userId)
                .map(UserProfile::getDisplayName)
                .orElse(fallbackEmail);
    }

    @Transactional
    public void logout(RefreshRequest req) {
        String hash = JwtService.sha256Hex(req.refreshToken());
        sessionRepo.findByRefreshTokenHashAndRevokedAtIsNull(hash).ifPresent(session -> {
            session.setRevokedAt(OffsetDateTime.now(ZoneOffset.UTC));
            session.setRevokeReason("USER_LOGOUT");
            sessionRepo.save(session);
        });
    }

    private AuthResponse createSessionAndTokens(AppUser user, String displayName, String deviceId, String deviceName) {
        String jti = UUID.randomUUID().toString();
        String rawRefreshToken = UUID.randomUUID() + "." + UUID.randomUUID();
        OffsetDateTime now = OffsetDateTime.now(ZoneOffset.UTC);

        UserSession session = new UserSession();
        session.setUserId(user.getId());
        session.setRefreshTokenHash(JwtService.sha256Hex(rawRefreshToken));
        session.setJti(jti);
        session.setDeviceId(deviceId);
        session.setDeviceName(deviceName);
        session.setPlatform("ANDROID");
        session.setExpiresAt(now.plusNanos(refreshExpirationMs * 1_000_000));
        session.setLastUsedAt(now);
        sessionRepo.save(session);

        String accessToken = jwtService.generateAccessToken(user.getId(), user.getEmail(), jti);
        return new AuthResponse(accessToken, rawRefreshToken, user.getId(), user.getEmail(), displayName);
    }
}
