package com.example.aibackend.content.dto;

import java.util.List;
import java.util.UUID;

public record CategoryDto(
        UUID id,
        UUID parentId,
        String name,
        String slug,
        String description,
        int sortOrder,
        boolean isActive,
        List<CategoryDto> children
) {}
