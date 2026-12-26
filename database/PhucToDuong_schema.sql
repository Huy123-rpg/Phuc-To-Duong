/*=============================================================================
  PHUC TO DUONG - SQL SERVER DATABASE
  Target: Microsoft SQL Server 2019 or newer
  Backend: Java 17 / Spring Boot 3
  Client: Android native (Java)

  Run this file in SQL Server Management Studio (SSMS).
  It creates the database if it does not already exist and builds the schema.

  Security notes:
  - Store passwords as Argon2id/BCrypt hashes in the backend.
  - Store refresh tokens, verification tokens and invitation tokens as hashes.
  - Keep AI provider keys and Google Play secrets outside the database.
  - Store uploaded binaries in private object storage; keep metadata here.
  - All foreign keys use NO ACTION deliberately. Use soft delete and explicit,
    audited workflows to avoid SQL Server multiple-cascade-path errors.
  - DATETIMEOFFSET values are stored in UTC (+00:00).
=============================================================================*/
IF DB_ID(N'PhucToDuong') IS NULL
BEGIN
    CREATE DATABASE [PhucToDuong];
END;
GO
USE [PhucToDuong];
GO
SET NOCOUNT ON;
SET ANSI_NULLS ON;
SET QUOTED_IDENTIFIER ON;
SET ANSI_PADDING ON;
SET ANSI_WARNINGS ON;
SET ARITHABORT ON;
SET CONCAT_NULL_YIELDS_NULL ON;
SET NUMERIC_ROUNDABORT OFF;
GO

-- --------------------------------------------------------------------------
-- 3. ACCOUNTS, AUTHENTICATION AND GLOBAL ADMINISTRATION
-- --------------------------------------------------------------------------
CREATE TABLE dbo.app_users (
    id                  UNIQUEIDENTIFIER PRIMARY KEY DEFAULT NEWSEQUENTIALID(),
    email               NVARCHAR(320) NOT NULL,
    email_normalized    NVARCHAR(320) NOT NULL,
    phone_number        NVARCHAR(30),
    password_hash       NVARCHAR(255),
    status              NVARCHAR(20) NOT NULL DEFAULT 'PENDING_VERIFICATION' CHECK (status IN ('PENDING_VERIFICATION', 'ACTIVE', 'LOCKED', 'DELETED')),
    email_verified_at   DATETIMEOFFSET(3),
    last_login_at       DATETIMEOFFSET(3),
    created_at          DATETIMEOFFSET(3) NOT NULL DEFAULT TODATETIMEOFFSET(SYSUTCDATETIME(), '+00:00'),
    updated_at          DATETIMEOFFSET(3) NOT NULL DEFAULT TODATETIMEOFFSET(SYSUTCDATETIME(), '+00:00'),
    deleted_at          DATETIMEOFFSET(3),
    CONSTRAINT ck_app_users_email_normalized CHECK (email_normalized = LOWER(LTRIM(RTRIM(email_normalized)))),
    CONSTRAINT ck_app_users_deleted CHECK ((status = 'DELETED' AND deleted_at IS NOT NULL) OR (status <> 'DELETED' AND deleted_at IS NULL))
);
CREATE UNIQUE INDEX ux_app_users_email_active ON dbo.app_users(email_normalized) WHERE deleted_at IS NULL;
CREATE UNIQUE INDEX ux_app_users_phone_active ON dbo.app_users(phone_number) WHERE phone_number IS NOT NULL AND deleted_at IS NULL;
CREATE INDEX ix_app_users_status_created ON dbo.app_users(status, created_at DESC);

CREATE TABLE dbo.user_profiles (
    user_id             UNIQUEIDENTIFIER PRIMARY KEY REFERENCES dbo.app_users(id),
    display_name        NVARCHAR(120) NOT NULL,
    avatar_media_id     UNIQUEIDENTIFIER,
    date_of_birth       DATE,
    preferred_language  NVARCHAR(10) NOT NULL DEFAULT 'vi',
    timezone            NVARCHAR(80) NOT NULL DEFAULT 'Asia/Ho_Chi_Minh',
    bio                 NVARCHAR(500),
    created_at          DATETIMEOFFSET(3) NOT NULL DEFAULT TODATETIMEOFFSET(SYSUTCDATETIME(), '+00:00'),
    updated_at          DATETIMEOFFSET(3) NOT NULL DEFAULT TODATETIMEOFFSET(SYSUTCDATETIME(), '+00:00')
);

CREATE TABLE dbo.auth_identities (
    id                  UNIQUEIDENTIFIER PRIMARY KEY DEFAULT NEWSEQUENTIALID(),
    user_id             UNIQUEIDENTIFIER NOT NULL REFERENCES dbo.app_users(id),
    provider            NVARCHAR(12) NOT NULL CHECK (provider IN ('GOOGLE', 'APPLE')),
    provider_subject    NVARCHAR(255) NOT NULL,
    provider_email      NVARCHAR(320),
    created_at          DATETIMEOFFSET(3) NOT NULL DEFAULT TODATETIMEOFFSET(SYSUTCDATETIME(), '+00:00'),
    last_used_at        DATETIMEOFFSET(3),
    CONSTRAINT ux_auth_identity_provider_subject UNIQUE (provider, provider_subject),
    CONSTRAINT ux_auth_identity_user_provider UNIQUE (user_id, provider)
);
CREATE INDEX ix_auth_identities_user ON dbo.auth_identities(user_id);

CREATE TABLE dbo.user_sessions (
    id                  UNIQUEIDENTIFIER PRIMARY KEY DEFAULT NEWSEQUENTIALID(),
    user_id             UNIQUEIDENTIFIER NOT NULL REFERENCES dbo.app_users(id),
    refresh_token_hash  CHAR(64) NOT NULL UNIQUE,
    jti                 NVARCHAR(100) NOT NULL UNIQUE,
    device_id           NVARCHAR(160),
    device_name         NVARCHAR(160),
    platform            NVARCHAR(12) NOT NULL DEFAULT 'ANDROID' CHECK (platform IN ('ANDROID', 'IOS', 'WEB')),
    ip_address          VARCHAR(45),
    user_agent          NVARCHAR(500),
    created_at          DATETIMEOFFSET(3) NOT NULL DEFAULT TODATETIMEOFFSET(SYSUTCDATETIME(), '+00:00'),
    expires_at          DATETIMEOFFSET(3) NOT NULL,
    last_used_at        DATETIMEOFFSET(3),
    revoked_at          DATETIMEOFFSET(3),
    revoke_reason       NVARCHAR(120),
    CONSTRAINT ck_user_sessions_expiry CHECK (expires_at > created_at)
);
CREATE INDEX ix_user_sessions_user_active ON dbo.user_sessions(user_id, expires_at DESC) WHERE revoked_at IS NULL;

CREATE TABLE dbo.verification_challenges (
    id                  UNIQUEIDENTIFIER PRIMARY KEY DEFAULT NEWSEQUENTIALID(),
    user_id             UNIQUEIDENTIFIER REFERENCES dbo.app_users(id),
    purpose             NVARCHAR(14) NOT NULL CHECK (purpose IN ('EMAIL_VERIFY', 'PASSWORD_RESET', 'LOGIN_OTP')),
    destination         NVARCHAR(320) NOT NULL,
    token_hash          CHAR(64) NOT NULL UNIQUE,
    attempts            SMALLINT NOT NULL DEFAULT 0,
    max_attempts        SMALLINT NOT NULL DEFAULT 5,
    created_at          DATETIMEOFFSET(3) NOT NULL DEFAULT TODATETIMEOFFSET(SYSUTCDATETIME(), '+00:00'),
    expires_at          DATETIMEOFFSET(3) NOT NULL,
    consumed_at         DATETIMEOFFSET(3),
    CONSTRAINT ck_verification_attempts CHECK (attempts >= 0 AND max_attempts BETWEEN 1 AND 10),
    CONSTRAINT ck_verification_expiry CHECK (expires_at > created_at)
);
CREATE INDEX ix_verification_challenges_active ON dbo.verification_challenges(destination, purpose, expires_at DESC)
    WHERE consumed_at IS NULL;

CREATE TABLE dbo.global_roles (
    id                  SMALLINT IDENTITY(1,1) PRIMARY KEY,
    role_code           NVARCHAR(50) NOT NULL UNIQUE,
    role_name           NVARCHAR(100) NOT NULL,
    description         NVARCHAR(300)
);

CREATE TABLE dbo.user_global_roles (
    user_id             UNIQUEIDENTIFIER NOT NULL REFERENCES dbo.app_users(id),
    role_id             SMALLINT NOT NULL REFERENCES dbo.global_roles(id),
    granted_by          UNIQUEIDENTIFIER REFERENCES dbo.app_users(id),
    granted_at          DATETIMEOFFSET(3) NOT NULL DEFAULT TODATETIMEOFFSET(SYSUTCDATETIME(), '+00:00'),
    PRIMARY KEY (user_id, role_id)
);
CREATE INDEX ix_user_global_roles_role ON dbo.user_global_roles(role_id);

-- --------------------------------------------------------------------------
-- 4. FAMILIES AND MEMBERSHIP
-- --------------------------------------------------------------------------
CREATE TABLE dbo.families (
    id                  UNIQUEIDENTIFIER PRIMARY KEY DEFAULT NEWSEQUENTIALID(),
    name                NVARCHAR(160) NOT NULL,
    description         NVARCHAR(1000),
    cover_media_id      UNIQUEIDENTIFIER,
    status              NVARCHAR(12) NOT NULL DEFAULT 'ACTIVE' CHECK (status IN ('ACTIVE', 'ARCHIVED', 'SUSPENDED')),
    timezone            NVARCHAR(80) NOT NULL DEFAULT 'Asia/Ho_Chi_Minh',
    region_code         NVARCHAR(20),
    created_by_user_id  UNIQUEIDENTIFIER NOT NULL REFERENCES dbo.app_users(id),
    settings            NVARCHAR(MAX) NOT NULL DEFAULT N'{}' CHECK (ISJSON(settings) = 1),
    created_at          DATETIMEOFFSET(3) NOT NULL DEFAULT TODATETIMEOFFSET(SYSUTCDATETIME(), '+00:00'),
    updated_at          DATETIMEOFFSET(3) NOT NULL DEFAULT TODATETIMEOFFSET(SYSUTCDATETIME(), '+00:00'),
    archived_at         DATETIMEOFFSET(3)
);
CREATE INDEX ix_families_creator ON dbo.families(created_by_user_id, created_at DESC);
CREATE INDEX ix_families_status ON dbo.families(status);

CREATE TABLE dbo.family_members (
    id                  UNIQUEIDENTIFIER PRIMARY KEY DEFAULT NEWSEQUENTIALID(),
    family_id           UNIQUEIDENTIFIER NOT NULL REFERENCES dbo.families(id),
    user_id             UNIQUEIDENTIFIER NOT NULL REFERENCES dbo.app_users(id),
    role                NVARCHAR(12) NOT NULL DEFAULT 'MEMBER' CHECK (role IN ('OWNER', 'ADMIN', 'EDITOR', 'MEMBER', 'VIEWER')),
    status              NVARCHAR(12) NOT NULL DEFAULT 'ACTIVE' CHECK (status IN ('ACTIVE', 'SUSPENDED', 'LEFT')),
    nickname            NVARCHAR(120),
    joined_at           DATETIMEOFFSET(3) NOT NULL DEFAULT TODATETIMEOFFSET(SYSUTCDATETIME(), '+00:00'),
    left_at             DATETIMEOFFSET(3),
    invited_by_user_id  UNIQUEIDENTIFIER REFERENCES dbo.app_users(id),
    created_at          DATETIMEOFFSET(3) NOT NULL DEFAULT TODATETIMEOFFSET(SYSUTCDATETIME(), '+00:00'),
    updated_at          DATETIMEOFFSET(3) NOT NULL DEFAULT TODATETIMEOFFSET(SYSUTCDATETIME(), '+00:00'),
    CONSTRAINT ux_family_member_family_user UNIQUE (family_id, user_id),
    CONSTRAINT ux_family_member_family_id_user UNIQUE (family_id, id),
    CONSTRAINT ck_family_member_left CHECK ((status = 'LEFT' AND left_at IS NOT NULL) OR status <> 'LEFT')
);
CREATE UNIQUE INDEX ux_family_single_owner ON dbo.family_members(family_id)
    WHERE role = 'OWNER' AND status = 'ACTIVE';
CREATE INDEX ix_family_members_user_status ON dbo.family_members(user_id, status);
CREATE INDEX ix_family_members_family_status ON dbo.family_members(family_id, status);

CREATE TABLE dbo.family_invitations (
    id                  UNIQUEIDENTIFIER PRIMARY KEY DEFAULT NEWSEQUENTIALID(),
    family_id           UNIQUEIDENTIFIER NOT NULL REFERENCES dbo.families(id),
    invited_email       NVARCHAR(320) NOT NULL,
    invited_email_normalized NVARCHAR(320) NOT NULL,
    invited_user_id     UNIQUEIDENTIFIER REFERENCES dbo.app_users(id),
    invited_role        NVARCHAR(12) NOT NULL DEFAULT 'MEMBER' CHECK (invited_role IN ('OWNER', 'ADMIN', 'EDITOR', 'MEMBER', 'VIEWER')),
    invited_by_user_id  UNIQUEIDENTIFIER NOT NULL REFERENCES dbo.app_users(id),
    invitation_token_hash CHAR(64) NOT NULL UNIQUE,
    status              NVARCHAR(12) NOT NULL DEFAULT 'PENDING' CHECK (status IN ('PENDING', 'ACCEPTED', 'DECLINED', 'EXPIRED', 'REVOKED')),
    created_at          DATETIMEOFFSET(3) NOT NULL DEFAULT TODATETIMEOFFSET(SYSUTCDATETIME(), '+00:00'),
    expires_at          DATETIMEOFFSET(3) NOT NULL,
    responded_at        DATETIMEOFFSET(3),
    CONSTRAINT ck_family_invite_email CHECK (invited_email_normalized = LOWER(LTRIM(RTRIM(invited_email_normalized)))),
    CONSTRAINT ck_family_invite_expiry CHECK (expires_at > created_at),
    CONSTRAINT ck_family_invite_role CHECK (invited_role <> 'OWNER')
);
CREATE UNIQUE INDEX ux_family_pending_invite_email ON dbo.family_invitations(family_id, invited_email_normalized)
    WHERE status = 'PENDING';
CREATE INDEX ix_family_invitations_expiry ON dbo.family_invitations(expires_at) WHERE status = 'PENDING';

-- --------------------------------------------------------------------------
-- 5. MEDIA METADATA
-- --------------------------------------------------------------------------
CREATE TABLE dbo.media_files (
    id                  UNIQUEIDENTIFIER PRIMARY KEY DEFAULT NEWSEQUENTIALID(),
    owner_user_id       UNIQUEIDENTIFIER REFERENCES dbo.app_users(id),
    family_id           UNIQUEIDENTIFIER REFERENCES dbo.families(id),
    category            NVARCHAR(12) NOT NULL DEFAULT 'OTHER' CHECK (category IN ('AVATAR', 'PERSON_PHOTO', 'DOCUMENT', 'AUDIO', 'VIDEO', 'OTHER')),
    visibility          NVARCHAR(12) NOT NULL DEFAULT 'PRIVATE' CHECK (visibility IN ('PRIVATE', 'FAMILY', 'PUBLIC')),
    upload_status       NVARCHAR(12) NOT NULL DEFAULT 'PENDING' CHECK (upload_status IN ('PENDING', 'READY', 'FAILED', 'DELETED')),
    storage_provider    NVARCHAR(40) NOT NULL,
    storage_bucket      NVARCHAR(120) NOT NULL,
    object_key          NVARCHAR(700) NOT NULL UNIQUE,
    original_file_name  NVARCHAR(255),
    mime_type           NVARCHAR(150) NOT NULL,
    file_size_bytes     BIGINT NOT NULL,
    sha256_checksum     CHAR(64),
    created_at          DATETIMEOFFSET(3) NOT NULL DEFAULT TODATETIMEOFFSET(SYSUTCDATETIME(), '+00:00'),
    updated_at          DATETIMEOFFSET(3) NOT NULL DEFAULT TODATETIMEOFFSET(SYSUTCDATETIME(), '+00:00'),
    deleted_at          DATETIMEOFFSET(3),
    CONSTRAINT ck_media_file_size CHECK (file_size_bytes > 0 AND file_size_bytes <= 104857600),
    CONSTRAINT ux_media_file_id_family UNIQUE (id, family_id)
);
CREATE INDEX ix_media_files_owner ON dbo.media_files(owner_user_id, created_at DESC);
CREATE INDEX ix_media_files_family ON dbo.media_files(family_id, created_at DESC);

ALTER TABLE dbo.user_profiles
    ADD CONSTRAINT fk_user_profiles_avatar_media
    FOREIGN KEY (avatar_media_id) REFERENCES dbo.media_files(id);
ALTER TABLE dbo.families
    ADD CONSTRAINT fk_families_cover_media
    FOREIGN KEY (cover_media_id) REFERENCES dbo.media_files(id);

-- --------------------------------------------------------------------------
-- 6. GENEALOGY
-- --------------------------------------------------------------------------
CREATE TABLE dbo.persons (
    id                  UNIQUEIDENTIFIER PRIMARY KEY DEFAULT NEWSEQUENTIALID(),
    family_id           UNIQUEIDENTIFIER NOT NULL REFERENCES dbo.families(id),
    full_name           NVARCHAR(180) NOT NULL,
    alternative_names   NVARCHAR(MAX),
    gender              NVARCHAR(12) NOT NULL DEFAULT 'UNKNOWN' CHECK (gender IN ('UNKNOWN', 'MALE', 'FEMALE', 'OTHER')),
    generation_number   SMALLINT,
    occupation          NVARCHAR(160),
    biography           NVARCHAR(MAX),
    memorial_note       NVARCHAR(MAX),
    visibility          NVARCHAR(12) NOT NULL DEFAULT 'FAMILY' CHECK (visibility IN ('FAMILY', 'PRIVATE')),
    is_living           BIT NOT NULL DEFAULT 0,
    is_root_ancestor    BIT NOT NULL DEFAULT 0,
    linked_user_id      UNIQUEIDENTIFIER REFERENCES dbo.app_users(id),
    created_by_user_id  UNIQUEIDENTIFIER REFERENCES dbo.app_users(id),
    updated_by_user_id  UNIQUEIDENTIFIER REFERENCES dbo.app_users(id),
    created_at          DATETIMEOFFSET(3) NOT NULL DEFAULT TODATETIMEOFFSET(SYSUTCDATETIME(), '+00:00'),
    updated_at          DATETIMEOFFSET(3) NOT NULL DEFAULT TODATETIMEOFFSET(SYSUTCDATETIME(), '+00:00'),
    deleted_at          DATETIMEOFFSET(3),
    CONSTRAINT ux_person_id_family UNIQUE (id, family_id),
    CONSTRAINT ck_person_generation CHECK (generation_number IS NULL OR generation_number > 0)
);
CREATE INDEX ix_persons_family_name ON dbo.persons(family_id, full_name) WHERE deleted_at IS NULL;
CREATE INDEX ix_persons_family_generation ON dbo.persons(family_id, generation_number) WHERE deleted_at IS NULL;
CREATE INDEX ix_persons_linked_user ON dbo.persons(linked_user_id) WHERE linked_user_id IS NOT NULL;
CREATE UNIQUE INDEX ux_person_one_root_ancestor_per_family ON dbo.persons(family_id)
    WHERE is_root_ancestor = 1 AND deleted_at IS NULL;

CREATE TABLE dbo.person_dates (
    id                  UNIQUEIDENTIFIER PRIMARY KEY DEFAULT NEWSEQUENTIALID(),
    family_id           UNIQUEIDENTIFIER NOT NULL,
    person_id           UNIQUEIDENTIFIER NOT NULL,
    date_kind           NVARCHAR(12) NOT NULL CHECK (date_kind IN ('BIRTH', 'DEATH', 'MARRIAGE', 'OTHER')),
    calendar            NVARCHAR(12) NOT NULL CHECK (calendar IN ('SOLAR', 'LUNAR')),
    date_precision      NVARCHAR(12) NOT NULL DEFAULT 'DAY' CHECK (date_precision IN ('YEAR', 'MONTH', 'DAY')),
    solar_year          SMALLINT,
    solar_month         SMALLINT,
    solar_day           SMALLINT,
    lunar_year          SMALLINT,
    lunar_month         SMALLINT,
    lunar_day           SMALLINT,
    lunar_is_leap_month BIT NOT NULL DEFAULT 0,
    is_approximate      BIT NOT NULL DEFAULT 0,
    notes               NVARCHAR(500),
    created_at          DATETIMEOFFSET(3) NOT NULL DEFAULT TODATETIMEOFFSET(SYSUTCDATETIME(), '+00:00'),
    CONSTRAINT fk_person_dates_person_family FOREIGN KEY (person_id, family_id)
        REFERENCES dbo.persons(id, family_id),
    CONSTRAINT ck_person_dates_calendar CHECK (
        (calendar = 'SOLAR' AND solar_year IS NOT NULL AND solar_year BETWEEN 1 AND 9999
            AND lunar_year IS NULL AND lunar_month IS NULL AND lunar_day IS NULL AND lunar_is_leap_month = 0
            AND ((date_precision = 'YEAR' AND solar_month IS NULL AND solar_day IS NULL)
                OR (date_precision = 'MONTH' AND solar_month IS NOT NULL AND solar_month BETWEEN 1 AND 12 AND solar_day IS NULL)
                OR (date_precision = 'DAY' AND solar_month IS NOT NULL AND solar_month BETWEEN 1 AND 12
                    AND solar_day IS NOT NULL AND solar_day BETWEEN 1 AND 31)))
        OR
        (calendar = 'LUNAR' AND solar_year IS NULL AND solar_month IS NULL AND solar_day IS NULL
            AND ((date_precision = 'YEAR' AND lunar_year IS NOT NULL AND lunar_month IS NULL AND lunar_day IS NULL)
                OR (date_precision = 'MONTH' AND lunar_month IS NOT NULL AND lunar_month BETWEEN 1 AND 12 AND lunar_day IS NULL)
                OR (date_precision = 'DAY' AND lunar_month IS NOT NULL AND lunar_month BETWEEN 1 AND 12
                    AND lunar_day IS NOT NULL AND lunar_day BETWEEN 1 AND 30)))
    ),
    CONSTRAINT ck_person_dates_lunar_year CHECK (lunar_year IS NULL OR lunar_year BETWEEN 1 AND 9999),
    CONSTRAINT ck_person_dates_solar_valid_day CHECK (
        calendar <> 'SOLAR' OR date_precision <> 'DAY'
        OR TRY_CONVERT(date, CONCAT(solar_year, RIGHT('0' + CONVERT(varchar(2), solar_month), 2), RIGHT('0' + CONVERT(varchar(2), solar_day), 2)), 112) IS NOT NULL
    )
);
CREATE INDEX ix_person_dates_person ON dbo.person_dates(family_id, person_id, date_kind);
CREATE INDEX ix_person_dates_lunar_lookup ON dbo.person_dates(lunar_month, lunar_day) WHERE calendar = 'LUNAR';

CREATE TABLE dbo.person_relationships (
    id                  UNIQUEIDENTIFIER PRIMARY KEY DEFAULT NEWSEQUENTIALID(),
    family_id           UNIQUEIDENTIFIER NOT NULL,
    from_person_id      UNIQUEIDENTIFIER NOT NULL,
    to_person_id        UNIQUEIDENTIFIER NOT NULL,
    relationship_type   NVARCHAR(18) NOT NULL CHECK (relationship_type IN ('PARENT_OF', 'ADOPTIVE_PARENT_OF', 'STEP_PARENT_OF', 'SPOUSE_OF', 'SIBLING_OF', 'GUARDIAN_OF')),
    notes               NVARCHAR(500),
    created_by_user_id  UNIQUEIDENTIFIER REFERENCES dbo.app_users(id),
    created_at          DATETIMEOFFSET(3) NOT NULL DEFAULT TODATETIMEOFFSET(SYSUTCDATETIME(), '+00:00'),
    CONSTRAINT fk_relationship_from_family FOREIGN KEY (from_person_id, family_id)
        REFERENCES dbo.persons(id, family_id),
    CONSTRAINT fk_relationship_to_family FOREIGN KEY (to_person_id, family_id)
        REFERENCES dbo.persons(id, family_id),
    CONSTRAINT ck_relationship_not_self CHECK (from_person_id <> to_person_id),
    CONSTRAINT ux_person_relationship UNIQUE (family_id, from_person_id, to_person_id, relationship_type)
);
CREATE INDEX ix_person_relationships_from ON dbo.person_relationships(family_id, from_person_id);
CREATE INDEX ix_person_relationships_to ON dbo.person_relationships(family_id, to_person_id);

CREATE TABLE dbo.person_media (
    id                  UNIQUEIDENTIFIER PRIMARY KEY DEFAULT NEWSEQUENTIALID(),
    family_id           UNIQUEIDENTIFIER NOT NULL,
    person_id           UNIQUEIDENTIFIER NOT NULL,
    media_file_id       UNIQUEIDENTIFIER NOT NULL,
    caption             NVARCHAR(300),
    sort_order          INTEGER NOT NULL DEFAULT 0,
    created_at          DATETIMEOFFSET(3) NOT NULL DEFAULT TODATETIMEOFFSET(SYSUTCDATETIME(), '+00:00'),
    CONSTRAINT fk_person_media_person_family FOREIGN KEY (person_id, family_id)
        REFERENCES dbo.persons(id, family_id),
    CONSTRAINT fk_person_media_file_family FOREIGN KEY (media_file_id, family_id)
        REFERENCES dbo.media_files(id, family_id),
    CONSTRAINT ux_person_media UNIQUE (person_id, media_file_id)
);
CREATE INDEX ix_person_media_person_order ON dbo.person_media(family_id, person_id, sort_order);

-- --------------------------------------------------------------------------
-- 7. CALENDAR, CEREMONIES AND REMINDERS
-- --------------------------------------------------------------------------
CREATE TABLE dbo.event_types (
    id                  SMALLINT IDENTITY(1,1) PRIMARY KEY,
    code                NVARCHAR(50) NOT NULL UNIQUE,
    name                NVARCHAR(120) NOT NULL,
    description         NVARCHAR(300),
    is_system           BIT NOT NULL DEFAULT 1,
    is_active           BIT NOT NULL DEFAULT 1
);

CREATE TABLE dbo.family_events (
    id                  UNIQUEIDENTIFIER PRIMARY KEY DEFAULT NEWSEQUENTIALID(),
    family_id           UNIQUEIDENTIFIER NOT NULL REFERENCES dbo.families(id),
    event_type_id       SMALLINT REFERENCES dbo.event_types(id),
    person_id           UNIQUEIDENTIFIER,
    title               NVARCHAR(180) NOT NULL,
    description         NVARCHAR(MAX),
    calendar            NVARCHAR(12) NOT NULL CHECK (calendar IN ('SOLAR', 'LUNAR')),
    recurrence          NVARCHAR(12) NOT NULL DEFAULT 'NONE' CHECK (recurrence IN ('NONE', 'YEARLY')),
    solar_date          DATE,
    lunar_year          SMALLINT,
    lunar_month         SMALLINT,
    lunar_day           SMALLINT,
    lunar_is_leap_month BIT NOT NULL DEFAULT 0,
    start_time          TIME,
    end_time            TIME,
    timezone            NVARCHAR(80) NOT NULL DEFAULT 'Asia/Ho_Chi_Minh',
    location            NVARCHAR(300),
    status              NVARCHAR(12) NOT NULL DEFAULT 'SCHEDULED' CHECK (status IN ('SCHEDULED', 'CANCELLED', 'COMPLETED')),
    is_all_day          BIT NOT NULL DEFAULT 1,
    created_by_user_id  UNIQUEIDENTIFIER NOT NULL REFERENCES dbo.app_users(id),
    updated_by_user_id  UNIQUEIDENTIFIER REFERENCES dbo.app_users(id),
    created_at          DATETIMEOFFSET(3) NOT NULL DEFAULT TODATETIMEOFFSET(SYSUTCDATETIME(), '+00:00'),
    updated_at          DATETIMEOFFSET(3) NOT NULL DEFAULT TODATETIMEOFFSET(SYSUTCDATETIME(), '+00:00'),
    deleted_at          DATETIMEOFFSET(3),
    CONSTRAINT ux_family_event_id_family UNIQUE (id, family_id),
    CONSTRAINT fk_family_event_person_family FOREIGN KEY (person_id, family_id)
        REFERENCES dbo.persons(id, family_id),
    CONSTRAINT ck_family_event_date CHECK (
        (calendar = 'SOLAR' AND solar_date IS NOT NULL AND lunar_year IS NULL AND lunar_month IS NULL AND lunar_day IS NULL AND lunar_is_leap_month = 0)
        OR
        (calendar = 'LUNAR' AND solar_date IS NULL AND lunar_month IS NOT NULL AND lunar_month BETWEEN 1 AND 12
            AND lunar_day IS NOT NULL AND lunar_day BETWEEN 1 AND 30
            AND ((recurrence = 'NONE' AND lunar_year IS NOT NULL) OR (recurrence = 'YEARLY' AND (lunar_year IS NULL OR lunar_year BETWEEN 1 AND 9999))))
    ),
    CONSTRAINT ck_family_event_time CHECK (end_time IS NULL OR start_time IS NULL OR end_time >= start_time),
    CONSTRAINT ck_family_event_lunar_year CHECK (lunar_year IS NULL OR lunar_year BETWEEN 1 AND 9999)
);
CREATE INDEX ix_family_events_family_solar_date ON dbo.family_events(family_id, solar_date) WHERE deleted_at IS NULL AND calendar = 'SOLAR';
CREATE INDEX ix_family_events_family_lunar_date ON dbo.family_events(family_id, lunar_month, lunar_day) WHERE deleted_at IS NULL AND calendar = 'LUNAR';
CREATE INDEX ix_family_events_person ON dbo.family_events(family_id, person_id) WHERE person_id IS NOT NULL;
CREATE INDEX ix_family_events_status ON dbo.family_events(family_id, status, created_at DESC);

CREATE TABLE dbo.event_reminders (
    id                  UNIQUEIDENTIFIER PRIMARY KEY DEFAULT NEWSEQUENTIALID(),
    family_id           UNIQUEIDENTIFIER NOT NULL,
    event_id            UNIQUEIDENTIFIER NOT NULL,
    target              NVARCHAR(18) NOT NULL DEFAULT 'ALL_ACTIVE_MEMBERS' CHECK (target IN ('ALL_ACTIVE_MEMBERS', 'SELECTED_MEMBER')),
    recipient_user_id   UNIQUEIDENTIFIER,
    minutes_before      INTEGER NOT NULL DEFAULT 1440,
    channel             NVARCHAR(12) NOT NULL DEFAULT 'PUSH' CHECK (channel IN ('PUSH', 'EMAIL', 'IN_APP')),
    is_enabled          BIT NOT NULL DEFAULT 1,
    created_by_user_id  UNIQUEIDENTIFIER REFERENCES dbo.app_users(id),
    created_at          DATETIMEOFFSET(3) NOT NULL DEFAULT TODATETIMEOFFSET(SYSUTCDATETIME(), '+00:00'),
    CONSTRAINT fk_event_reminder_event_family FOREIGN KEY (event_id, family_id)
        REFERENCES dbo.family_events(id, family_id),
    CONSTRAINT fk_event_reminder_member FOREIGN KEY (family_id, recipient_user_id)
        REFERENCES dbo.family_members(family_id, user_id),
    CONSTRAINT ck_event_reminder_target CHECK (
        (target = 'ALL_ACTIVE_MEMBERS' AND recipient_user_id IS NULL)
        OR (target = 'SELECTED_MEMBER' AND recipient_user_id IS NOT NULL)
    ),
    CONSTRAINT ck_event_reminder_minutes CHECK (minutes_before BETWEEN 0 AND 525600)
);
CREATE UNIQUE INDEX ux_event_reminder_all ON dbo.event_reminders(event_id, minutes_before, channel)
    WHERE target = 'ALL_ACTIVE_MEMBERS';
CREATE UNIQUE INDEX ux_event_reminder_selected ON dbo.event_reminders(event_id, recipient_user_id, minutes_before, channel)
    WHERE target = 'SELECTED_MEMBER';
CREATE INDEX ix_event_reminders_enabled ON dbo.event_reminders(is_enabled, event_id);

-- --------------------------------------------------------------------------
-- 8. CEREMONY PREPARATION CHECKLISTS
-- --------------------------------------------------------------------------
CREATE TABLE dbo.checklist_templates (
    id                  UNIQUEIDENTIFIER PRIMARY KEY DEFAULT NEWSEQUENTIALID(),
    family_id           UNIQUEIDENTIFIER REFERENCES dbo.families(id),
    event_type_id       SMALLINT REFERENCES dbo.event_types(id),
    name                NVARCHAR(180) NOT NULL,
    description         NVARCHAR(700),
    is_system           BIT NOT NULL DEFAULT 0,
    is_active           BIT NOT NULL DEFAULT 1,
    created_by_user_id  UNIQUEIDENTIFIER REFERENCES dbo.app_users(id),
    created_at          DATETIMEOFFSET(3) NOT NULL DEFAULT TODATETIMEOFFSET(SYSUTCDATETIME(), '+00:00'),
    updated_at          DATETIMEOFFSET(3) NOT NULL DEFAULT TODATETIMEOFFSET(SYSUTCDATETIME(), '+00:00'),
    CONSTRAINT ck_checklist_template_scope CHECK (is_system = 1 OR family_id IS NOT NULL)
);
CREATE INDEX ix_checklist_templates_type ON dbo.checklist_templates(event_type_id, is_active);
CREATE INDEX ix_checklist_templates_family ON dbo.checklist_templates(family_id, is_active);

CREATE TABLE dbo.checklist_template_items (
    id                  UNIQUEIDENTIFIER PRIMARY KEY DEFAULT NEWSEQUENTIALID(),
    template_id         UNIQUEIDENTIFIER NOT NULL REFERENCES dbo.checklist_templates(id),
    title               NVARCHAR(180) NOT NULL,
    description         NVARCHAR(700),
    sort_order          INTEGER NOT NULL DEFAULT 0,
    is_required         BIT NOT NULL DEFAULT 0,
    suggested_quantity  NUMERIC(10,2),
    quantity_unit       NVARCHAR(40),
    created_at          DATETIMEOFFSET(3) NOT NULL DEFAULT TODATETIMEOFFSET(SYSUTCDATETIME(), '+00:00')
);
CREATE INDEX ix_checklist_template_items_order ON dbo.checklist_template_items(template_id, sort_order);

CREATE TABLE dbo.event_checklists (
    id                  UNIQUEIDENTIFIER PRIMARY KEY DEFAULT NEWSEQUENTIALID(),
    family_id           UNIQUEIDENTIFIER NOT NULL,
    event_id            UNIQUEIDENTIFIER NOT NULL,
    template_id         UNIQUEIDENTIFIER REFERENCES dbo.checklist_templates(id),
    title               NVARCHAR(180) NOT NULL,
    created_by_user_id  UNIQUEIDENTIFIER NOT NULL REFERENCES dbo.app_users(id),
    created_at          DATETIMEOFFSET(3) NOT NULL DEFAULT TODATETIMEOFFSET(SYSUTCDATETIME(), '+00:00'),
    updated_at          DATETIMEOFFSET(3) NOT NULL DEFAULT TODATETIMEOFFSET(SYSUTCDATETIME(), '+00:00'),
    CONSTRAINT ux_event_checklist_event UNIQUE (event_id),
    CONSTRAINT ux_event_checklist_id_family UNIQUE (family_id, id),
    CONSTRAINT fk_event_checklist_event_family FOREIGN KEY (event_id, family_id)
        REFERENCES dbo.family_events(id, family_id)
);

CREATE TABLE dbo.event_checklist_items (
    id                  UNIQUEIDENTIFIER PRIMARY KEY DEFAULT NEWSEQUENTIALID(),
    family_id           UNIQUEIDENTIFIER NOT NULL,
    checklist_id        UNIQUEIDENTIFIER NOT NULL REFERENCES dbo.event_checklists(id),
    source_template_item_id UNIQUEIDENTIFIER REFERENCES dbo.checklist_template_items(id),
    title               NVARCHAR(180) NOT NULL,
    description         NVARCHAR(700),
    sort_order          INTEGER NOT NULL DEFAULT 0,
    status              NVARCHAR(12) NOT NULL DEFAULT 'TODO' CHECK (status IN ('TODO', 'IN_PROGRESS', 'DONE', 'SKIPPED')),
    is_required         BIT NOT NULL DEFAULT 0,
    assigned_to_user_id UNIQUEIDENTIFIER,
    completed_by_user_id UNIQUEIDENTIFIER,
    due_at              DATETIMEOFFSET(3),
    completed_at        DATETIMEOFFSET(3),
    created_at          DATETIMEOFFSET(3) NOT NULL DEFAULT TODATETIMEOFFSET(SYSUTCDATETIME(), '+00:00'),
    updated_at          DATETIMEOFFSET(3) NOT NULL DEFAULT TODATETIMEOFFSET(SYSUTCDATETIME(), '+00:00'),
    CONSTRAINT fk_event_checklist_item_family FOREIGN KEY (family_id, checklist_id)
        REFERENCES dbo.event_checklists(family_id, id),
    CONSTRAINT fk_checklist_assignee_member FOREIGN KEY (family_id, assigned_to_user_id)
        REFERENCES dbo.family_members(family_id, user_id),
    CONSTRAINT fk_checklist_completer_member FOREIGN KEY (family_id, completed_by_user_id)
        REFERENCES dbo.family_members(family_id, user_id),
    CONSTRAINT ck_checklist_item_completed CHECK (status <> 'DONE' OR completed_at IS NOT NULL)
);
CREATE INDEX ix_event_checklist_items_list_order ON dbo.event_checklist_items(checklist_id, sort_order);
CREATE INDEX ix_event_checklist_items_assignee ON dbo.event_checklist_items(family_id, assigned_to_user_id, status)
    WHERE assigned_to_user_id IS NOT NULL;

-- --------------------------------------------------------------------------
-- 9. CULTURAL CONTENT / KNOWLEDGE BASE
-- --------------------------------------------------------------------------
CREATE TABLE dbo.content_categories (
    id                  UNIQUEIDENTIFIER PRIMARY KEY DEFAULT NEWSEQUENTIALID(),
    parent_id           UNIQUEIDENTIFIER REFERENCES dbo.content_categories(id),
    name                NVARCHAR(140) NOT NULL,
    slug                NVARCHAR(160) NOT NULL UNIQUE,
    description         NVARCHAR(500),
    sort_order          INTEGER NOT NULL DEFAULT 0,
    is_active           BIT NOT NULL DEFAULT 1,
    created_at          DATETIMEOFFSET(3) NOT NULL DEFAULT TODATETIMEOFFSET(SYSUTCDATETIME(), '+00:00')
);

CREATE TABLE dbo.cultural_contents (
    id                  UNIQUEIDENTIFIER PRIMARY KEY DEFAULT NEWSEQUENTIALID(),
    category_id         UNIQUEIDENTIFIER REFERENCES dbo.content_categories(id),
    title               NVARCHAR(240) NOT NULL,
    slug                NVARCHAR(260) NOT NULL UNIQUE,
    summary             NVARCHAR(1000),
    body_markdown       NVARCHAR(MAX) NOT NULL,
    content_type        NVARCHAR(12) NOT NULL DEFAULT 'ARTICLE' CHECK (content_type IN ('ARTICLE', 'RITUAL_GUIDE', 'PRAYER_GUIDE', 'FAQ', 'VIDEO_GUIDE')),
    status              NVARCHAR(12) NOT NULL DEFAULT 'DRAFT' CHECK (status IN ('DRAFT', 'IN_REVIEW', 'PUBLISHED', 'REJECTED', 'ARCHIVED')),
    language_code       NVARCHAR(10) NOT NULL DEFAULT 'vi',
    region_code         NVARCHAR(30),
    version_number      INTEGER NOT NULL DEFAULT 1,
    is_ai_approved      BIT NOT NULL DEFAULT 0,
    created_by_user_id  UNIQUEIDENTIFIER REFERENCES dbo.app_users(id),
    reviewed_by_user_id UNIQUEIDENTIFIER REFERENCES dbo.app_users(id),
    published_at        DATETIMEOFFSET(3),
    created_at          DATETIMEOFFSET(3) NOT NULL DEFAULT TODATETIMEOFFSET(SYSUTCDATETIME(), '+00:00'),
    updated_at          DATETIMEOFFSET(3) NOT NULL DEFAULT TODATETIMEOFFSET(SYSUTCDATETIME(), '+00:00'),
    archived_at         DATETIMEOFFSET(3),
    CONSTRAINT ck_cultural_content_version CHECK (version_number > 0),
    CONSTRAINT ck_cultural_content_published CHECK (status <> 'PUBLISHED' OR published_at IS NOT NULL)
);
CREATE INDEX ix_cultural_contents_status_category ON dbo.cultural_contents(status, category_id, published_at DESC);
CREATE INDEX ix_cultural_contents_region ON dbo.cultural_contents(region_code, language_code) WHERE status = 'PUBLISHED';
CREATE INDEX ix_cultural_contents_search ON dbo.cultural_contents(status, language_code, category_id, published_at DESC);

CREATE TABLE dbo.content_sources (
    id                  UNIQUEIDENTIFIER PRIMARY KEY DEFAULT NEWSEQUENTIALID(),
    content_id          UNIQUEIDENTIFIER NOT NULL REFERENCES dbo.cultural_contents(id),
    source_title        NVARCHAR(300) NOT NULL,
    source_url          NVARCHAR(MAX),
    author_or_org       NVARCHAR(200),
    accessed_at         DATE,
    notes               NVARCHAR(700),
    created_at          DATETIMEOFFSET(3) NOT NULL DEFAULT TODATETIMEOFFSET(SYSUTCDATETIME(), '+00:00')
);
CREATE INDEX ix_content_sources_content ON dbo.content_sources(content_id);

CREATE TABLE dbo.content_tags (
    id                  UNIQUEIDENTIFIER PRIMARY KEY DEFAULT NEWSEQUENTIALID(),
    name                NVARCHAR(80) NOT NULL UNIQUE,
    slug                NVARCHAR(100) NOT NULL UNIQUE
);

CREATE TABLE dbo.content_tag_map (
    content_id          UNIQUEIDENTIFIER NOT NULL REFERENCES dbo.cultural_contents(id),
    tag_id              UNIQUEIDENTIFIER NOT NULL REFERENCES dbo.content_tags(id),
    PRIMARY KEY (content_id, tag_id)
);
CREATE INDEX ix_content_tag_map_tag ON dbo.content_tag_map(tag_id);

CREATE TABLE dbo.content_bookmarks (
    user_id             UNIQUEIDENTIFIER NOT NULL REFERENCES dbo.app_users(id),
    content_id          UNIQUEIDENTIFIER NOT NULL REFERENCES dbo.cultural_contents(id),
    created_at          DATETIMEOFFSET(3) NOT NULL DEFAULT TODATETIMEOFFSET(SYSUTCDATETIME(), '+00:00'),
    PRIMARY KEY (user_id, content_id)
);
CREATE INDEX ix_content_bookmarks_user_date ON dbo.content_bookmarks(user_id, created_at DESC);

CREATE TABLE dbo.content_feedback (
    id                  UNIQUEIDENTIFIER PRIMARY KEY DEFAULT NEWSEQUENTIALID(),
    content_id          UNIQUEIDENTIFIER NOT NULL REFERENCES dbo.cultural_contents(id),
    user_id             UNIQUEIDENTIFIER REFERENCES dbo.app_users(id),
    rating              SMALLINT,
    comment             NVARCHAR(1500),
    is_helpful          BIT,
    created_at          DATETIMEOFFSET(3) NOT NULL DEFAULT TODATETIMEOFFSET(SYSUTCDATETIME(), '+00:00'),
    CONSTRAINT ck_content_feedback_rating CHECK (rating IS NULL OR rating BETWEEN 1 AND 5),
    CONSTRAINT ux_content_feedback_user UNIQUE (content_id, user_id)
);
CREATE INDEX ix_content_feedback_content ON dbo.content_feedback(content_id, created_at DESC);

-- --------------------------------------------------------------------------
-- 10. PUSH DEVICES AND IN-APP NOTIFICATIONS
-- --------------------------------------------------------------------------
CREATE TABLE dbo.notification_devices (
    id                  UNIQUEIDENTIFIER PRIMARY KEY DEFAULT NEWSEQUENTIALID(),
    user_id             UNIQUEIDENTIFIER NOT NULL REFERENCES dbo.app_users(id),
    platform            NVARCHAR(12) NOT NULL DEFAULT 'ANDROID' CHECK (platform IN ('ANDROID', 'IOS', 'WEB')),
    device_identifier   NVARCHAR(180),
    push_token_encrypted NVARCHAR(MAX) NOT NULL,
    push_token_hash     CHAR(64) NOT NULL UNIQUE,
    device_name         NVARCHAR(160),
    app_version         NVARCHAR(40),
    is_active           BIT NOT NULL DEFAULT 1,
    created_at          DATETIMEOFFSET(3) NOT NULL DEFAULT TODATETIMEOFFSET(SYSUTCDATETIME(), '+00:00'),
    updated_at          DATETIMEOFFSET(3) NOT NULL DEFAULT TODATETIMEOFFSET(SYSUTCDATETIME(), '+00:00'),
    last_seen_at        DATETIMEOFFSET(3)
);
CREATE INDEX ix_notification_devices_user_active ON dbo.notification_devices(user_id, is_active);

CREATE TABLE dbo.notification_preferences (
    user_id             UNIQUEIDENTIFIER NOT NULL REFERENCES dbo.app_users(id),
    notification_type   NVARCHAR(18) NOT NULL CHECK (notification_type IN ('EVENT_REMINDER', 'FAMILY_INVITATION', 'CHECKLIST_ASSIGNED', 'CHECKLIST_DUE', 'SUBSCRIPTION', 'AI_CREDIT', 'SYSTEM')),
    channel             NVARCHAR(12) NOT NULL CHECK (channel IN ('PUSH', 'EMAIL', 'IN_APP')),
    is_enabled          BIT NOT NULL DEFAULT 1,
    quiet_hours_start   TIME,
    quiet_hours_end     TIME,
    updated_at          DATETIMEOFFSET(3) NOT NULL DEFAULT TODATETIMEOFFSET(SYSUTCDATETIME(), '+00:00'),
    PRIMARY KEY (user_id, notification_type, channel),
    CONSTRAINT ck_notification_quiet_hours CHECK (
        (quiet_hours_start IS NULL AND quiet_hours_end IS NULL)
        OR (quiet_hours_start IS NOT NULL AND quiet_hours_end IS NOT NULL)
    )
);

CREATE TABLE dbo.notifications (
    id                  UNIQUEIDENTIFIER PRIMARY KEY DEFAULT NEWSEQUENTIALID(),
    user_id             UNIQUEIDENTIFIER NOT NULL REFERENCES dbo.app_users(id),
    family_id           UNIQUEIDENTIFIER REFERENCES dbo.families(id),
    event_id            UNIQUEIDENTIFIER REFERENCES dbo.family_events(id),
    notification_type   NVARCHAR(18) NOT NULL CHECK (notification_type IN ('EVENT_REMINDER', 'FAMILY_INVITATION', 'CHECKLIST_ASSIGNED', 'CHECKLIST_DUE', 'SUBSCRIPTION', 'AI_CREDIT', 'SYSTEM')),
    channel             NVARCHAR(12) NOT NULL DEFAULT 'IN_APP' CHECK (channel IN ('PUSH', 'EMAIL', 'IN_APP')),
    title               NVARCHAR(180) NOT NULL,
    body                NVARCHAR(1200) NOT NULL,
    payload             NVARCHAR(MAX) NOT NULL DEFAULT N'{}' CHECK (ISJSON(payload) = 1),
    status              NVARCHAR(12) NOT NULL DEFAULT 'PENDING' CHECK (status IN ('PENDING', 'SENT', 'FAILED', 'READ', 'CANCELLED')),
    scheduled_at        DATETIMEOFFSET(3),
    sent_at             DATETIMEOFFSET(3),
    read_at             DATETIMEOFFSET(3),
    failure_code        NVARCHAR(100),
    idempotency_key     NVARCHAR(180) UNIQUE,
    created_at          DATETIMEOFFSET(3) NOT NULL DEFAULT TODATETIMEOFFSET(SYSUTCDATETIME(), '+00:00')
);
CREATE INDEX ix_notifications_user_unread ON dbo.notifications(user_id, created_at DESC)
    WHERE read_at IS NULL AND status <> 'CANCELLED';
CREATE INDEX ix_notifications_pending_schedule ON dbo.notifications(scheduled_at)
    WHERE status = 'PENDING';

-- --------------------------------------------------------------------------
-- 11. AI ASSISTANT, USAGE METERING AND CREDIT LEDGER
-- --------------------------------------------------------------------------
CREATE TABLE dbo.ai_conversations (
    id                  UNIQUEIDENTIFIER PRIMARY KEY DEFAULT NEWSEQUENTIALID(),
    user_id             UNIQUEIDENTIFIER NOT NULL REFERENCES dbo.app_users(id),
    family_id           UNIQUEIDENTIFIER REFERENCES dbo.families(id),
    title               NVARCHAR(180),
    context_type        NVARCHAR(40) NOT NULL DEFAULT 'GENERAL',
    is_archived         BIT NOT NULL DEFAULT 0,
    created_at          DATETIMEOFFSET(3) NOT NULL DEFAULT TODATETIMEOFFSET(SYSUTCDATETIME(), '+00:00'),
    updated_at          DATETIMEOFFSET(3) NOT NULL DEFAULT TODATETIMEOFFSET(SYSUTCDATETIME(), '+00:00'),
    deleted_at          DATETIMEOFFSET(3)
);
CREATE INDEX ix_ai_conversations_user_recent ON dbo.ai_conversations(user_id, updated_at DESC)
    WHERE deleted_at IS NULL;
CREATE INDEX ix_ai_conversations_family ON dbo.ai_conversations(family_id, updated_at DESC)
    WHERE family_id IS NOT NULL;

CREATE TABLE dbo.ai_messages (
    id                  UNIQUEIDENTIFIER PRIMARY KEY DEFAULT NEWSEQUENTIALID(),
    conversation_id     UNIQUEIDENTIFIER NOT NULL REFERENCES dbo.ai_conversations(id),
    role                NVARCHAR(12) NOT NULL CHECK (role IN ('USER', 'ASSISTANT', 'SYSTEM', 'TOOL')),
    content             NVARCHAR(MAX) NOT NULL,
    status              NVARCHAR(12) NOT NULL DEFAULT 'COMPLETED' CHECK (status IN ('PENDING', 'COMPLETED', 'FAILED', 'FILTERED')),
    sources             NVARCHAR(MAX) NOT NULL DEFAULT N'[]' CHECK (ISJSON(sources) = 1),
    message_metadata    NVARCHAR(MAX) NOT NULL DEFAULT N'{}' CHECK (ISJSON(message_metadata) = 1),
    input_tokens        INTEGER,
    output_tokens       INTEGER,
    created_at          DATETIMEOFFSET(3) NOT NULL DEFAULT TODATETIMEOFFSET(SYSUTCDATETIME(), '+00:00'),
    CONSTRAINT ck_ai_message_tokens CHECK (
        (input_tokens IS NULL OR input_tokens >= 0) AND (output_tokens IS NULL OR output_tokens >= 0)
    )
);
CREATE INDEX ix_ai_messages_conversation_time ON dbo.ai_messages(conversation_id, created_at);

CREATE TABLE dbo.ai_credit_wallets (
    id                  UNIQUEIDENTIFIER PRIMARY KEY DEFAULT NEWSEQUENTIALID(),
    user_id             UNIQUEIDENTIFIER NOT NULL UNIQUE REFERENCES dbo.app_users(id),
    balance             BIGINT NOT NULL DEFAULT 0,
    updated_at          DATETIMEOFFSET(3) NOT NULL DEFAULT TODATETIMEOFFSET(SYSUTCDATETIME(), '+00:00'),
    CONSTRAINT ck_ai_wallet_balance CHECK (balance >= 0)
);

CREATE TABLE dbo.ai_credit_transactions (
    id                  UNIQUEIDENTIFIER PRIMARY KEY DEFAULT NEWSEQUENTIALID(),
    wallet_id           UNIQUEIDENTIFIER NOT NULL REFERENCES dbo.ai_credit_wallets(id),
    transaction_type    NVARCHAR(18) NOT NULL CHECK (transaction_type IN ('PURCHASE', 'SUBSCRIPTION_GRANT', 'PROMOTION', 'CONSUMPTION', 'REFUND', 'EXPIRATION', 'ADJUSTMENT')),
    credit_delta        BIGINT NOT NULL,
    balance_after       BIGINT NOT NULL,
    reference_type      NVARCHAR(50),
    reference_id        UNIQUEIDENTIFIER,
    idempotency_key     NVARCHAR(180) UNIQUE,
    description         NVARCHAR(500),
    created_at          DATETIMEOFFSET(3) NOT NULL DEFAULT TODATETIMEOFFSET(SYSUTCDATETIME(), '+00:00'),
    CONSTRAINT ck_ai_credit_delta CHECK (credit_delta <> 0),
    CONSTRAINT ck_ai_credit_balance CHECK (balance_after >= 0),
    CONSTRAINT ck_ai_credit_sign CHECK (
        (transaction_type IN ('PURCHASE', 'SUBSCRIPTION_GRANT', 'PROMOTION', 'REFUND') AND credit_delta > 0)
        OR (transaction_type IN ('CONSUMPTION', 'EXPIRATION') AND credit_delta < 0)
        OR transaction_type = 'ADJUSTMENT'
    )
);
CREATE INDEX ix_ai_credit_transactions_wallet_date ON dbo.ai_credit_transactions(wallet_id, created_at DESC);

CREATE TABLE dbo.ai_usage_logs (
    id                  UNIQUEIDENTIFIER PRIMARY KEY DEFAULT NEWSEQUENTIALID(),
    user_id             UNIQUEIDENTIFIER NOT NULL REFERENCES dbo.app_users(id),
    conversation_id     UNIQUEIDENTIFIER REFERENCES dbo.ai_conversations(id),
    user_message_id     UNIQUEIDENTIFIER REFERENCES dbo.ai_messages(id),
    assistant_message_id UNIQUEIDENTIFIER REFERENCES dbo.ai_messages(id),
    provider            NVARCHAR(80) NOT NULL,
    model_name          NVARCHAR(120) NOT NULL,
    status              NVARCHAR(12) NOT NULL CHECK (status IN ('SUCCEEDED', 'FAILED', 'CANCELLED')),
    input_tokens        INTEGER NOT NULL DEFAULT 0,
    output_tokens       INTEGER NOT NULL DEFAULT 0,
    credits_charged     BIGINT NOT NULL DEFAULT 0,
    estimated_cost_microusd BIGINT,
    latency_ms          INTEGER,
    failure_code        NVARCHAR(120),
    created_at          DATETIMEOFFSET(3) NOT NULL DEFAULT TODATETIMEOFFSET(SYSUTCDATETIME(), '+00:00'),
    CONSTRAINT ck_ai_usage_counts CHECK (input_tokens >= 0 AND output_tokens >= 0 AND credits_charged >= 0),
    CONSTRAINT ck_ai_usage_latency CHECK (latency_ms IS NULL OR latency_ms >= 0),
    CONSTRAINT ck_ai_usage_cost CHECK (estimated_cost_microusd IS NULL OR estimated_cost_microusd >= 0)
);
CREATE INDEX ix_ai_usage_user_date ON dbo.ai_usage_logs(user_id, created_at DESC);
CREATE INDEX ix_ai_usage_provider_model ON dbo.ai_usage_logs(provider, model_name, created_at DESC);

-- --------------------------------------------------------------------------
-- 12. SUBSCRIPTIONS AND GOOGLE PLAY PURCHASE VERIFICATION
-- --------------------------------------------------------------------------
CREATE TABLE dbo.subscription_plans (
    id                  UNIQUEIDENTIFIER PRIMARY KEY DEFAULT NEWSEQUENTIALID(),
    plan_code           NVARCHAR(80) NOT NULL UNIQUE,
    name                NVARCHAR(160) NOT NULL,
    description         NVARCHAR(700),
    plan_type           NVARCHAR(14) NOT NULL CHECK (plan_type IN ('PREMIUM', 'AI_CREDIT_PACK')),
    billing_period      NVARCHAR(12) NOT NULL CHECK (billing_period IN ('NONE', 'MONTHLY', 'YEARLY', 'ONE_TIME')),
    price_minor_units   BIGINT NOT NULL DEFAULT 0,
    currency            CHAR(3) NOT NULL DEFAULT 'VND',
    duration_days       INTEGER,
    ai_credits          BIGINT NOT NULL DEFAULT 0,
    google_play_product_id NVARCHAR(180),
    features            NVARCHAR(MAX) NOT NULL DEFAULT N'{}' CHECK (ISJSON(features) = 1),
    is_active           BIT NOT NULL DEFAULT 1,
    created_at          DATETIMEOFFSET(3) NOT NULL DEFAULT TODATETIMEOFFSET(SYSUTCDATETIME(), '+00:00'),
    updated_at          DATETIMEOFFSET(3) NOT NULL DEFAULT TODATETIMEOFFSET(SYSUTCDATETIME(), '+00:00'),
    CONSTRAINT ck_subscription_plan_price CHECK (price_minor_units >= 0 AND ai_credits >= 0),
    CONSTRAINT ck_subscription_plan_period CHECK (
        (plan_type = 'PREMIUM' AND billing_period IN ('MONTHLY', 'YEARLY'))
        OR (plan_type = 'AI_CREDIT_PACK' AND billing_period = 'ONE_TIME')
    )
);
CREATE UNIQUE INDEX ux_subscription_google_product ON dbo.subscription_plans(google_play_product_id)
    WHERE google_play_product_id IS NOT NULL;

CREATE TABLE dbo.subscriptions (
    id                  UNIQUEIDENTIFIER PRIMARY KEY DEFAULT NEWSEQUENTIALID(),
    user_id             UNIQUEIDENTIFIER NOT NULL REFERENCES dbo.app_users(id),
    plan_id             UNIQUEIDENTIFIER NOT NULL REFERENCES dbo.subscription_plans(id),
    provider            NVARCHAR(15) NOT NULL DEFAULT 'GOOGLE_PLAY' CHECK (provider IN ('GOOGLE_PLAY', 'APPLE_APP_STORE', 'MANUAL')),
    provider_product_id NVARCHAR(180),
    provider_purchase_token_hash CHAR(64) UNIQUE,
    provider_purchase_token_encrypted NVARCHAR(MAX),
    provider_original_transaction_id NVARCHAR(200),
    status              NVARCHAR(12) NOT NULL DEFAULT 'PENDING' CHECK (status IN ('PENDING', 'TRIALING', 'ACTIVE', 'GRACE_PERIOD', 'PAST_DUE', 'CANCELLED', 'EXPIRED', 'REVOKED')),
    starts_at           DATETIMEOFFSET(3),
    current_period_start DATETIMEOFFSET(3),
    current_period_end  DATETIMEOFFSET(3),
    trial_ends_at       DATETIMEOFFSET(3),
    cancel_at_period_end BIT NOT NULL DEFAULT 0,
    cancelled_at        DATETIMEOFFSET(3),
    ended_at            DATETIMEOFFSET(3),
    last_verified_at    DATETIMEOFFSET(3),
    created_at          DATETIMEOFFSET(3) NOT NULL DEFAULT TODATETIMEOFFSET(SYSUTCDATETIME(), '+00:00'),
    updated_at          DATETIMEOFFSET(3) NOT NULL DEFAULT TODATETIMEOFFSET(SYSUTCDATETIME(), '+00:00'),
    CONSTRAINT ck_subscription_period CHECK (
        current_period_end IS NULL OR current_period_start IS NULL OR current_period_end > current_period_start
    )
);
CREATE INDEX ix_subscriptions_user_status ON dbo.subscriptions(user_id, status, current_period_end DESC);
CREATE UNIQUE INDEX ux_user_one_current_subscription ON dbo.subscriptions(user_id) WHERE status IN ('TRIALING', 'ACTIVE', 'GRACE_PERIOD');
CREATE INDEX ix_subscriptions_expiry ON dbo.subscriptions(current_period_end) WHERE status IN ('ACTIVE', 'TRIALING', 'GRACE_PERIOD');
CREATE INDEX ix_subscriptions_original_tx ON dbo.subscriptions(provider, provider_original_transaction_id)
    WHERE provider_original_transaction_id IS NOT NULL;

CREATE TABLE dbo.store_transactions (
    id                  UNIQUEIDENTIFIER PRIMARY KEY DEFAULT NEWSEQUENTIALID(),
    user_id             UNIQUEIDENTIFIER NOT NULL REFERENCES dbo.app_users(id),
    subscription_id     UNIQUEIDENTIFIER REFERENCES dbo.subscriptions(id),
    provider            NVARCHAR(15) NOT NULL CHECK (provider IN ('GOOGLE_PLAY', 'APPLE_APP_STORE', 'MANUAL')),
    provider_order_id   NVARCHAR(200),
    provider_transaction_id NVARCHAR(220) NOT NULL,
    provider_product_id NVARCHAR(180) NOT NULL,
    purchase_token_hash CHAR(64),
    purchase_token_encrypted NVARCHAR(MAX),
    amount_minor_units  BIGINT NOT NULL DEFAULT 0,
    currency            CHAR(3) NOT NULL DEFAULT 'VND',
    status              NVARCHAR(12) NOT NULL DEFAULT 'PENDING' CHECK (status IN ('PENDING', 'PURCHASED', 'REFUNDED', 'REVOKED', 'FAILED')),
    purchased_at        DATETIMEOFFSET(3),
    expires_at          DATETIMEOFFSET(3),
    verified_at         DATETIMEOFFSET(3),
    sanitized_receipt   NVARCHAR(MAX) NOT NULL DEFAULT N'{}' CHECK (ISJSON(sanitized_receipt) = 1),
    created_at          DATETIMEOFFSET(3) NOT NULL DEFAULT TODATETIMEOFFSET(SYSUTCDATETIME(), '+00:00'),
    CONSTRAINT ux_store_provider_transaction UNIQUE (provider, provider_transaction_id),
    CONSTRAINT ck_store_transaction_amount CHECK (amount_minor_units >= 0)
);
CREATE INDEX ix_store_transactions_user_date ON dbo.store_transactions(user_id, created_at DESC);
CREATE INDEX ix_store_transactions_subscription ON dbo.store_transactions(subscription_id);

CREATE TABLE dbo.subscription_webhook_events (
    id                  UNIQUEIDENTIFIER PRIMARY KEY DEFAULT NEWSEQUENTIALID(),
    provider            NVARCHAR(15) NOT NULL CHECK (provider IN ('GOOGLE_PLAY', 'APPLE_APP_STORE', 'MANUAL')),
    provider_event_id   NVARCHAR(220) NOT NULL,
    event_type          NVARCHAR(120) NOT NULL,
    received_at         DATETIMEOFFSET(3) NOT NULL DEFAULT TODATETIMEOFFSET(SYSUTCDATETIME(), '+00:00'),
    processed_at        DATETIMEOFFSET(3),
    processing_error    NVARCHAR(1000),
    sanitized_payload   NVARCHAR(MAX) NOT NULL DEFAULT N'{}' CHECK (ISJSON(sanitized_payload) = 1),
    CONSTRAINT ux_subscription_webhook_provider_event UNIQUE (provider, provider_event_id)
);
CREATE INDEX ix_subscription_webhook_unprocessed ON dbo.subscription_webhook_events(received_at)
    WHERE processed_at IS NULL;

-- --------------------------------------------------------------------------
-- 13. CONSENT, USER FEEDBACK AND AUDIT LOGS
-- --------------------------------------------------------------------------
CREATE TABLE dbo.user_consents (
    id                  UNIQUEIDENTIFIER PRIMARY KEY DEFAULT NEWSEQUENTIALID(),
    user_id             UNIQUEIDENTIFIER NOT NULL REFERENCES dbo.app_users(id),
    consent_type        NVARCHAR(80) NOT NULL,
    document_version    NVARCHAR(40) NOT NULL,
    accepted_at         DATETIMEOFFSET(3) NOT NULL DEFAULT TODATETIMEOFFSET(SYSUTCDATETIME(), '+00:00'),
    revoked_at          DATETIMEOFFSET(3),
    source              NVARCHAR(40) NOT NULL DEFAULT 'ANDROID_APP'
);
CREATE INDEX ix_user_consents_user_type ON dbo.user_consents(user_id, consent_type, accepted_at DESC);

CREATE TABLE dbo.app_feedback (
    id                  UNIQUEIDENTIFIER PRIMARY KEY DEFAULT NEWSEQUENTIALID(),
    user_id             UNIQUEIDENTIFIER REFERENCES dbo.app_users(id),
    category            NVARCHAR(60) NOT NULL,
    rating              SMALLINT,
    subject             NVARCHAR(180),
    message             NVARCHAR(3000) NOT NULL,
    status              NVARCHAR(12) NOT NULL DEFAULT 'NEW' CHECK (status IN ('NEW', 'IN_PROGRESS', 'RESOLVED', 'CLOSED')),
    handled_by_user_id  UNIQUEIDENTIFIER REFERENCES dbo.app_users(id),
    created_at          DATETIMEOFFSET(3) NOT NULL DEFAULT TODATETIMEOFFSET(SYSUTCDATETIME(), '+00:00'),
    updated_at          DATETIMEOFFSET(3) NOT NULL DEFAULT TODATETIMEOFFSET(SYSUTCDATETIME(), '+00:00'),
    CONSTRAINT ck_app_feedback_rating CHECK (rating IS NULL OR rating BETWEEN 1 AND 5)
);
CREATE INDEX ix_app_feedback_status_date ON dbo.app_feedback(status, created_at DESC);

CREATE TABLE dbo.audit_logs (
    id                  BIGINT IDENTITY(1,1) PRIMARY KEY,
    actor_user_id       UNIQUEIDENTIFIER REFERENCES dbo.app_users(id),
    family_id           UNIQUEIDENTIFIER REFERENCES dbo.families(id),
    action              NVARCHAR(100) NOT NULL,
    entity_type         NVARCHAR(100) NOT NULL,
    entity_id           UNIQUEIDENTIFIER,
    ip_address          VARCHAR(45),
    user_agent          NVARCHAR(500),
    details             NVARCHAR(MAX) NOT NULL DEFAULT N'{}' CHECK (ISJSON(details) = 1),
    created_at          DATETIMEOFFSET(3) NOT NULL DEFAULT TODATETIMEOFFSET(SYSUTCDATETIME(), '+00:00')
);
CREATE INDEX ix_audit_logs_actor_date ON dbo.audit_logs(actor_user_id, created_at DESC);
CREATE INDEX ix_audit_logs_family_date ON dbo.audit_logs(family_id, created_at DESC);
CREATE INDEX ix_audit_logs_entity ON dbo.audit_logs(entity_type, entity_id, created_at DESC);

-- --------------------------------------------------------------------------
-- 14. UPDATED_AT TRIGGERS (SQL Server, multi-row safe)
-- --------------------------------------------------------------------------
GO
CREATE OR ALTER TRIGGER dbo.trg_app_users_updated_at
ON dbo.app_users AFTER UPDATE AS BEGIN
    SET NOCOUNT ON;
    UPDATE target SET updated_at = TODATETIMEOFFSET(SYSUTCDATETIME(), '+00:00')
    FROM dbo.app_users AS target INNER JOIN inserted AS i ON target.id = i.id;
END;
GO
CREATE OR ALTER TRIGGER dbo.trg_user_profiles_updated_at
ON dbo.user_profiles AFTER UPDATE AS BEGIN
    SET NOCOUNT ON;
    UPDATE target SET updated_at = TODATETIMEOFFSET(SYSUTCDATETIME(), '+00:00')
    FROM dbo.user_profiles AS target INNER JOIN inserted AS i ON target.user_id = i.user_id;
END;
GO
CREATE OR ALTER TRIGGER dbo.trg_families_updated_at
ON dbo.families AFTER UPDATE AS BEGIN
    SET NOCOUNT ON;
    UPDATE target SET updated_at = TODATETIMEOFFSET(SYSUTCDATETIME(), '+00:00')
    FROM dbo.families AS target INNER JOIN inserted AS i ON target.id = i.id;
END;
GO
CREATE OR ALTER TRIGGER dbo.trg_family_members_updated_at
ON dbo.family_members AFTER UPDATE AS BEGIN
    SET NOCOUNT ON;
    UPDATE target SET updated_at = TODATETIMEOFFSET(SYSUTCDATETIME(), '+00:00')
    FROM dbo.family_members AS target INNER JOIN inserted AS i ON target.id = i.id;
END;
GO
CREATE OR ALTER TRIGGER dbo.trg_media_files_updated_at
ON dbo.media_files AFTER UPDATE AS BEGIN
    SET NOCOUNT ON;
    UPDATE target SET updated_at = TODATETIMEOFFSET(SYSUTCDATETIME(), '+00:00')
    FROM dbo.media_files AS target INNER JOIN inserted AS i ON target.id = i.id;
END;
GO
CREATE OR ALTER TRIGGER dbo.trg_persons_updated_at
ON dbo.persons AFTER UPDATE AS BEGIN
    SET NOCOUNT ON;
    UPDATE target SET updated_at = TODATETIMEOFFSET(SYSUTCDATETIME(), '+00:00')
    FROM dbo.persons AS target INNER JOIN inserted AS i ON target.id = i.id;
END;
GO
CREATE OR ALTER TRIGGER dbo.trg_family_events_updated_at
ON dbo.family_events AFTER UPDATE AS BEGIN
    SET NOCOUNT ON;
    UPDATE target SET updated_at = TODATETIMEOFFSET(SYSUTCDATETIME(), '+00:00')
    FROM dbo.family_events AS target INNER JOIN inserted AS i ON target.id = i.id;
END;
GO
CREATE OR ALTER TRIGGER dbo.trg_checklist_templates_updated_at
ON dbo.checklist_templates AFTER UPDATE AS BEGIN
    SET NOCOUNT ON;
    UPDATE target SET updated_at = TODATETIMEOFFSET(SYSUTCDATETIME(), '+00:00')
    FROM dbo.checklist_templates AS target INNER JOIN inserted AS i ON target.id = i.id;
END;
GO
CREATE OR ALTER TRIGGER dbo.trg_event_checklists_updated_at
ON dbo.event_checklists AFTER UPDATE AS BEGIN
    SET NOCOUNT ON;
    UPDATE target SET updated_at = TODATETIMEOFFSET(SYSUTCDATETIME(), '+00:00')
    FROM dbo.event_checklists AS target INNER JOIN inserted AS i ON target.id = i.id;
END;
GO
CREATE OR ALTER TRIGGER dbo.trg_event_checklist_items_updated_at
ON dbo.event_checklist_items AFTER UPDATE AS BEGIN
    SET NOCOUNT ON;
    UPDATE target SET updated_at = TODATETIMEOFFSET(SYSUTCDATETIME(), '+00:00')
    FROM dbo.event_checklist_items AS target INNER JOIN inserted AS i ON target.id = i.id;
END;
GO
CREATE OR ALTER TRIGGER dbo.trg_cultural_contents_updated_at
ON dbo.cultural_contents AFTER UPDATE AS BEGIN
    SET NOCOUNT ON;
    UPDATE target SET updated_at = TODATETIMEOFFSET(SYSUTCDATETIME(), '+00:00')
    FROM dbo.cultural_contents AS target INNER JOIN inserted AS i ON target.id = i.id;
END;
GO
CREATE OR ALTER TRIGGER dbo.trg_notification_devices_updated_at
ON dbo.notification_devices AFTER UPDATE AS BEGIN
    SET NOCOUNT ON;
    UPDATE target SET updated_at = TODATETIMEOFFSET(SYSUTCDATETIME(), '+00:00')
    FROM dbo.notification_devices AS target INNER JOIN inserted AS i ON target.id = i.id;
END;
GO
CREATE OR ALTER TRIGGER dbo.trg_ai_conversations_updated_at
ON dbo.ai_conversations AFTER UPDATE AS BEGIN
    SET NOCOUNT ON;
    UPDATE target SET updated_at = TODATETIMEOFFSET(SYSUTCDATETIME(), '+00:00')
    FROM dbo.ai_conversations AS target INNER JOIN inserted AS i ON target.id = i.id;
END;
GO
CREATE OR ALTER TRIGGER dbo.trg_ai_credit_wallets_updated_at
ON dbo.ai_credit_wallets AFTER UPDATE AS BEGIN
    SET NOCOUNT ON;
    UPDATE target SET updated_at = TODATETIMEOFFSET(SYSUTCDATETIME(), '+00:00')
    FROM dbo.ai_credit_wallets AS target INNER JOIN inserted AS i ON target.id = i.id;
END;
GO
CREATE OR ALTER TRIGGER dbo.trg_subscription_plans_updated_at
ON dbo.subscription_plans AFTER UPDATE AS BEGIN
    SET NOCOUNT ON;
    UPDATE target SET updated_at = TODATETIMEOFFSET(SYSUTCDATETIME(), '+00:00')
    FROM dbo.subscription_plans AS target INNER JOIN inserted AS i ON target.id = i.id;
END;
GO
CREATE OR ALTER TRIGGER dbo.trg_subscriptions_updated_at
ON dbo.subscriptions AFTER UPDATE AS BEGIN
    SET NOCOUNT ON;
    UPDATE target SET updated_at = TODATETIMEOFFSET(SYSUTCDATETIME(), '+00:00')
    FROM dbo.subscriptions AS target INNER JOIN inserted AS i ON target.id = i.id;
END;
GO
CREATE OR ALTER TRIGGER dbo.trg_app_feedback_updated_at
ON dbo.app_feedback AFTER UPDATE AS BEGIN
    SET NOCOUNT ON;
    UPDATE target SET updated_at = TODATETIMEOFFSET(SYSUTCDATETIME(), '+00:00')
    FROM dbo.app_feedback AS target INNER JOIN inserted AS i ON target.id = i.id;
END;
GO

-- --------------------------------------------------------------------------
-- 15. INITIAL REFERENCE DATA
-- --------------------------------------------------------------------------
INSERT INTO global_roles (role_code, role_name, description) VALUES
    (N'SYSTEM_ADMIN', N'System Administrator', N'Quản trị toàn hệ thống'),
    (N'CONTENT_EDITOR', N'Content Editor', N'Biên tập và quản lý nội dung văn hóa'),
    (N'SUPPORT', N'Support', N'Hỗ trợ người dùng');

INSERT INTO event_types (code, name, description) VALUES
    (N'DEATH_ANNIVERSARY', N'Giỗ', N'Ngày tưởng niệm người đã khuất'),
    (N'BIRTH_ANNIVERSARY', N'Ngày sinh', N'Ngày sinh nhật hoặc ngày sinh âm lịch'),
    (N'NEW_YEAR', N'Tết Nguyên Đán', N'Dịp Tết cổ truyền'),
    (N'TET_CEREMONY', N'Lễ Tết', N'Các nghi lễ trong dịp Tết'),
    (N'WORSHIP', N'Lễ cúng', N'Các nghi lễ thờ cúng khác'),
    (N'WEDDING', N'Cưới hỏi', N'Sự kiện cưới hỏi'),
    (N'MEMORIAL', N'Tưởng niệm', N'Sự kiện tưởng niệm'),
    (N'FAMILY_GATHERING', N'Họp mặt gia đình', N'Sự kiện gặp mặt gia đình'),
    (N'OTHER', N'Khác', N'Sự kiện khác');
