package com.example.aibackend.content.repository;

import com.example.aibackend.content.entity.ContentCategory;
import org.springframework.data.jpa.repository.JpaRepository;

import java.util.List;
import java.util.Optional;
import java.util.UUID;

public interface ContentCategoryRepository extends JpaRepository<ContentCategory, UUID> {
    List<ContentCategory> findByIsActiveTrueOrderBySortOrderAscNameAsc();
    List<ContentCategory> findAllByOrderBySortOrderAscNameAsc();
    Optional<ContentCategory> findBySlug(String slug);
    boolean existsBySlug(String slug);
}
