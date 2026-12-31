package com.example.aibackend.content.repository;

import com.example.aibackend.content.entity.ContentFeedback;
import org.springframework.data.jpa.repository.JpaRepository;
import org.springframework.data.jpa.repository.Query;
import org.springframework.data.repository.query.Param;

import java.util.Optional;
import java.util.UUID;

public interface ContentFeedbackRepository extends JpaRepository<ContentFeedback, UUID> {
    Optional<ContentFeedback> findByContentIdAndUserId(UUID contentId, UUID userId);

    @Query("SELECT AVG(CAST(f.rating AS double)) FROM ContentFeedback f WHERE f.contentId = :contentId AND f.rating IS NOT NULL")
    Double findAverageRatingByContentId(@Param("contentId") UUID contentId);

    long countByContentId(UUID contentId);

    long countByContentIdAndIsHelpfulTrue(UUID contentId);
}
