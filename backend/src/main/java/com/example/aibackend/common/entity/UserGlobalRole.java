package com.example.aibackend.common.entity;

import jakarta.persistence.*;

import java.time.OffsetDateTime;
import java.time.ZoneOffset;
import java.util.UUID;

@Entity
@Table(name = "user_global_roles", schema = "dbo")
public class UserGlobalRole {

    @EmbeddedId
    private UserGlobalRoleId id;

    @ManyToOne(fetch = FetchType.LAZY)
    @JoinColumn(name = "role_id", insertable = false, updatable = false)
    private GlobalRole role;

    @Column(name = "granted_by")
    private UUID grantedBy;

    @Column(name = "granted_at", nullable = false, updatable = false)
    private OffsetDateTime grantedAt = OffsetDateTime.now(ZoneOffset.UTC);

    public UserGlobalRoleId getId() { return id; }
    public void setId(UserGlobalRoleId id) { this.id = id; }
    public GlobalRole getRole() { return role; }
    public void setRole(GlobalRole role) { this.role = role; }
    public UUID getGrantedBy() { return grantedBy; }
    public void setGrantedBy(UUID grantedBy) { this.grantedBy = grantedBy; }
    public OffsetDateTime getGrantedAt() { return grantedAt; }
    public void setGrantedAt(OffsetDateTime grantedAt) { this.grantedAt = grantedAt; }
}
