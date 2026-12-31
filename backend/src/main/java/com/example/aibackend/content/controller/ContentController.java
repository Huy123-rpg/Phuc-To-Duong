package com.example.aibackend.content.controller;

import com.example.aibackend.common.dto.PageResponse;
import com.example.aibackend.common.security.SecurityUtils;
import com.example.aibackend.content.dto.CategoryDto;
import com.example.aibackend.content.dto.ContentDetailDto;
import com.example.aibackend.content.dto.ContentSummaryDto;
import com.example.aibackend.content.dto.TagDto;
import com.example.aibackend.content.entity.ContentType;
import com.example.aibackend.content.service.ContentQueryService;
import org.springframework.http.ResponseEntity;
import org.springframework.web.bind.annotation.*;

import java.util.List;
import java.util.UUID;

@RestController
@RequestMapping("/api/v1/content")
public class ContentController {

    private final ContentQueryService contentQueryService;

    public ContentController(ContentQueryService contentQueryService) {
        this.contentQueryService = contentQueryService;
    }

    @GetMapping("/categories")
    public ResponseEntity<List<CategoryDto>> getCategories() {
        return ResponseEntity.ok(contentQueryService.getActiveCategoryTree());
    }

    @GetMapping("/tags")
    public ResponseEntity<List<TagDto>> getTags() {
        return ResponseEntity.ok(contentQueryService.getAllTags());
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
}
