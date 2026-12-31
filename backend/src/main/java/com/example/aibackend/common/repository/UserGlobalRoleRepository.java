package com.example.aibackend.common.repository;

import com.example.aibackend.common.entity.UserGlobalRole;
import com.example.aibackend.common.entity.UserGlobalRoleId;
import org.springframework.data.jpa.repository.JpaRepository;
import org.springframework.data.jpa.repository.Query;
import org.springframework.data.repository.query.Param;

import java.util.List;
import java.util.UUID;

public interface UserGlobalRoleRepository extends JpaRepository<UserGlobalRole, UserGlobalRoleId> {

    @Query("SELECT ugr.role.roleCode FROM UserGlobalRole ugr WHERE ugr.id.userId = :userId")
    List<String> findRoleCodesByUserId(@Param("userId") UUID userId);
}
