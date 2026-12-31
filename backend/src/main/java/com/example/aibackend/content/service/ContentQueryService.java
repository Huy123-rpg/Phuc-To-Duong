package com.example.aibackend.content.service;

import com.example.aibackend.common.dto.PageResponse;
import com.example.aibackend.common.exception.ApiException;
import com.example.aibackend.content.dto.CategoryDto;
import com.example.aibackend.content.dto.ContentDetailDto;
import com.example.aibackend.content.dto.ContentSummaryDto;
import com.example.aibackend.content.dto.TagDto;
import com.example.aibackend.content.entity.ContentSource;
import com.example.aibackend.content.entity.ContentStatus;
import com.example.aibackend.content.entity.ContentType;
import com.example.aibackend.content.entity.CulturalContent;
import com.example.aibackend.content.mapper.ContentMapper;
import com.example.aibackend.content.repository.*;
import org.springframework.data.domain.Page;
import org.springframework.data.domain.PageRequest;
import org.springframework.data.domain.Pageable;
import org.springframework.data.domain.Sort;
import org.springframework.data.jpa.domain.Specification;
import org.springframework.http.HttpStatus;
import org.springframework.stereotype.Service;
import org.springframework.transaction.annotation.Transactional;

import java.util.List;
import java.util.UUID;

@Service
public class ContentQueryService {

    private static final int MAX_PAGE_SIZE = 50;

    private final ContentCategoryRepository categoryRepository;
    private final CulturalContentRepository contentRepository;
    private final ContentSourceRepository sourceRepository;
    private final ContentTagRepository tagRepository;
    private final ContentBookmarkRepository bookmarkRepository;
    private final ContentFeedbackRepository feedbackRepository;

    public ContentQueryService(
            ContentCategoryRepository categoryRepository,
            CulturalContentRepository contentRepository,
            ContentSourceRepository sourceRepository,
            ContentTagRepository tagRepository,
            ContentBookmarkRepository bookmarkRepository,
            ContentFeedbackRepository feedbackRepository) {
        this.categoryRepository = categoryRepository;
        this.contentRepository = contentRepository;
        this.sourceRepository = sourceRepository;
        this.tagRepository = tagRepository;
        this.bookmarkRepository = bookmarkRepository;
        this.feedbackRepository = feedbackRepository;
    }

    @Transactional(readOnly = true)
    public List<CategoryDto> getActiveCategoryTree() {
        return ContentMapper.buildCategoryTree(categoryRepository.findByIsActiveTrueOrderBySortOrderAscNameAsc());
    }

    @Transactional(readOnly = true)
    public List<TagDto> getAllTags() {
        return tagRepository.findAllByOrderByNameAsc().stream()
                .map(ContentMapper::toTagDto)
                .toList();
    }

    @Transactional(readOnly = true)
    public PageResponse<ContentSummaryDto> searchPublishedContents(
            String keyword,
            UUID categoryId,
            ContentType contentType,
            String tagSlug,
            String regionCode,
            String languageCode,
            int page,
            int size) {
        int safePage = Math.max(page, 0);
        int safeSize = Math.min(Math.max(size, 1), MAX_PAGE_SIZE);
        Pageable pageable = PageRequest.of(safePage, safeSize, Sort.by(Sort.Direction.DESC, "publishedAt", "createdAt"));

        Specification<CulturalContent> spec = ContentSpecifications.filter(
                ContentStatus.PUBLISHED,
                keyword,
                categoryId,
                contentType,
                tagSlug,
                regionCode,
                languageCode,
                false
        );

        Page<ContentSummaryDto> result = contentRepository.findAll(spec, pageable)
                .map(ContentMapper::toSummaryDto);
        return PageResponse.from(result);
    }

    @Transactional(readOnly = true)
    public ContentDetailDto getPublishedBySlug(String slug, UUID currentUserId) {
        CulturalContent content = contentRepository.findBySlugAndStatus(slug, ContentStatus.PUBLISHED)
                .orElseThrow(() -> new ApiException(HttpStatus.NOT_FOUND, "CONTENT_NOT_FOUND", "Không tìm thấy bài viết"));

        List<ContentSource> sources = sourceRepository.findByContentIdOrderByCreatedAtAsc(content.getId());
        boolean bookmarked = currentUserId != null
                && bookmarkRepository.existsByIdUserIdAndIdContentId(currentUserId, content.getId());
        Double averageRating = feedbackRepository.findAverageRatingByContentId(content.getId());
        long feedbackCount = feedbackRepository.countByContentId(content.getId());
        long helpfulCount = feedbackRepository.countByContentIdAndIsHelpfulTrue(content.getId());

        return ContentMapper.toDetailDto(content, sources, bookmarked, averageRating, feedbackCount, helpfulCount);
    }
}
