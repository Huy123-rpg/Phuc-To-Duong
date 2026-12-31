package com.example.aibackend.content.repository;

import com.example.aibackend.content.entity.ContentBookmark;
import com.example.aibackend.content.entity.ContentBookmarkId;
import org.springframework.data.domain.Page;
import org.springframework.data.domain.Pageable;
import org.springframework.data.jpa.repository.JpaRepository;

import java.util.UUID;

public interface ContentBookmarkRepository extends JpaRepository<ContentBookmark, ContentBookmarkId> {
    boolean existsByIdUserIdAndIdContentId(UUID userId, UUID contentId);
    Page<ContentBookmark> findByIdUserIdOrderByCreatedAtDesc(UUID userId, Pageable pageable);
    long countByIdContentId(UUID contentId);
}
