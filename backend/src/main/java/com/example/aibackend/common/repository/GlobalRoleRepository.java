package com.example.aibackend.common.repository;

import com.example.aibackend.common.entity.GlobalRole;
import org.springframework.data.jpa.repository.JpaRepository;

import java.util.Optional;

public interface GlobalRoleRepository extends JpaRepository<GlobalRole, Short> {
    Optional<GlobalRole> findByRoleCode(String roleCode);
}
