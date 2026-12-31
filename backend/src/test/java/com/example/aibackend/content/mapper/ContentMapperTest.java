package com.example.aibackend.content.mapper;

import com.example.aibackend.content.dto.CategoryDto;
import com.example.aibackend.content.entity.ContentCategory;
import org.junit.jupiter.api.Test;

import java.util.List;
import java.util.UUID;

import static org.assertj.core.api.Assertions.assertThat;

class ContentMapperTest {

    @Test
    void buildsHierarchicalCategoryTree() {
        UUID rootId = UUID.randomUUID();
        UUID childId = UUID.randomUUID();

        ContentCategory root = new ContentCategory();
        root.setId(rootId);
        root.setName("Nghi lễ");
        root.setSlug("nghi-le");
        root.setSortOrder(1);
        root.setIsActive(true);

        ContentCategory child = new ContentCategory();
        child.setId(childId);
        child.setParentId(rootId);
        child.setName("Ngày giỗ");
        child.setSlug("ngay-gio");
        child.setSortOrder(1);
        child.setIsActive(true);

        ContentCategory orphan = new ContentCategory();
        orphan.setId(UUID.randomUUID());
        orphan.setParentId(UUID.randomUUID()); // inactive/missing parent
        orphan.setName("Chủ đề khác");
        orphan.setSlug("chu-de-khac");
        orphan.setSortOrder(2);
        orphan.setIsActive(true);

        List<CategoryDto> tree = ContentMapper.buildCategoryTree(List.of(root, child, orphan));

        assertThat(tree).hasSize(2);
        assertThat(tree.get(0).slug()).isEqualTo("nghi-le");
        assertThat(tree.get(0).children()).hasSize(1);
        assertThat(tree.get(0).children().get(0).slug()).isEqualTo("ngay-gio");
        assertThat(tree.get(1).slug()).isEqualTo("chu-de-khac");
    }
}
