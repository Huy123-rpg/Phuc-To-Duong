package com.example.aibackend.content.service;

import com.example.aibackend.common.exception.ApiException;
import com.example.aibackend.content.dto.BookmarkResponse;
import com.example.aibackend.content.dto.FeedbackDto;
import com.example.aibackend.content.dto.FeedbackRequest;
import com.example.aibackend.content.entity.*;
import com.example.aibackend.content.repository.ContentBookmarkRepository;
import com.example.aibackend.content.repository.ContentFeedbackRepository;
import com.example.aibackend.content.repository.CulturalContentRepository;
import org.junit.jupiter.api.BeforeEach;
import org.junit.jupiter.api.Test;
import org.springframework.http.HttpStatus;

import java.util.Optional;
import java.util.UUID;

import static org.assertj.core.api.Assertions.assertThat;
import static org.assertj.core.api.Assertions.assertThatThrownBy;
import static org.mockito.ArgumentMatchers.any;
import static org.mockito.Mockito.*;

class ContentInteractionServiceTest {

    private CulturalContentRepository contentRepo;
    private ContentBookmarkRepository bookmarkRepo;
    private ContentFeedbackRepository feedbackRepo;
    private ContentInteractionService service;

    @BeforeEach
    void setUp() {
        contentRepo = mock(CulturalContentRepository.class);
        bookmarkRepo = mock(ContentBookmarkRepository.class);
        feedbackRepo = mock(ContentFeedbackRepository.class);
        service = new ContentInteractionService(contentRepo, bookmarkRepo, feedbackRepo);
    }

    @Test
    void addBookmarkIsIdempotentAndRequiresPublishedContent() {
        UUID userId = UUID.randomUUID();
        UUID contentId = UUID.randomUUID();
        CulturalContent published = new CulturalContent();
        published.setId(contentId);
        published.setStatus(ContentStatus.PUBLISHED);

        when(contentRepo.findById(contentId)).thenReturn(Optional.of(published));
        when(bookmarkRepo.existsById(new ContentBookmarkId(userId, contentId))).thenReturn(true);

        BookmarkResponse res = service.addBookmark(userId, contentId);

        assertThat(res.bookmarked()).isTrue();
        verify(bookmarkRepo, never()).save(any());
    }

    @Test
    void addBookmarkRejectsDraftContent() {
        UUID userId = UUID.randomUUID();
        UUID contentId = UUID.randomUUID();
        CulturalContent draft = new CulturalContent();
        draft.setId(contentId);
        draft.setStatus(ContentStatus.DRAFT);

        when(contentRepo.findById(contentId)).thenReturn(Optional.of(draft));

        assertThatThrownBy(() -> service.addBookmark(userId, contentId))
                .isInstanceOf(ApiException.class)
                .extracting(ex -> ((ApiException) ex).getStatus())
                .isEqualTo(HttpStatus.NOT_FOUND);
    }

    @Test
    void submitFeedbackUpsertsExistingUserFeedback() {
        UUID userId = UUID.randomUUID();
        UUID contentId = UUID.randomUUID();
        CulturalContent published = new CulturalContent();
        published.setId(contentId);
        published.setStatus(ContentStatus.PUBLISHED);

        ContentFeedback existing = new ContentFeedback();
        existing.setId(UUID.randomUUID());
        existing.setContentId(contentId);
        existing.setUserId(userId);
        existing.setRating((short) 3);

        when(contentRepo.findById(contentId)).thenReturn(Optional.of(published));
        when(feedbackRepo.findByContentIdAndUserId(contentId, userId)).thenReturn(Optional.of(existing));
        when(feedbackRepo.save(any(ContentFeedback.class))).thenAnswer(inv -> inv.getArgument(0));

        FeedbackDto dto = service.submitFeedback(userId, contentId, new FeedbackRequest((short) 5, "  Rất hữu ích  ", true));

        assertThat(dto.id()).isEqualTo(existing.getId());
        assertThat(dto.rating()).isEqualTo((short) 5);
        assertThat(dto.comment()).isEqualTo("Rất hữu ích");
        assertThat(dto.isHelpful()).isTrue();
    }

    @Test
    void submitFeedbackRejectsEmptyPayload() {
        UUID userId = UUID.randomUUID();
        UUID contentId = UUID.randomUUID();
        CulturalContent published = new CulturalContent();
        published.setId(contentId);
        published.setStatus(ContentStatus.PUBLISHED);

        when(contentRepo.findById(contentId)).thenReturn(Optional.of(published));

        assertThatThrownBy(() -> service.submitFeedback(userId, contentId, new FeedbackRequest(null, "   ", null)))
                .isInstanceOf(ApiException.class)
                .extracting(ex -> ((ApiException) ex).getStatus())
                .isEqualTo(HttpStatus.BAD_REQUEST);
    }
}
