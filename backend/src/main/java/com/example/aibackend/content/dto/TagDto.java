package com.example.aibackend.content.dto;

import java.util.UUID;

public record TagDto(
        UUID id,
        String name,
        String slug
) {}
