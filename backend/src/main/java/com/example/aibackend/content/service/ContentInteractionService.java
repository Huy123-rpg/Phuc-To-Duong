package com.example.aibackend.content.service;

import com.example.aibackend.common.dto.PageResponse;
import com.example.aibackend.common.exception.ApiException;
import com.example.aibackend.content.dto.BookmarkResponse;
import com.example.aibackend.content.dto.ContentSummaryDto;
import com.example.aibackend.content.dto.FeedbackDto;
import com.example.aibackend.content.dto.FeedbackRequest;
import com.example.aibackend.content.entity.ContentBookmark;
import com.example.aibackend.content.entity.ContentBookmarkId;
import com.example.aibackend.content.entity.ContentFeedback;
import com.example.aibackend.content.entity.ContentStatus;
import com.example.aibackend.content.entity.CulturalContent;
import com.example.aibackend.content.mapper.ContentMapper;
import com.example.aibackend.content.repository.ContentBookmarkRepository;
import com.example.aibackend.content.repository.ContentFeedbackRepository;
import com.example.aibackend.content.repository.CulturalContentRepository;
import org.springframework.data.domain.Page;
import org.springframework.data.domain.PageRequest;
import org.springframework.data.domain.Pageable;
import org.springframework.http.HttpStatus;
import org.springframework.stereotype.Service;
import org.springframework.transaction.annotation.Transactional;

import java.util.UUID;

@Service
public class ContentInteractionService {

    private static final int MAX_PAGE_SIZE = 50;

    private final CulturalContentRepository contentRepository;
    private final ContentBookmarkRepository bookmarkRepository;
    private final ContentFeedbackRepository feedbackRepository;

    public ContentInteractionService(
            CulturalContentRepository contentRepository,
            ContentBookmarkRepository bookmarkRepository,
            ContentFeedbackRepository feedbackRepository) {
        this.contentRepository = contentRepository;
        this.bookmarkRepository = bookmarkRepository;
        this.feedbackRepository = feedbackRepository;
    }

    @Transactional(readOnly = true)
    public PageResponse<ContentSummaryDto> getMyBookmarks(UUID userId, int page, int size) {
        int safePage = Math.max(page, 0);
        int safeSize = Math.min(Math.max(size, 1), MAX_PAGE_SIZE);
        Pageable pageable = PageRequest.of(safePage, safeSize);
        Page<ContentSummaryDto> result = bookmarkRepository
                .findBookmarkedContentsByUserIdAndStatus(userId, ContentStatus.PUBLISHED, pageable)
                .map(ContentMapper::toSummaryDto);
        return PageResponse.from(result);
    }

    @Transactional
    public BookmarkResponse addBookmark(UUID userId, UUID contentId) {
        requirePublishedContent(contentId);
        ContentBookmarkId id = new ContentBookmarkId(userId, contentId);
        if (!bookmarkRepository.existsById(id)) {
            bookmarkRepository.save(new ContentBookmark(id));
        }
        return new BookmarkResponse(contentId, true);
    }

    @Transactional
    public BookmarkResponse removeBookmark(UUID userId, UUID contentId) {
        ContentBookmarkId id = new ContentBookmarkId(userId, contentId);
        if (bookmarkRepository.existsById(id)) {
            bookmarkRepository.deleteById(id);
        }
        return new BookmarkResponse(contentId, false);
    }

    @Transactional
    public FeedbackDto submitFeedback(UUID userId, UUID contentId, FeedbackRequest request) {
        requirePublishedContent(contentId);

        String trimmedComment = request.comment() != null ? request.comment().trim() : null;
        if (trimmedComment != null && trimmedComment.isEmpty()) {
            trimmedComment = null;
        }
        if (request.rating() == null && trimmedComment == null && request.isHelpful() == null) {
            throw new ApiException(
                    HttpStatus.BAD_REQUEST,
                    "EMPTY_FEEDBACK",
                    "Vui lòng nhập ít nhất một trong các thông tin: số sao, nhận xét hoặc đánh giá hữu ích"
            );
        }

        ContentFeedback feedback = feedbackRepository.findByContentIdAndUserId(contentId, userId)
                .orElseGet(() -> {
                    ContentFeedback created = new ContentFeedback();
                    created.setContentId(contentId);
                    created.setUserId(userId);
                    return created;
                });

        feedback.setRating(request.rating());
        feedback.setComment(trimmedComment);
        feedback.setIsHelpful(request.isHelpful());
        ContentFeedback saved = feedbackRepository.save(feedback);

        return new FeedbackDto(
                saved.getId(),
                saved.getContentId(),
                saved.getRating(),
                saved.getComment(),
                saved.getIsHelpful(),
                saved.getCreatedAt()
        );
    }

    private CulturalContent requirePublishedContent(UUID contentId) {
        CulturalContent content = contentRepository.findById(contentId)
                .orElseThrow(() -> new ApiException(HttpStatus.NOT_FOUND, "CONTENT_NOT_FOUND", "Không tìm thấy bài viết"));
        if (content.getStatus() != ContentStatus.PUBLISHED) {
            throw new ApiException(HttpStatus.NOT_FOUND, "CONTENT_NOT_FOUND", "Không tìm thấy bài viết");
        }
        return content;
    }
}
