package com.example.aibackend.content.repository;

import com.example.aibackend.content.entity.ContentBookmark;
import com.example.aibackend.content.entity.ContentBookmarkId;
import com.example.aibackend.content.entity.ContentStatus;
import com.example.aibackend.content.entity.CulturalContent;
import org.springframework.data.domain.Page;
import org.springframework.data.domain.Pageable;
import org.springframework.data.jpa.repository.JpaRepository;
import org.springframework.data.jpa.repository.Query;
import org.springframework.data.repository.query.Param;

import java.util.UUID;

public interface ContentBookmarkRepository extends JpaRepository<ContentBookmark, ContentBookmarkId> {
    boolean existsByIdUserIdAndIdContentId(UUID userId, UUID contentId);
    Page<ContentBookmark> findByIdUserIdOrderByCreatedAtDesc(UUID userId, Pageable pageable);
    long countByIdContentId(UUID contentId);

    @Query(
            value = "SELECT c FROM ContentBookmark b JOIN CulturalContent c ON b.id.contentId = c.id " +
                    "WHERE b.id.userId = :userId AND c.status = :status ORDER BY b.createdAt DESC",
            countQuery = "SELECT COUNT(b) FROM ContentBookmark b JOIN CulturalContent c ON b.id.contentId = c.id " +
                         "WHERE b.id.userId = :userId AND c.status = :status"
    )
    Page<CulturalContent> findBookmarkedContentsByUserIdAndStatus(
            @Param("userId") UUID userId,
            @Param("status") ContentStatus status,
            Pageable pageable
    );
}
