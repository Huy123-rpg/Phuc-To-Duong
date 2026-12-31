package com.example.aibackend.content.dto;

import java.time.OffsetDateTime;
import java.util.UUID;

public record FeedbackDto(
        UUID id,
        UUID contentId,
        Short rating,
        String comment,
        Boolean isHelpful,
        OffsetDateTime createdAt
) {}
