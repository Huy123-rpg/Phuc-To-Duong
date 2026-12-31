package com.example.aibackend.content.dto;

import com.example.aibackend.content.entity.ContentType;

import java.time.OffsetDateTime;
import java.util.List;
import java.util.UUID;

public record ContentSummaryDto(
        UUID id,
        String title,
        String slug,
        String summary,
        ContentType contentType,
        String languageCode,
        String regionCode,
        UUID categoryId,
        String categoryName,
        String categorySlug,
        List<TagDto> tags,
        OffsetDateTime publishedAt
) {}
