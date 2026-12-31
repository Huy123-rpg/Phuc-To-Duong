package com.example.aibackend.content.repository;

import com.example.aibackend.content.entity.ContentStatus;
import com.example.aibackend.content.entity.CulturalContent;
import org.springframework.data.jpa.repository.EntityGraph;
import org.springframework.data.jpa.repository.JpaRepository;
import org.springframework.data.jpa.repository.JpaSpecificationExecutor;

import java.util.List;
import java.util.Optional;
import java.util.UUID;

public interface CulturalContentRepository
        extends JpaRepository<CulturalContent, UUID>, JpaSpecificationExecutor<CulturalContent> {

    @EntityGraph(attributePaths = {"category", "tags"})
    Optional<CulturalContent> findBySlugAndStatus(String slug, ContentStatus status);

    @EntityGraph(attributePaths = {"category", "tags"})
    Optional<CulturalContent> findWithDetailsById(UUID id);

    boolean existsBySlug(String slug);

    @EntityGraph(attributePaths = {"category", "tags"})
    List<CulturalContent> findByStatusAndIsAiApprovedTrueOrderByPublishedAtDesc(ContentStatus status);
}
