package com.example.aibackend.common.service;

import com.example.aibackend.common.entity.AuditLog;
import com.example.aibackend.common.repository.AuditLogRepository;
import com.fasterxml.jackson.databind.ObjectMapper;
import org.junit.jupiter.api.Test;
import org.mockito.ArgumentCaptor;

import java.util.Map;
import java.util.UUID;

import static org.assertj.core.api.Assertions.assertThat;
import static org.mockito.ArgumentMatchers.any;
import static org.mockito.Mockito.*;

class AuditLogServiceTest {

    @Test
    void recordsSerializedJsonDetails() {
        AuditLogRepository repo = mock(AuditLogRepository.class);
        when(repo.save(any(AuditLog.class))).thenAnswer(inv -> inv.getArgument(0));
        AuditLogService service = new AuditLogService(repo, new ObjectMapper());

        UUID actorId = UUID.randomUUID();
        UUID entityId = UUID.randomUUID();
        service.record(actorId, "CONTENT_REJECTED", "CULTURAL_CONTENT", entityId, Map.of("reason", "Thiếu nguồn"));

        ArgumentCaptor<AuditLog> captor = ArgumentCaptor.forClass(AuditLog.class);
        verify(repo).save(captor.capture());
        AuditLog saved = captor.getValue();
        assertThat(saved.getActorUserId()).isEqualTo(actorId);
        assertThat(saved.getAction()).isEqualTo("CONTENT_REJECTED");
        assertThat(saved.getEntityType()).isEqualTo("CULTURAL_CONTENT");
        assertThat(saved.getEntityId()).isEqualTo(entityId);
        assertThat(saved.getDetails()).contains("\"reason\":\"Thiếu nguồn\"");
    }

    @Test
    void fallsBackToEmptyJsonObjectWhenDetailsNull() {
        AuditLogRepository repo = mock(AuditLogRepository.class);
        when(repo.save(any(AuditLog.class))).thenAnswer(inv -> inv.getArgument(0));
        AuditLogService service = new AuditLogService(repo, new ObjectMapper());

        AuditLog saved = service.record(UUID.randomUUID(), "TEST", "ENTITY", UUID.randomUUID(), null);
        assertThat(saved.getDetails()).isEqualTo("{}");
    }
}
