package com.example.aibackend.content.dto;

import com.example.aibackend.content.entity.ContentType;

import java.time.OffsetDateTime;
import java.util.List;
import java.util.UUID;

public record ContentDetailDto(
        UUID id,
        String title,
        String slug,
        String summary,
        String bodyMarkdown,
        ContentType contentType,
        String languageCode,
        String regionCode,
        int versionNumber,
        UUID categoryId,
        String categoryName,
        String categorySlug,
        List<TagDto> tags,
        List<SourceDto> sources,
        OffsetDateTime publishedAt,
        OffsetDateTime updatedAt,
        boolean bookmarked,
        Double averageRating,
        long feedbackCount,
        long helpfulCount
) {}
