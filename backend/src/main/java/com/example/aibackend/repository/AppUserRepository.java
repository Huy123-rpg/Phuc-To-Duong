package com.example.aibackend.repository;

import com.example.aibackend.entity.AppUser;
import org.springframework.data.jpa.repository.JpaRepository;
import java.util.Optional;
import java.util.UUID;

public interface AppUserRepository extends JpaRepository<AppUser, UUID> {
    Optional<AppUser> findByEmailNormalizedAndDeletedAtIsNull(String emailNormalized);
    boolean existsByEmailNormalizedAndDeletedAtIsNull(String emailNormalized);
}
