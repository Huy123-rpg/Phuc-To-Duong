package com.example.aibackend.common.service;

import com.example.aibackend.common.entity.AuditLog;
import com.example.aibackend.common.repository.AuditLogRepository;
import com.fasterxml.jackson.core.JsonProcessingException;
import com.fasterxml.jackson.databind.ObjectMapper;
import org.slf4j.Logger;
import org.slf4j.LoggerFactory;
import org.springframework.stereotype.Service;
import org.springframework.transaction.annotation.Transactional;

import java.util.Map;
import java.util.Optional;
import java.util.UUID;

@Service
public class AuditLogService {

    private static final Logger log = LoggerFactory.getLogger(AuditLogService.class);

    private final AuditLogRepository auditLogRepository;
    private final ObjectMapper objectMapper;

    public AuditLogService(AuditLogRepository auditLogRepository, ObjectMapper objectMapper) {
        this.auditLogRepository = auditLogRepository;
        this.objectMapper = objectMapper;
    }

    @Transactional
    public AuditLog record(UUID actorUserId, String action, String entityType, UUID entityId, Map<String, ?> details) {
        AuditLog entry = new AuditLog();
        entry.setActorUserId(actorUserId);
        entry.setAction(action);
        entry.setEntityType(entityType);
        entry.setEntityId(entityId);
        entry.setDetails(toJson(details));
        return auditLogRepository.save(entry);
    }

    @Transactional(readOnly = true)
    public Optional<AuditLog> findLatest(String entityType, UUID entityId, String action) {
        return auditLogRepository.findTopByEntityTypeAndEntityIdAndActionOrderByCreatedAtDesc(
                entityType, entityId, action
        );
    }

    private String toJson(Map<String, ?> details) {
        if (details == null || details.isEmpty()) {
            return "{}";
        }
        try {
            return objectMapper.writeValueAsString(details);
        } catch (JsonProcessingException e) {
            log.warn("Failed to serialize audit log details; falling back to empty JSON object", e);
            return "{}";
        }
    }
}
