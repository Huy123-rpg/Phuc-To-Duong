package com.example.aibackend.content.dto;

import jakarta.validation.constraints.Max;
import jakarta.validation.constraints.Min;
import jakarta.validation.constraints.Size;

public record FeedbackRequest(
        @Min(value = 1, message = "Đánh giá phải từ 1 đến 5 sao")
        @Max(value = 5, message = "Đánh giá phải từ 1 đến 5 sao")
        Short rating,

        @Size(max = 1500, message = "Nhận xét tối đa 1500 ký tự")
        String comment,

        Boolean isHelpful
) {}
