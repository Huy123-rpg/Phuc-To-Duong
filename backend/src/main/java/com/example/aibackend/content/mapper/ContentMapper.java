package com.example.aibackend.content.mapper;

import com.example.aibackend.content.dto.*;
import com.example.aibackend.content.entity.ContentCategory;
import com.example.aibackend.content.entity.ContentSource;
import com.example.aibackend.content.entity.ContentTag;
import com.example.aibackend.content.entity.CulturalContent;

import java.util.ArrayList;
import java.util.Comparator;
import java.util.LinkedHashMap;
import java.util.List;
import java.util.Map;
import java.util.UUID;

public final class ContentMapper {

    private ContentMapper() {
    }

    public static TagDto toTagDto(ContentTag tag) {
        return new TagDto(tag.getId(), tag.getName(), tag.getSlug());
    }

    public static SourceDto toSourceDto(ContentSource source) {
        return new SourceDto(
                source.getId(),
                source.getSourceTitle(),
                source.getSourceUrl(),
                source.getAuthorOrOrg(),
                source.getAccessedAt(),
                source.getNotes()
        );
    }

    public static List<TagDto> toTagDtos(CulturalContent content) {
        if (content.getTags() == null || content.getTags().isEmpty()) {
            return List.of();
        }
        return content.getTags().stream()
                .sorted(Comparator.comparing(ContentTag::getName, String.CASE_INSENSITIVE_ORDER))
                .map(ContentMapper::toTagDto)
                .toList();
    }

    public static ContentSummaryDto toSummaryDto(CulturalContent content) {
        ContentCategory cat = content.getCategory();
        return new ContentSummaryDto(
                content.getId(),
                content.getTitle(),
                content.getSlug(),
                content.getSummary(),
                content.getContentType(),
                content.getLanguageCode(),
                content.getRegionCode(),
                cat != null ? cat.getId() : null,
                cat != null ? cat.getName() : null,
                cat != null ? cat.getSlug() : null,
                toTagDtos(content),
                content.getPublishedAt()
        );
    }

    public static ContentDetailDto toDetailDto(
            CulturalContent content,
            List<ContentSource> sources,
            boolean bookmarked,
            Double averageRating,
            long feedbackCount,
            long helpfulCount) {
        ContentCategory cat = content.getCategory();
        List<SourceDto> sourceDtos = sources == null ? List.of() : sources.stream().map(ContentMapper::toSourceDto).toList();
        return new ContentDetailDto(
                content.getId(),
                content.getTitle(),
                content.getSlug(),
                content.getSummary(),
                content.getBodyMarkdown(),
                content.getContentType(),
                content.getLanguageCode(),
                content.getRegionCode(),
                content.getVersionNumber() != null ? content.getVersionNumber() : 1,
                cat != null ? cat.getId() : null,
                cat != null ? cat.getName() : null,
                cat != null ? cat.getSlug() : null,
                toTagDtos(content),
                sourceDtos,
                content.getPublishedAt(),
                content.getUpdatedAt(),
                bookmarked,
                averageRating,
                feedbackCount,
                helpfulCount
        );
    }

    public static List<CategoryDto> buildCategoryTree(List<ContentCategory> categories) {
        Map<UUID, List<ContentCategory>> byParent = new LinkedHashMap<>();
        List<ContentCategory> roots = new ArrayList<>();

        Map<UUID, ContentCategory> byId = new LinkedHashMap<>();
        for (ContentCategory c : categories) {
            byId.put(c.getId(), c);
        }

        for (ContentCategory c : categories) {
            if (c.getParentId() == null || !byId.containsKey(c.getParentId())) {
                roots.add(c);
            } else {
                byParent.computeIfAbsent(c.getParentId(), k -> new ArrayList<>()).add(c);
            }
        }

        return roots.stream()
                .map(root -> toCategoryNode(root, byParent))
                .toList();
    }

    private static CategoryDto toCategoryNode(ContentCategory category, Map<UUID, List<ContentCategory>> byParent) {
        List<CategoryDto> children = byParent.getOrDefault(category.getId(), List.of()).stream()
                .map(child -> toCategoryNode(child, byParent))
                .toList();
        return new CategoryDto(
                category.getId(),
                category.getParentId(),
                category.getName(),
                category.getSlug(),
                category.getDescription(),
                category.getSortOrder() != null ? category.getSortOrder() : 0,
                Boolean.TRUE.equals(category.getIsActive()),
                children
        );
    }
}
