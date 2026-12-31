package com.example.aibackend.content.repository;

import com.example.aibackend.content.entity.ContentSource;
import org.springframework.data.jpa.repository.JpaRepository;

import java.util.Collection;
import java.util.List;
import java.util.UUID;

public interface ContentSourceRepository extends JpaRepository<ContentSource, UUID> {
    List<ContentSource> findByContentIdOrderByCreatedAtAsc(UUID contentId);
    List<ContentSource> findByContentIdInOrderByCreatedAtAsc(Collection<UUID> contentIds);
}
