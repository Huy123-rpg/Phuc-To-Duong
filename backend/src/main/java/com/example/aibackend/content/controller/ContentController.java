package com.example.aibackend.content.controller;

import com.example.aibackend.common.dto.PageResponse;
import com.example.aibackend.common.security.SecurityUtils;
import com.example.aibackend.content.dto.*;
import com.example.aibackend.content.entity.ContentType;
import com.example.aibackend.content.service.ContentInteractionService;
import com.example.aibackend.content.service.ContentQueryService;
import jakarta.validation.Valid;
import org.springframework.http.ResponseEntity;
import org.springframework.web.bind.annotation.*;

import java.util.List;
import java.util.UUID;

@RestController
@RequestMapping("/api/v1/content")
public class ContentController {

    private final ContentQueryService contentQueryService;
    private final ContentInteractionService contentInteractionService;

    public ContentController(
            ContentQueryService contentQueryService,
            ContentInteractionService contentInteractionService) {
        this.contentQueryService = contentQueryService;
        this.contentInteractionService = contentInteractionService;
    }

    @GetMapping("/categories")
    public ResponseEntity<List<CategoryDto>> getCategories() {
        return ResponseEntity.ok(contentQueryService.getActiveCategoryTree());
    }

    @GetMapping("/tags")
    public ResponseEntity<List<TagDto>> getTags() {
        return ResponseEntity.ok(contentQueryService.getAllTags());
    }

    @GetMapping("/bookmarks/me")
    public ResponseEntity<PageResponse<ContentSummaryDto>> getMyBookmarks(
            @RequestParam(defaultValue = "0") int page,
            @RequestParam(defaultValue = "10") int size) {
        UUID userId = SecurityUtils.requireCurrentUserId();
        return ResponseEntity.ok(contentInteractionService.getMyBookmarks(userId, page, size));
    }

    @GetMapping
    public ResponseEntity<PageResponse<ContentSummaryDto>> searchContents(
            @RequestParam(required = false) String keyword,
            @RequestParam(required = false) UUID categoryId,
            @RequestParam(required = false) ContentType contentType,
            @RequestParam(required = false) String tag,
            @RequestParam(required = false) String regionCode,
            @RequestParam(required = false) String languageCode,
            @RequestParam(defaultValue = "0") int page,
            @RequestParam(defaultValue = "10") int size) {
        return ResponseEntity.ok(contentQueryService.searchPublishedContents(
                keyword, categoryId, contentType, tag, regionCode, languageCode, page, size
        ));
    }

    @GetMapping("/{slug}")
    public ResponseEntity<ContentDetailDto> getBySlug(@PathVariable String slug) {
        UUID currentUserId = SecurityUtils.getCurrentUserId().orElse(null);
        return ResponseEntity.ok(contentQueryService.getPublishedBySlug(slug, currentUserId));
    }

    @PostMapping("/{contentId}/bookmark")
    public ResponseEntity<BookmarkResponse> addBookmark(@PathVariable UUID contentId) {
        UUID userId = SecurityUtils.requireCurrentUserId();
        return ResponseEntity.ok(contentInteractionService.addBookmark(userId, contentId));
    }

    @DeleteMapping("/{contentId}/bookmark")
    public ResponseEntity<BookmarkResponse> removeBookmark(@PathVariable UUID contentId) {
        UUID userId = SecurityUtils.requireCurrentUserId();
        return ResponseEntity.ok(contentInteractionService.removeBookmark(userId, contentId));
    }

    @PostMapping("/{contentId}/feedback")
    public ResponseEntity<FeedbackDto> submitFeedback(
            @PathVariable UUID contentId,
            @Valid @RequestBody FeedbackRequest request) {
        UUID userId = SecurityUtils.requireCurrentUserId();
        return ResponseEntity.ok(contentInteractionService.submitFeedback(userId, contentId, request));
    }
}
