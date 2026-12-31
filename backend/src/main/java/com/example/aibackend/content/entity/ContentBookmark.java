package com.example.aibackend.content.entity;

import jakarta.persistence.*;

import java.time.OffsetDateTime;
import java.time.ZoneOffset;

@Entity
@Table(name = "content_bookmarks", schema = "dbo")
public class ContentBookmark {

    @EmbeddedId
    private ContentBookmarkId id;

    @Column(name = "created_at", nullable = false, updatable = false)
    private OffsetDateTime createdAt = OffsetDateTime.now(ZoneOffset.UTC);

    public ContentBookmark() {
    }

    public ContentBookmark(ContentBookmarkId id) {
        this.id = id;
    }

    public ContentBookmarkId getId() { return id; }
    public void setId(ContentBookmarkId id) { this.id = id; }
    public OffsetDateTime getCreatedAt() { return createdAt; }
    public void setCreatedAt(OffsetDateTime createdAt) { this.createdAt = createdAt; }
}
