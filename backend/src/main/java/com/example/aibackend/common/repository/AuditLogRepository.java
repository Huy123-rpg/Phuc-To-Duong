package com.example.aibackend.common.repository;

import com.example.aibackend.common.entity.AuditLog;
import org.springframework.data.jpa.repository.JpaRepository;

import java.util.Optional;
import java.util.UUID;

public interface AuditLogRepository extends JpaRepository<AuditLog, Long> {
    Optional<AuditLog> findTopByEntityTypeAndEntityIdAndActionOrderByCreatedAtDesc(
            String entityType,
            UUID entityId,
            String action
    );
}
