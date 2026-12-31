package com.example.aibackend.content.dto;

import java.util.UUID;

public record BookmarkResponse(
        UUID contentId,
        boolean bookmarked
) {}
