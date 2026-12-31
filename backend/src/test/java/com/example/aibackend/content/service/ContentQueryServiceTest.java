package com.example.aibackend.content.service;

import com.example.aibackend.common.dto.PageResponse;
import com.example.aibackend.common.exception.ApiException;
import com.example.aibackend.content.dto.ContentDetailDto;
import com.example.aibackend.content.dto.ContentSummaryDto;
import com.example.aibackend.content.entity.*;
import com.example.aibackend.content.repository.*;
import org.junit.jupiter.api.BeforeEach;
import org.junit.jupiter.api.Test;
import org.mockito.ArgumentCaptor;
import org.springframework.data.domain.PageImpl;
import org.springframework.data.domain.Pageable;
import org.springframework.data.jpa.domain.Specification;
import org.springframework.http.HttpStatus;

import java.time.OffsetDateTime;
import java.time.ZoneOffset;
import java.util.List;
import java.util.Optional;
import java.util.UUID;

import static org.assertj.core.api.Assertions.assertThat;
import static org.assertj.core.api.Assertions.assertThatThrownBy;
import static org.mockito.ArgumentMatchers.any;
import static org.mockito.Mockito.*;

class ContentQueryServiceTest {

    private ContentCategoryRepository categoryRepo;
    private CulturalContentRepository contentRepo;
    private ContentSourceRepository sourceRepo;
    private ContentTagRepository tagRepo;
    private ContentBookmarkRepository bookmarkRepo;
    private ContentFeedbackRepository feedbackRepo;
    private ContentQueryService service;

    @BeforeEach
    void setUp() {
        categoryRepo = mock(ContentCategoryRepository.class);
        contentRepo = mock(CulturalContentRepository.class);
        sourceRepo = mock(ContentSourceRepository.class);
        tagRepo = mock(ContentTagRepository.class);
        bookmarkRepo = mock(ContentBookmarkRepository.class);
        feedbackRepo = mock(ContentFeedbackRepository.class);
        service = new ContentQueryService(categoryRepo, contentRepo, sourceRepo, tagRepo, bookmarkRepo, feedbackRepo);
    }

    @Test
    void clampsPageSizeToMax50() {
        when(contentRepo.findAll(any(Specification.class), any(Pageable.class)))
                .thenReturn(new PageImpl<>(List.of()));

        PageResponse<ContentSummaryDto> res = service.searchPublishedContents(
                "giỗ", null, ContentType.RITUAL_GUIDE, null, "NORTH", "vi", -2, 500
        );

        ArgumentCaptor<Pageable> pageableCaptor = ArgumentCaptor.forClass(Pageable.class);
        verify(contentRepo).findAll(any(Specification.class), pageableCaptor.capture());
        assertThat(pageableCaptor.getValue().getPageNumber()).isZero();
        assertThat(pageableCaptor.getValue().getPageSize()).isEqualTo(50);
        assertThat(res.items()).isEmpty();
    }

    @Test
    void getPublishedBySlugReturnsDetailWithSourcesAndBookmarkState() {
        UUID contentId = UUID.randomUUID();
        UUID userId = UUID.randomUUID();

        CulturalContent content = new CulturalContent();
        content.setId(contentId);
        content.setTitle("Nghi lễ ngày giỗ");
        content.setSlug("nghi-le-ngay-gio");
        content.setBodyMarkdown("# Nội dung");
        content.setStatus(ContentStatus.PUBLISHED);
        content.setPublishedAt(OffsetDateTime.now(ZoneOffset.UTC));

        ContentSource src = new ContentSource();
        src.setId(UUID.randomUUID());
        src.setContentId(contentId);
        src.setSourceTitle("Sách Phong tục Việt Nam");

        when(contentRepo.findBySlugAndStatus("nghi-le-ngay-gio", ContentStatus.PUBLISHED))
                .thenReturn(Optional.of(content));
        when(sourceRepo.findByContentIdOrderByCreatedAtAsc(contentId)).thenReturn(List.of(src));
        when(bookmarkRepo.existsByIdUserIdAndIdContentId(userId, contentId)).thenReturn(true);
        when(feedbackRepo.findAverageRatingByContentId(contentId)).thenReturn(4.5);
        when(feedbackRepo.countByContentId(contentId)).thenReturn(10L);
        when(feedbackRepo.countByContentIdAndIsHelpfulTrue(contentId)).thenReturn(8L);

        ContentDetailDto dto = service.getPublishedBySlug("nghi-le-ngay-gio", userId);

        assertThat(dto.slug()).isEqualTo("nghi-le-ngay-gio");
        assertThat(dto.bookmarked()).isTrue();
        assertThat(dto.sources()).hasSize(1);
        assertThat(dto.averageRating()).isEqualTo(4.5);
        assertThat(dto.feedbackCount()).isEqualTo(10L);
        assertThat(dto.helpfulCount()).isEqualTo(8L);
    }

    @Test
    void getPublishedBySlugThrows404WhenNotPublishedOrMissing() {
        when(contentRepo.findBySlugAndStatus("bai-nhap", ContentStatus.PUBLISHED))
                .thenReturn(Optional.empty());

        assertThatThrownBy(() -> service.getPublishedBySlug("bai-nhap", null))
                .isInstanceOf(ApiException.class)
                .extracting(ex -> ((ApiException) ex).getStatus())
                .isEqualTo(HttpStatus.NOT_FOUND);
    }
}
