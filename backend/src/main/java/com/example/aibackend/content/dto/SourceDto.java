package com.example.aibackend.content.dto;

import java.time.LocalDate;
import java.util.UUID;

public record SourceDto(
        UUID id,
        String sourceTitle,
        String sourceUrl,
        String authorOrOrg,
        LocalDate accessedAt,
        String notes
) {}
