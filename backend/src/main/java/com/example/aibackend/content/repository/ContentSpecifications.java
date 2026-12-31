package com.example.aibackend.content.repository;

import com.example.aibackend.content.entity.ContentStatus;
import com.example.aibackend.content.entity.ContentTag;
import com.example.aibackend.content.entity.ContentType;
import com.example.aibackend.content.entity.CulturalContent;
import jakarta.persistence.criteria.Join;
import jakarta.persistence.criteria.JoinType;
import jakarta.persistence.criteria.Predicate;
import org.springframework.data.jpa.domain.Specification;

import java.util.ArrayList;
import java.util.List;
import java.util.Locale;
import java.util.UUID;

public final class ContentSpecifications {

    private ContentSpecifications() {
    }

    public static Specification<CulturalContent> filter(
            ContentStatus status,
            String keyword,
            UUID categoryId,
            ContentType contentType,
            String tagSlug,
            String regionCode,
            String languageCode,
            Boolean aiApprovedOnly) {
        return (root, query, cb) -> {
            List<Predicate> predicates = new ArrayList<>();

            if (status != null) {
                predicates.add(cb.equal(root.get("status"), status));
            }
            if (categoryId != null) {
                predicates.add(cb.equal(root.get("category").get("id"), categoryId));
            }
            if (contentType != null) {
                predicates.add(cb.equal(root.get("contentType"), contentType));
            }
            if (regionCode != null && !regionCode.isBlank()) {
                predicates.add(cb.equal(cb.lower(root.get("regionCode")), regionCode.trim().toLowerCase(Locale.ROOT)));
            }
            if (languageCode != null && !languageCode.isBlank()) {
                predicates.add(cb.equal(cb.lower(root.get("languageCode")), languageCode.trim().toLowerCase(Locale.ROOT)));
            }
            if (Boolean.TRUE.equals(aiApprovedOnly)) {
                predicates.add(cb.isTrue(root.get("isAiApproved")));
            }
            if (keyword != null && !keyword.isBlank()) {
                String pattern = "%" + keyword.trim().toLowerCase(Locale.ROOT) + "%";
                predicates.add(cb.or(
                        cb.like(cb.lower(root.get("title")), pattern),
                        cb.like(cb.lower(cb.coalesce(root.get("summary"), "")), pattern)
                ));
            }
            if (tagSlug != null && !tagSlug.isBlank()) {
                Join<CulturalContent, ContentTag> tagJoin = root.join("tags", JoinType.INNER);
                predicates.add(cb.equal(cb.lower(tagJoin.get("slug")), tagSlug.trim().toLowerCase(Locale.ROOT)));
                query.distinct(true);
            }

            return cb.and(predicates.toArray(new Predicate[0]));
        };
    }
}
