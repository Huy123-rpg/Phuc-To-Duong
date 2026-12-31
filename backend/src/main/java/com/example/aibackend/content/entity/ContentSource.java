package com.example.aibackend.content.entity;

import jakarta.persistence.*;

import java.time.LocalDate;
import java.time.OffsetDateTime;
import java.time.ZoneOffset;
import java.util.UUID;

@Entity
@Table(name = "content_sources", schema = "dbo")
public class ContentSource {

    @Id
    @GeneratedValue(strategy = GenerationType.UUID)
    @Column(name = "id", updatable = false, nullable = false)
    private UUID id;

    @Column(name = "content_id", nullable = false)
    private UUID contentId;

    @Column(name = "source_title", nullable = false, length = 300)
    private String sourceTitle;

    @Column(name = "source_url", columnDefinition = "NVARCHAR(MAX)")
    private String sourceUrl;

    @Column(name = "author_or_org", length = 200)
    private String authorOrOrg;

    @Column(name = "accessed_at")
    private LocalDate accessedAt;

    @Column(name = "notes", length = 700)
    private String notes;

    @Column(name = "created_at", nullable = false, updatable = false)
    private OffsetDateTime createdAt = OffsetDateTime.now(ZoneOffset.UTC);

    public UUID getId() { return id; }
    public void setId(UUID id) { this.id = id; }
    public UUID getContentId() { return contentId; }
    public void setContentId(UUID contentId) { this.contentId = contentId; }
    public String getSourceTitle() { return sourceTitle; }
    public void setSourceTitle(String sourceTitle) { this.sourceTitle = sourceTitle; }
    public String getSourceUrl() { return sourceUrl; }
    public void setSourceUrl(String sourceUrl) { this.sourceUrl = sourceUrl; }
    public String getAuthorOrOrg() { return authorOrOrg; }
    public void setAuthorOrOrg(String authorOrOrg) { this.authorOrOrg = authorOrOrg; }
    public LocalDate getAccessedAt() { return accessedAt; }
    public void setAccessedAt(LocalDate accessedAt) { this.accessedAt = accessedAt; }
    public String getNotes() { return notes; }
    public void setNotes(String notes) { this.notes = notes; }
    public OffsetDateTime getCreatedAt() { return createdAt; }
    public void setCreatedAt(OffsetDateTime createdAt) { this.createdAt = createdAt; }
}
