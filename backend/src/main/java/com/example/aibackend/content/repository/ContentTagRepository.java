package com.example.aibackend.content.repository;

import com.example.aibackend.content.entity.ContentTag;
import org.springframework.data.jpa.repository.JpaRepository;

import java.util.List;
import java.util.Optional;
import java.util.UUID;

public interface ContentTagRepository extends JpaRepository<ContentTag, UUID> {
    List<ContentTag> findAllByOrderByNameAsc();
    Optional<ContentTag> findBySlug(String slug);
    boolean existsBySlug(String slug);
    boolean existsByNameIgnoreCase(String name);
}
