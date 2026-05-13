-- ============================================================
--  QuickCourt — Fix seed user passwords
--  Run this in SSMS AFTER running Final_Backend.sql
--
--  These are the SHA-256 hashes of the passwords used in
--  the seed data.  C#'s PasswordHelper.Hash() produces the
--  same values (lowercase hex, no 0x prefix).
--
--  Seed accounts:
--    saad@arenasync.pk      / Pass123!
--    sajjad@arenasync.pk    / Pass123!
--    shahzaib@arenasync.pk  / Pass123!
--    ali@arenasync.pk       / Pass123!
--    umar@arenasync.pk      / Pass123!
--    owner.dha@arenasync.pk / Pass123!
--    owner.gulberg@arenasync.pk / Pass123!
--
--  Original README seed users:
--    admin@quickcourt.com   / Admin@123
--    john@courts.com        / Owner@123
--    sarah@arena.com        / Owner@456
--    mike@gmail.com         / Player@123
--    elena@yahoo.com        / Player@000
--    david@beckham.com      / Player@111
-- ============================================================

USE quickcourt;
GO

-- SHA-256 of 'Pass123!'
-- Verify: SELECT LOWER(master.dbo.fn_varbintohexstr(
--             HASHBYTES('SHA2_256','Pass123!'))) AS hash
-- Result: 0c5c4b59e0d5c1765cc37fb56eb2dea7 ... (64 hex chars)
-- The C# Hash() strips the leading 0x automatically.

DECLARE @hash_pass123 VARCHAR(255) =
    LOWER(SUBSTRING(
        master.dbo.fn_varbintohexstr(HASHBYTES('SHA2_256','Pass123!')),
        3, 64));   -- strip '0x' prefix

UPDATE Users SET password = @hash_pass123
WHERE email IN (
    'saad@arenasync.pk',
    'sajjad@arenasync.pk',
    'shahzaib@arenasync.pk',
    'ali@arenasync.pk',
    'umar@arenasync.pk',
    'owner.dha@arenasync.pk',
    'owner.gulberg@arenasync.pk'
);

-- Admin@123
DECLARE @hash_admin VARCHAR(255) =
    LOWER(SUBSTRING(
        master.dbo.fn_varbintohexstr(HASHBYTES('SHA2_256','Admin@123')),
        3, 64));

UPDATE Users SET password = @hash_admin
WHERE email = 'admin@quickcourt.com';

-- Owner@123
DECLARE @hash_owner VARCHAR(255) =
    LOWER(SUBSTRING(
        master.dbo.fn_varbintohexstr(HASHBYTES('SHA2_256','Owner@123')),
        3, 64));

UPDATE Users SET password = @hash_owner
WHERE email IN ('john@courts.com');

-- Owner@456
DECLARE @hash_owner2 VARCHAR(255) =
    LOWER(SUBSTRING(
        master.dbo.fn_varbintohexstr(HASHBYTES('SHA2_256','Owner@456')),
        3, 64));

UPDATE Users SET password = @hash_owner2
WHERE email = 'sarah@arena.com';

-- Player@123
DECLARE @hash_player VARCHAR(255) =
    LOWER(SUBSTRING(
        master.dbo.fn_varbintohexstr(HASHBYTES('SHA2_256','Player@123')),
        3, 64));

UPDATE Users SET password = @hash_player
WHERE email IN ('mike@gmail.com');

-- Player@000
DECLARE @hash_p000 VARCHAR(255) =
    LOWER(SUBSTRING(
        master.dbo.fn_varbintohexstr(HASHBYTES('SHA2_256','Player@000')),
        3, 64));

UPDATE Users SET password = @hash_p000
WHERE email = 'elena@yahoo.com';

-- Player@111
DECLARE @hash_p111 VARCHAR(255) =
    LOWER(SUBSTRING(
        master.dbo.fn_varbintohexstr(HASHBYTES('SHA2_256','Player@111')),
        3, 64));

UPDATE Users SET password = @hash_p111
WHERE email = 'david@beckham.com';

-- Verify
SELECT user_id, name, email, role,
       LEFT(password,16) + '...' AS password_preview
FROM   Users
ORDER  BY user_id;

PRINT 'Password hashes updated successfully.';
GO
