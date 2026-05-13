-- ============================================================
--  QuickCourt Database  v2.0  |  Microsoft SQL Server
--
--  Improvements applied in this version:
--    1. TimeSlots decoupled from dates (template model)
--    2. Tournament capacity enforcement trigger
--    3. Sport-specific player ratings trigger
--    4. Soft deletes on Users and Courts (is_active bit)
--    5. CourtAmenities table
--    6. Notifications table
--    7. Peak-hour pricing on TimeSlots
--    8. Summary view for Courts page (slots-today count)
--    9. All stored procedures, views, triggers updated
-- ============================================================

USE master;
GO
IF EXISTS (SELECT name FROM sys.databases WHERE name = 'quickcourt')
    DROP DATABASE quickcourt;
GO
CREATE DATABASE quickcourt;
GO
USE quickcourt;
GO

-- ============================================================
-- SECTION 1: TABLE DEFINITIONS
-- ============================================================

-- ------------------------------------------------------------
-- 1. Users  (soft delete: is_active instead of CASCADE)
-- ------------------------------------------------------------
CREATE TABLE Users (
    user_id    INT          PRIMARY KEY IDENTITY(1,1),
    name       VARCHAR(100) NOT NULL,
    email      VARCHAR(100) UNIQUE NOT NULL,
    password   VARCHAR(255) NOT NULL,
    role       VARCHAR(10)  NOT NULL
               CHECK (role IN ('player','owner','both','admin')),
    is_active  BIT          NOT NULL DEFAULT 1,   -- soft delete flag
    created_at DATETIME     DEFAULT GETDATE()
);
GO

-- ------------------------------------------------------------
-- 2. Sports
-- ------------------------------------------------------------
CREATE TABLE Sports (
    sport_id   INT         PRIMARY KEY IDENTITY(1,1),
    sport_name VARCHAR(50) UNIQUE NOT NULL
);
GO

-- ------------------------------------------------------------
-- 3. PlayerSports
-- ------------------------------------------------------------
CREATE TABLE PlayerSports (
    user_id        INT,
    sport_id       INT,
    rating         FLOAT DEFAULT 0,
    matches_played INT   DEFAULT 0,
    wins           INT   DEFAULT 0,
    losses         INT   DEFAULT 0,
    PRIMARY KEY (user_id, sport_id),
    FOREIGN KEY (user_id)  REFERENCES Users(user_id)   ON DELETE CASCADE,
    FOREIGN KEY (sport_id) REFERENCES Sports(sport_id) ON DELETE CASCADE
);
GO

-- ------------------------------------------------------------
-- 4. Courts  (soft delete: is_active)
-- ------------------------------------------------------------
CREATE TABLE Courts (
    court_id    INT          PRIMARY KEY IDENTITY(1,1),
    owner_id    INT,
    name        VARCHAR(100) NOT NULL,
    location    VARCHAR(255),
    description TEXT,
    is_active   BIT          NOT NULL DEFAULT 1,   -- soft delete flag
    FOREIGN KEY (owner_id) REFERENCES Users(user_id) ON DELETE NO ACTION
    -- No CASCADE: deleting owner should NOT wipe court history
);
GO

-- ------------------------------------------------------------
-- 5. CourtAmenities  (NEW — dynamic tags per court)
-- ------------------------------------------------------------
CREATE TABLE CourtAmenities (
    amenity_id INT          PRIMARY KEY IDENTITY(1,1),
    court_id   INT          NOT NULL,
    amenity    VARCHAR(100) NOT NULL,   -- e.g. 'Floodlights', 'Parking', 'Security'
    FOREIGN KEY (court_id) REFERENCES Courts(court_id) ON DELETE CASCADE,
    UNIQUE (court_id, amenity)
);
GO

-- ------------------------------------------------------------
-- 6. SubCourts
-- ------------------------------------------------------------
CREATE TABLE SubCourts (
    subcourt_id    INT            PRIMARY KEY IDENTITY(1,1),
    court_id       INT,
    sport_id       INT,
    price_per_hour DECIMAL(10,2),
    status         VARCHAR(15)    DEFAULT 'available'
                   CHECK (status IN ('available','unavailable')),
    FOREIGN KEY (court_id)  REFERENCES Courts(court_id)   ON DELETE CASCADE,
    FOREIGN KEY (sport_id)  REFERENCES Sports(sport_id)   ON DELETE NO ACTION
);
GO

-- ------------------------------------------------------------
-- 7. TimeSlots  — TEMPLATE model (no status column)
--    is_peak: marks whether this slot attracts peak-hour pricing
-- ------------------------------------------------------------
CREATE TABLE TimeSlots (
    slot_id      INT         PRIMARY KEY IDENTITY(1,1),
    subcourt_id  INT,
    day_of_week  VARCHAR(3)
                 CHECK (day_of_week IN ('Mon','Tue','Wed','Thu','Fri','Sat','Sun')),
    start_time   TIME,
    end_time     TIME,
    is_peak      BIT         NOT NULL DEFAULT 0,   -- NEW: peak-hour flag
    peak_surcharge_pct DECIMAL(5,2) DEFAULT 0.00,  -- e.g. 20.00 means +20%
    FOREIGN KEY (subcourt_id) REFERENCES SubCourts(subcourt_id) ON DELETE CASCADE
);
GO

-- ------------------------------------------------------------
-- 8. Bookings
-- ------------------------------------------------------------
CREATE TABLE Bookings (
    booking_id  INT         PRIMARY KEY IDENTITY(1,1),
    user_id     INT,
    subcourt_id INT,
    slot_id     INT,
    date        DATE,
    amount_paid DECIMAL(10,2) DEFAULT 0.00,  -- actual price charged (peak-aware)
    status      VARCHAR(15)  DEFAULT 'booked'
                CHECK (status IN ('booked','cancelled','completed')),
    FOREIGN KEY (user_id)     REFERENCES Users(user_id)         ON DELETE CASCADE,
    FOREIGN KEY (subcourt_id) REFERENCES SubCourts(subcourt_id) ON DELETE NO ACTION,
    FOREIGN KEY (slot_id)     REFERENCES TimeSlots(slot_id)     ON DELETE NO ACTION
);
GO

-- ------------------------------------------------------------
-- 9. Teams
-- ------------------------------------------------------------
CREATE TABLE Teams (
    team_id    INT          PRIMARY KEY IDENTITY(1,1),
    name       VARCHAR(100),
    created_by INT,
    FOREIGN KEY (created_by) REFERENCES Users(user_id) ON DELETE SET NULL
);
GO

-- ------------------------------------------------------------
-- 10. TeamMembers
-- ------------------------------------------------------------
CREATE TABLE TeamMembers (
    team_id INT,
    user_id INT,
    PRIMARY KEY (team_id, user_id),
    FOREIGN KEY (team_id) REFERENCES Teams(team_id) ON DELETE CASCADE,
    FOREIGN KEY (user_id) REFERENCES Users(user_id) ON DELETE CASCADE
);
GO

-- ------------------------------------------------------------
-- 11. Tournaments
-- ------------------------------------------------------------
CREATE TABLE Tournaments (
    tournament_id INT         PRIMARY KEY IDENTITY(1,1),
    name          VARCHAR(100),
    sport_id      INT,
    organizer_id  INT,
    start_date    DATE,
    end_date      DATE,
    status        VARCHAR(15) DEFAULT 'upcoming'
                  CHECK (status IN ('upcoming','ongoing','completed')),
    max_teams     INT         NOT NULL DEFAULT 8,
    FOREIGN KEY (sport_id)     REFERENCES Sports(sport_id),
    FOREIGN KEY (organizer_id) REFERENCES Users(user_id)
);
GO

-- ------------------------------------------------------------
-- 12. TournamentParticipants
-- ------------------------------------------------------------
CREATE TABLE TournamentParticipants (
    tournament_id INT,
    team_id       INT,
    PRIMARY KEY (tournament_id, team_id),
    FOREIGN KEY (tournament_id) REFERENCES Tournaments(tournament_id) ON DELETE CASCADE,
    FOREIGN KEY (team_id)       REFERENCES Teams(team_id)             ON DELETE CASCADE
);
GO

-- ------------------------------------------------------------
-- 13. TournamentMatches
-- ------------------------------------------------------------
CREATE TABLE TournamentMatches (
    match_id      INT         PRIMARY KEY IDENTITY(1,1),
    tournament_id INT,
    subcourt_id   INT,
    date          DATE,
    status        VARCHAR(15) DEFAULT 'scheduled'
                  CHECK (status IN ('scheduled','completed')),
    team_a_id     INT,
    team_b_id     INT,
    FOREIGN KEY (tournament_id) REFERENCES Tournaments(tournament_id) ON DELETE CASCADE,
    FOREIGN KEY (subcourt_id)   REFERENCES SubCourts(subcourt_id),
    FOREIGN KEY (team_a_id)     REFERENCES Teams(team_id),
    FOREIGN KEY (team_b_id)     REFERENCES Teams(team_id)
);
GO

-- ------------------------------------------------------------
-- 14. Challenges
-- ------------------------------------------------------------
CREATE TABLE Challenges (
    challenge_id       INT         PRIMARY KEY IDENTITY(1,1),
    challenger_team_id INT,
    opponent_team_id   INT,
    subcourt_id        INT,
    date               DATE,
    time               TIME,
    status             VARCHAR(10) DEFAULT 'pending'
                       CHECK (status IN ('pending','accepted','rejected')),
    FOREIGN KEY (challenger_team_id) REFERENCES Teams(team_id),
    FOREIGN KEY (opponent_team_id)   REFERENCES Teams(team_id),
    FOREIGN KEY (subcourt_id)        REFERENCES SubCourts(subcourt_id)
);
GO

-- ------------------------------------------------------------
-- 15. Matches
-- ------------------------------------------------------------
CREATE TABLE Matches (
    match_id     INT         PRIMARY KEY IDENTITY(1,1),
    challenge_id INT NULL,
    subcourt_id  INT,
    date         DATE,
    status       VARCHAR(15) DEFAULT 'scheduled'
                 CHECK (status IN ('scheduled','completed')),
    FOREIGN KEY (challenge_id) REFERENCES Challenges(challenge_id) ON DELETE SET NULL,
    FOREIGN KEY (subcourt_id)  REFERENCES SubCourts(subcourt_id)
);
GO

-- ------------------------------------------------------------
-- 16. MatchParticipants
-- ------------------------------------------------------------
CREATE TABLE MatchParticipants (
    match_id INT,
    user_id  INT,
    team     CHAR(1),
    PRIMARY KEY (match_id, user_id),
    FOREIGN KEY (match_id) REFERENCES Matches(match_id) ON DELETE CASCADE,
    FOREIGN KEY (user_id)  REFERENCES Users(user_id)    ON DELETE CASCADE
);
GO

-- ------------------------------------------------------------
-- 17. MatchResults
-- ------------------------------------------------------------
CREATE TABLE MatchResults (
    match_id       INT     PRIMARY KEY,
    winner_team    CHAR(1),
    winner_team_id INT,
    score          VARCHAR(50),
    FOREIGN KEY (match_id)       REFERENCES Matches(match_id) ON DELETE CASCADE,
    FOREIGN KEY (winner_team_id) REFERENCES Teams(team_id)
);
GO

-- ------------------------------------------------------------
-- 18. PlayerAvailability
-- ------------------------------------------------------------
CREATE TABLE PlayerAvailability (
    user_id    INT,
    date       DATE,
    start_time TIME,
    end_time   TIME,
    PRIMARY KEY (user_id, date, start_time),
    FOREIGN KEY (user_id) REFERENCES Users(user_id) ON DELETE CASCADE
);
GO

-- ------------------------------------------------------------
-- 19. PlayerReviews
-- ------------------------------------------------------------
CREATE TABLE PlayerReviews (
    review_id        INT PRIMARY KEY IDENTITY(1,1),
    reviewer_id      INT,
    reviewed_user_id INT,
    match_id         INT,
    rating           INT CHECK (rating BETWEEN 1 AND 5),
    comment          TEXT,
    FOREIGN KEY (reviewer_id)      REFERENCES Users(user_id)    ON DELETE NO ACTION,
    FOREIGN KEY (reviewed_user_id) REFERENCES Users(user_id)    ON DELETE NO ACTION,
    FOREIGN KEY (match_id)         REFERENCES Matches(match_id) ON DELETE NO ACTION,
    UNIQUE (reviewer_id, reviewed_user_id, match_id)
);
GO

-- ------------------------------------------------------------
-- 20. CourtReviews
-- ------------------------------------------------------------
CREATE TABLE CourtReviews (
    review_id  INT PRIMARY KEY IDENTITY(1,1),
    user_id    INT,
    court_id   INT,
    booking_id INT,
    rating     INT CHECK (rating BETWEEN 1 AND 5),
    comment    TEXT,
    FOREIGN KEY (user_id)    REFERENCES Users(user_id),
    FOREIGN KEY (court_id)   REFERENCES Courts(court_id),
    FOREIGN KEY (booking_id) REFERENCES Bookings(booking_id) ON DELETE SET NULL
);
GO

-- ------------------------------------------------------------
-- 21. Notifications  (NEW)
-- ------------------------------------------------------------
CREATE TABLE Notifications (
    notification_id INT          PRIMARY KEY IDENTITY(1,1),
    user_id         INT          NOT NULL,   -- recipient
    type            VARCHAR(50)  NOT NULL,   -- 'challenge_received','booking_confirmed', etc.
    message         VARCHAR(500) NOT NULL,
    is_read         BIT          NOT NULL DEFAULT 0,
    related_id      INT          NULL,       -- FK to challenge_id / booking_id / match_id
    created_at      DATETIME     DEFAULT GETDATE(),
    FOREIGN KEY (user_id) REFERENCES Users(user_id) ON DELETE CASCADE
);
GO

-- ============================================================
-- SECTION 2: STORED PROCEDURES
-- ============================================================

-- ------------------------------------------------------------
-- sp_RegisterUser
-- ------------------------------------------------------------
CREATE OR ALTER PROCEDURE sp_RegisterUser
    @name     VARCHAR(100),
    @email    VARCHAR(100),
    @password VARCHAR(255),
    @role     VARCHAR(10),
    @sport_id INT = NULL
AS
BEGIN
    SET NOCOUNT ON;

    IF EXISTS (SELECT 1 FROM Users WHERE email = @email AND is_active = 1)
    BEGIN RAISERROR('EMAIL_EXISTS', 16, 1); RETURN; END

    IF @role NOT IN ('player','owner','both','admin')
    BEGIN RAISERROR('INVALID_ROLE', 16, 1); RETURN; END

    IF LEN(@password) < 8
    BEGIN RAISERROR('PASSWORD_TOO_SHORT', 16, 1); RETURN; END

    BEGIN TRY
        BEGIN TRANSACTION;

        INSERT INTO Users (name, email, password, role, is_active)
        VALUES (@name, @email, @password, @role, 1);

        DECLARE @new_id INT = SCOPE_IDENTITY();

        IF @sport_id IS NOT NULL AND @role IN ('player','both')
        BEGIN
            IF EXISTS (SELECT 1 FROM Sports WHERE sport_id = @sport_id)
                INSERT INTO PlayerSports (user_id, sport_id)
                VALUES (@new_id, @sport_id);
        END

        COMMIT;
        SELECT @new_id AS new_user_id, 'SUCCESS' AS result;
    END TRY
    BEGIN CATCH
        IF @@TRANCOUNT > 0 ROLLBACK;
        THROW;
    END CATCH
END;
GO

-- ------------------------------------------------------------
-- sp_LoginUser
-- ------------------------------------------------------------
CREATE OR ALTER PROCEDURE sp_LoginUser
    @email    VARCHAR(100),
    @password VARCHAR(255)
AS
BEGIN
    SET NOCOUNT ON;

    IF NOT EXISTS (SELECT 1 FROM Users WHERE email = @email AND is_active = 1)
    BEGIN RAISERROR('USER_NOT_FOUND', 16, 1); RETURN; END

    SELECT user_id, name, email, role
    FROM   Users
    WHERE  email    = @email
      AND  password = @password
      AND  is_active = 1;

    IF @@ROWCOUNT = 0
        RAISERROR('INVALID_CREDENTIALS', 16, 1);
END;
GO

-- ------------------------------------------------------------
-- sp_SoftDeleteUser
-- Sets is_active = 0 instead of deleting the row.
-- Preserves all booking and match history.
-- ------------------------------------------------------------
CREATE OR ALTER PROCEDURE sp_SoftDeleteUser
    @user_id INT
AS
BEGIN
    SET NOCOUNT ON;
    UPDATE Users SET is_active = 0 WHERE user_id = @user_id;
    SELECT 'USER_DEACTIVATED' AS result;
END;
GO

-- ------------------------------------------------------------
-- sp_SoftDeleteCourt
-- Sets is_active = 0 on a court. All bookings remain intact.
-- ------------------------------------------------------------
CREATE OR ALTER PROCEDURE sp_SoftDeleteCourt
    @court_id INT,
    @owner_id INT    -- security: only the owner may deactivate
AS
BEGIN
    SET NOCOUNT ON;

    IF NOT EXISTS (SELECT 1 FROM Courts WHERE court_id = @court_id AND owner_id = @owner_id)
    BEGIN RAISERROR('COURT_NOT_FOUND_OR_UNAUTHORIZED', 16, 1); RETURN; END

    UPDATE Courts SET is_active = 0 WHERE court_id = @court_id;
    SELECT 'COURT_DEACTIVATED' AS result;
END;
GO

-- ------------------------------------------------------------
-- sp_CreateBooking  (v2 — decoupled from TimeSlots.status)
--
-- Peak pricing: if the slot is flagged is_peak = 1, the
-- charged amount = price_per_hour * (1 + peak_surcharge_pct/100).
-- ------------------------------------------------------------
CREATE OR ALTER PROCEDURE sp_CreateBooking
    @user_id     INT,
    @subcourt_id INT,
    @slot_id     INT,
    @date        DATE
AS
BEGIN
    SET NOCOUNT ON;
    BEGIN TRY
        BEGIN TRANSACTION;

        -- 1. Verify slot belongs to subcourt
        IF NOT EXISTS (
            SELECT 1 FROM TimeSlots
            WHERE slot_id = @slot_id AND subcourt_id = @subcourt_id
        )
        BEGIN
            RAISERROR('SLOT_SUBCOURT_MISMATCH', 16, 1);
            ROLLBACK; RETURN;
        END

        -- 2. Verify booking date matches the slot's day-of-week template
        --    FORMAT(@date,'ddd') returns 'Mon','Tue', etc. in SQL Server
        DECLARE @target_dow VARCHAR(3) = FORMAT(@date, 'ddd');
        IF NOT EXISTS (
            SELECT 1 FROM TimeSlots
            WHERE slot_id = @slot_id AND day_of_week = @target_dow
        )
        BEGIN
            RAISERROR('DATE_SLOT_DOW_MISMATCH', 16, 1);
            ROLLBACK; RETURN;
        END

        -- 3. Check Bookings table (not TimeSlots) for a conflict on this date
        IF EXISTS (
            SELECT 1 FROM Bookings
            WHERE slot_id = @slot_id
              AND date    = @date
              AND status  = 'booked'
        )
        BEGIN
            RAISERROR('SLOT_ALREADY_BOOKED_FOR_THIS_DATE', 16, 1);
            ROLLBACK; RETURN;
        END

        -- 4. Calculate the amount to charge (peak-aware)
        DECLARE @base_price       DECIMAL(10,2);
        DECLARE @surcharge_pct    DECIMAL(5,2);
        DECLARE @is_peak          BIT;
        DECLARE @amount_to_charge DECIMAL(10,2);

        SELECT @base_price    = sc.price_per_hour,
               @surcharge_pct = ts.peak_surcharge_pct,
               @is_peak       = ts.is_peak
        FROM   TimeSlots  ts
        JOIN   SubCourts  sc ON sc.subcourt_id = ts.subcourt_id
        WHERE  ts.slot_id = @slot_id;

        SET @amount_to_charge = @base_price *
            (1 + ISNULL(@surcharge_pct, 0) / 100.0);

        -- 5. Insert booking
        INSERT INTO Bookings (user_id, subcourt_id, slot_id, date, amount_paid, status)
        VALUES (@user_id, @subcourt_id, @slot_id, @date, @amount_to_charge, 'booked');

        DECLARE @new_booking_id INT = SCOPE_IDENTITY();

        COMMIT;
        SELECT @new_booking_id AS booking_id,
               @amount_to_charge AS amount_charged,
               CASE WHEN @is_peak = 1 THEN 'PEAK' ELSE 'STANDARD' END AS pricing,
               'BOOKED' AS result;
    END TRY
    BEGIN CATCH
        IF @@TRANCOUNT > 0 ROLLBACK;
        THROW;
    END CATCH
END;
GO

-- ------------------------------------------------------------
-- sp_CancelBooking
-- ------------------------------------------------------------
CREATE OR ALTER PROCEDURE sp_CancelBooking
    @booking_id INT,
    @user_id    INT
AS
BEGIN
    SET NOCOUNT ON;
    BEGIN TRY
        BEGIN TRANSACTION;

        DECLARE @slot_id        INT;
        DECLARE @current_status VARCHAR(15);
        DECLARE @owner_id       INT;

        SELECT @slot_id        = slot_id,
               @current_status = status,
               @owner_id       = user_id
        FROM   Bookings WHERE booking_id = @booking_id;

        IF @slot_id IS NULL
        BEGIN RAISERROR('BOOKING_NOT_FOUND', 16, 1); ROLLBACK; RETURN; END

        IF @owner_id <> @user_id
        BEGIN RAISERROR('UNAUTHORIZED', 16, 1); ROLLBACK; RETURN; END

        IF @current_status = 'cancelled'
        BEGIN RAISERROR('ALREADY_CANCELLED', 16, 1); ROLLBACK; RETURN; END

        -- v2: No TimeSlots status to reset — just update Bookings
        UPDATE Bookings SET status = 'cancelled' WHERE booking_id = @booking_id;

        COMMIT;
        SELECT 'CANCELLED' AS result;
    END TRY
    BEGIN CATCH
        IF @@TRANCOUNT > 0 ROLLBACK;
        THROW;
    END CATCH
END;
GO

-- ------------------------------------------------------------
-- sp_IssueChallenge
-- Also inserts a Notification for the opponent team members.
-- ------------------------------------------------------------
CREATE OR ALTER PROCEDURE sp_IssueChallenge
    @challenger_team_id INT,
    @opponent_team_id   INT,
    @subcourt_id        INT,
    @date               DATE,
    @time               TIME
AS
BEGIN
    SET NOCOUNT ON;

    IF @challenger_team_id = @opponent_team_id
    BEGIN RAISERROR('SELF_CHALLENGE', 16, 1); RETURN; END

    IF EXISTS (
        SELECT 1 FROM Challenges
        WHERE challenger_team_id = @challenger_team_id
          AND opponent_team_id   = @opponent_team_id
          AND date               = @date
          AND status             = 'pending'
    )
    BEGIN RAISERROR('CHALLENGE_ALREADY_PENDING', 16, 1); RETURN; END

    BEGIN TRY
        BEGIN TRANSACTION;

        INSERT INTO Challenges
            (challenger_team_id, opponent_team_id, subcourt_id, date, time, status)
        VALUES
            (@challenger_team_id, @opponent_team_id, @subcourt_id, @date, @time, 'pending');

        DECLARE @new_challenge_id INT = SCOPE_IDENTITY();

        -- Challenger team name for notification message
        DECLARE @ch_team_name VARCHAR(100);
        SELECT @ch_team_name = name FROM Teams WHERE team_id = @challenger_team_id;

        -- Notify every member of the opponent team
        INSERT INTO Notifications (user_id, type, message, is_read, related_id)
        SELECT tm.user_id,
               'challenge_received',
               @ch_team_name + ' has sent your team a match challenge!',
               0,
               @new_challenge_id
        FROM   TeamMembers tm
        WHERE  tm.team_id = @opponent_team_id;

        COMMIT;
        SELECT @new_challenge_id AS challenge_id, 'CHALLENGE_ISSUED' AS result;
    END TRY
    BEGIN CATCH
        IF @@TRANCOUNT > 0 ROLLBACK;
        THROW;
    END CATCH
END;
GO

-- ------------------------------------------------------------
-- sp_AcceptChallenge  (Transaction: update + create match)
-- ------------------------------------------------------------
CREATE OR ALTER PROCEDURE sp_AcceptChallenge
    @challenge_id INT
AS
BEGIN
    SET NOCOUNT ON;
    BEGIN TRY
        BEGIN TRANSACTION;

        DECLARE @subcourt_id INT, @date DATE, @status VARCHAR(10);
        DECLARE @challenger_team_id INT;

        SELECT @subcourt_id        = subcourt_id,
               @date               = date,
               @status             = status,
               @challenger_team_id = challenger_team_id
        FROM   Challenges WHERE challenge_id = @challenge_id;

        IF @subcourt_id IS NULL
        BEGIN RAISERROR('CHALLENGE_NOT_FOUND', 16, 1); ROLLBACK; RETURN; END

        IF @status <> 'pending'
        BEGIN RAISERROR('CHALLENGE_NOT_PENDING', 16, 1); ROLLBACK; RETURN; END

        UPDATE Challenges SET status = 'accepted' WHERE challenge_id = @challenge_id;

        INSERT INTO Matches (challenge_id, subcourt_id, date, status)
        VALUES (@challenge_id, @subcourt_id, @date, 'scheduled');

        DECLARE @new_match_id INT = SCOPE_IDENTITY();

        -- Notify challenger team members
        DECLARE @opp_team_name VARCHAR(100);
        SELECT @opp_team_name = t.name
        FROM   Challenges c
        JOIN   Teams      t ON t.team_id = c.opponent_team_id
        WHERE  c.challenge_id = @challenge_id;

        INSERT INTO Notifications (user_id, type, message, is_read, related_id)
        SELECT tm.user_id,
               'challenge_accepted',
               @opp_team_name + ' accepted your challenge! Match is scheduled.',
               0,
               @new_match_id
        FROM   TeamMembers tm
        WHERE  tm.team_id = @challenger_team_id;

        COMMIT;
        SELECT @new_match_id AS match_id, 'MATCH_CREATED' AS result;
    END TRY
    BEGIN CATCH
        IF @@TRANCOUNT > 0 ROLLBACK;
        THROW;
    END CATCH
END;
GO

-- ------------------------------------------------------------
-- sp_ProcessMatchResult
-- ------------------------------------------------------------
CREATE OR ALTER PROCEDURE sp_ProcessMatchResult
    @match_id       INT,
    @winner_team    CHAR(1),
    @winner_team_id INT,
    @score          VARCHAR(50)
AS
BEGIN
    SET NOCOUNT ON;
    BEGIN TRY
        BEGIN TRANSACTION;

        IF NOT EXISTS (
            SELECT 1 FROM Matches WHERE match_id = @match_id AND status = 'scheduled'
        )
        BEGIN RAISERROR('MATCH_NOT_FOUND_OR_ALREADY_COMPLETED', 16, 1); ROLLBACK; RETURN; END

        INSERT INTO MatchResults (match_id, winner_team, winner_team_id, score)
        VALUES (@match_id, @winner_team, @winner_team_id, @score);

        UPDATE Matches SET status = 'completed' WHERE match_id = @match_id;

        UPDATE ps
        SET    ps.matches_played = ps.matches_played + 1,
               ps.wins           = ps.wins   + CASE WHEN mp.team = @winner_team THEN 1 ELSE 0 END,
               ps.losses         = ps.losses + CASE WHEN mp.team = @winner_team THEN 0 ELSE 1 END
        FROM   PlayerSports      ps
        JOIN   MatchParticipants mp ON mp.user_id = ps.user_id
        WHERE  mp.match_id = @match_id;

        COMMIT;
        SELECT 'RESULT_PROCESSED' AS result;
    END TRY
    BEGIN CATCH
        IF @@TRANCOUNT > 0 ROLLBACK;
        THROW;
    END CATCH
END;
GO

-- ------------------------------------------------------------
-- sp_MarkNotificationRead
-- ------------------------------------------------------------
CREATE OR ALTER PROCEDURE sp_MarkNotificationRead
    @notification_id INT,
    @user_id         INT
AS
BEGIN
    SET NOCOUNT ON;
    UPDATE Notifications
    SET    is_read = 1
    WHERE  notification_id = @notification_id
      AND  user_id         = @user_id;
    SELECT 'MARKED_READ' AS result;
END;
GO

-- ============================================================
-- SECTION 3: VIEWS
-- ============================================================

-- ------------------------------------------------------------
-- vw_AvailableCourts
-- Lists every time-slot that is NOT booked for a given date.
-- Because TimeSlots no longer has a status column, availability
-- is determined by the absence of a 'booked' Bookings row.
-- Front-end passes the date as a filter parameter.
-- ------------------------------------------------------------
CREATE OR ALTER VIEW vw_AvailableCourts AS
SELECT
    c.court_id,
    c.name            AS court_name,
    c.location,
    c.description,
    s.sport_name,
    sc.subcourt_id,
    sc.price_per_hour,
    ts.slot_id,
    ts.day_of_week,
    ts.start_time,
    ts.end_time,
    ts.is_peak,
    ts.peak_surcharge_pct,
    -- Effective price shown to the user
    sc.price_per_hour * (1 + ts.peak_surcharge_pct / 100.0) AS effective_price
FROM  Courts    c
JOIN  SubCourts sc ON sc.court_id    = c.court_id
JOIN  Sports    s  ON s.sport_id     = sc.sport_id
JOIN  TimeSlots ts ON ts.subcourt_id = sc.subcourt_id
WHERE c.is_active  = 1
  AND sc.status    = 'available';
-- Caller adds: AND ts.day_of_week = FORMAT(@date,'ddd')
--              AND NOT EXISTS (SELECT 1 FROM Bookings b
--                              WHERE b.slot_id=ts.slot_id AND b.date=@date AND b.status='booked')
GO

-- ------------------------------------------------------------
-- vw_CourtSlotsToday  (Courts page — slots-today summary)
-- Run for GETDATE(); groups by court to show slot count.
-- ------------------------------------------------------------
CREATE OR ALTER VIEW vw_CourtSlotsToday AS
SELECT
    ac.court_id,
    ac.court_name,
    ac.location,
    ac.price_per_hour,
    ac.sport_name,
    COUNT(ac.slot_id) AS available_slots_today
FROM vw_AvailableCourts ac
WHERE ac.day_of_week = FORMAT(GETDATE(), 'ddd')
  AND NOT EXISTS (
          SELECT 1 FROM Bookings b
          WHERE  b.slot_id = ac.slot_id
            AND  b.date    = CAST(GETDATE() AS DATE)
            AND  b.status  = 'booked'
      )
GROUP BY ac.court_id, ac.court_name, ac.location,
         ac.price_per_hour, ac.sport_name;
GO

-- ------------------------------------------------------------
-- vw_TeamLeaderboard
-- ------------------------------------------------------------
CREATE OR ALTER VIEW vw_TeamLeaderboard AS
SELECT
    t.team_id,
    t.name AS team_name,
    COUNT(CASE WHEN mr.winner_team_id = t.team_id THEN 1 END)                          AS wins,
    COUNT(mp_all.match_id) -
        COUNT(CASE WHEN mr.winner_team_id = t.team_id THEN 1 END)                      AS losses,
    COUNT(mp_all.match_id)                                                              AS total_matches,
    CASE WHEN COUNT(mp_all.match_id) = 0 THEN 0.0
         ELSE CAST(COUNT(CASE WHEN mr.winner_team_id = t.team_id THEN 1 END) AS FLOAT)
              / COUNT(mp_all.match_id)
    END AS win_ratio
FROM Teams t
LEFT JOIN (
    SELECT m.match_id, c.challenger_team_id AS team_id
    FROM   Matches m JOIN Challenges c ON c.challenge_id = m.challenge_id
    UNION ALL
    SELECT m.match_id, c.opponent_team_id
    FROM   Matches m JOIN Challenges c ON c.challenge_id = m.challenge_id
) mp_all ON mp_all.team_id = t.team_id
LEFT JOIN MatchResults mr ON mr.match_id = mp_all.match_id
GROUP BY t.team_id, t.name;
GO

-- ------------------------------------------------------------
-- vw_PlayerProfiles
-- ------------------------------------------------------------
CREATE OR ALTER VIEW vw_PlayerProfiles AS
SELECT
    u.user_id,
    u.name,
    u.email,
    u.role,
    s.sport_name,
    ps.rating         AS avg_rating,
    ps.matches_played,
    ps.wins,
    ps.losses,
    CASE
        WHEN ps.rating >= 4.0 THEN 'Pro'
        WHEN ps.rating >= 2.5 THEN 'Intermediate'
        ELSE 'Beginner'
    END AS skill_level
FROM  Users        u
JOIN  PlayerSports ps ON ps.user_id  = u.user_id
JOIN  Sports       s  ON s.sport_id  = ps.sport_id
WHERE u.role      IN ('player','both')
  AND u.is_active  = 1;
GO

-- ------------------------------------------------------------
-- vw_UpcomingMatches
-- ------------------------------------------------------------
CREATE OR ALTER VIEW vw_UpcomingMatches AS
SELECT
    m.match_id,
    m.date,
    m.status,
    sc.subcourt_id,
    c.name        AS court_name,
    c.location,
    sp.sport_name,
    t_ch.name     AS challenger_team,
    t_op.name     AS opponent_team
FROM  Matches    m
JOIN  SubCourts  sc  ON sc.subcourt_id = m.subcourt_id
JOIN  Courts     c   ON c.court_id     = sc.court_id
JOIN  Sports     sp  ON sp.sport_id    = sc.sport_id
LEFT  JOIN Challenges ch  ON ch.challenge_id = m.challenge_id
LEFT  JOIN Teams      t_ch ON t_ch.team_id   = ch.challenger_team_id
LEFT  JOIN Teams      t_op ON t_op.team_id   = ch.opponent_team_id
WHERE m.status = 'scheduled';
GO

-- ------------------------------------------------------------
-- vw_FreePlayersToday  (Availability Finder)
-- Players with no active booking or declared unavailability today.
-- ------------------------------------------------------------
CREATE OR ALTER VIEW vw_FreePlayersToday AS
SELECT u.user_id, u.name, u.email
FROM   Users u
WHERE  u.role      IN ('player','both')
  AND  u.is_active  = 1
  AND  NOT EXISTS (
           SELECT 1
           FROM   Bookings  b
           JOIN   TimeSlots ts ON ts.slot_id = b.slot_id
           WHERE  b.user_id = u.user_id
             AND  b.date    = CAST(GETDATE() AS DATE)
             AND  b.status  = 'booked'
       )
  AND  NOT EXISTS (
           SELECT 1
           FROM   PlayerAvailability pa
           WHERE  pa.user_id = u.user_id
             AND  pa.date    = CAST(GETDATE() AS DATE)
       );
GO

-- ------------------------------------------------------------
-- vw_CourtDetails  (Arena/Court detail page)
-- Court info + amenities list + aggregated review score.
CREATE OR ALTER VIEW vw_CourtDetails AS
SELECT
    c.court_id,
    c.name,
    c.location,
    c.description, -- No longer grouped, so no error
    u.name AS owner_name,
    -- Amenities Logic
    STUFF((
        SELECT ', ' + ca.amenity
        FROM   CourtAmenities ca
        WHERE  ca.court_id = c.court_id
        FOR XML PATH(''), TYPE).value('.','NVARCHAR(MAX)')
    , 1, 2, '') AS amenities,
    stats.avg_rating,
    stats.review_count
FROM Courts c
JOIN Users u ON u.user_id = c.owner_id
LEFT JOIN (
    -- Aggregate reviews in a subquery to avoid grouping the main description
    SELECT 
        court_id, 
        AVG(CAST(rating AS FLOAT)) AS avg_rating, 
        COUNT(review_id) AS review_count
    FROM CourtReviews
    GROUP BY court_id
) stats ON stats.court_id = c.court_id
WHERE c.is_active = 1;

-- ============================================================
-- SECTION 4: TRIGGERS
-- ============================================================

-- ------------------------------------------------------------
-- tr_PreventDoubleBooking  (INSTEAD OF INSERT on Bookings)
-- v2: checks only Bookings table (TimeSlots has no status).
-- ------------------------------------------------------------
CREATE OR ALTER TRIGGER tr_PreventDoubleBooking
ON Bookings
INSTEAD OF INSERT
AS
BEGIN
    SET NOCOUNT ON;

    -- Conflict: another active booking exists for the same slot on the same date
    IF EXISTS (
        SELECT 1
        FROM   inserted  i
        JOIN   Bookings  b ON b.slot_id = i.slot_id
                          AND b.date    = i.date
                          AND b.status  = 'booked'
    )
    BEGIN
        RAISERROR('TRIGGER: Slot is already booked for this date. Insert rejected.', 16, 1);
        RETURN;
    END

    -- Slot does not exist
    IF EXISTS (
        SELECT 1 FROM inserted i
        WHERE NOT EXISTS (
            SELECT 1 FROM TimeSlots ts WHERE ts.slot_id = i.slot_id
        )
    )
    BEGIN
        RAISERROR('TRIGGER: Referenced slot does not exist.', 16, 1);
        RETURN;
    END

    -- Safe to proceed
    INSERT INTO Bookings (user_id, subcourt_id, slot_id, date, amount_paid, status)
    SELECT user_id, subcourt_id, slot_id, date, amount_paid, status
    FROM   inserted;
END;
GO

-- ------------------------------------------------------------
-- tr_AutoReleaseSlot  (AFTER UPDATE on Bookings)
-- v2: nothing to reset in TimeSlots, but we keep this trigger
--     to fire the booking_cancelled notification.
-- ------------------------------------------------------------
CREATE OR ALTER TRIGGER tr_AutoReleaseSlot
ON Bookings
AFTER UPDATE
AS
BEGIN
    SET NOCOUNT ON;

    -- Only act when status transitions to 'cancelled'
    IF EXISTS (
        SELECT 1 FROM inserted i JOIN deleted d ON d.booking_id = i.booking_id
        WHERE i.status = 'cancelled' AND d.status <> 'cancelled'
    )
    BEGIN
        -- Insert a notification to the booking owner
        INSERT INTO Notifications (user_id, type, message, is_read, related_id)
        SELECT i.user_id,
               'booking_cancelled',
               'Your booking has been cancelled and the slot is now free.',
               0,
               i.booking_id
        FROM   inserted i
        JOIN   deleted  d ON d.booking_id = i.booking_id
        WHERE  i.status = 'cancelled'
          AND  d.status <> 'cancelled';
    END
END;
GO

-- ------------------------------------------------------------
-- tr_UpdatePlayerRating  (AFTER INSERT on PlayerReviews)
-- v2: sport-specific — updates only the relevant sport row.
-- ------------------------------------------------------------
CREATE OR ALTER TRIGGER tr_UpdatePlayerRating
ON PlayerReviews
AFTER INSERT
AS
BEGIN
    SET NOCOUNT ON;

    -- Recalculate average per reviewed_user per sport
    -- (join through Matches -> SubCourts to find sport_id)
    UPDATE ps
    SET    ps.rating = new_stats.avg_rating
    FROM   PlayerSports ps
    INNER JOIN (
        SELECT
            pr.reviewed_user_id,
            sc.sport_id,
            AVG(CAST(pr.rating AS FLOAT)) AS avg_rating
        FROM  PlayerReviews pr
        JOIN  Matches   m  ON m.match_id    = pr.match_id
        JOIN  SubCourts sc ON sc.subcourt_id = m.subcourt_id
        WHERE pr.reviewed_user_id IN (SELECT reviewed_user_id FROM inserted)
        GROUP BY pr.reviewed_user_id, sc.sport_id
    ) AS new_stats
      ON  ps.user_id  = new_stats.reviewed_user_id
      AND ps.sport_id = new_stats.sport_id;
END;
GO

-- ------------------------------------------------------------
-- tr_EnforceTournamentCapacity  (AFTER INSERT on TournamentParticipants)
-- Rolls back if the new row pushes participation over max_teams.
-- ------------------------------------------------------------
CREATE OR ALTER TRIGGER tr_EnforceTournamentCapacity
ON TournamentParticipants
AFTER INSERT
AS
BEGIN
    SET NOCOUNT ON;

    IF EXISTS (
        SELECT 1
        FROM   Tournaments t
        JOIN (
            SELECT tournament_id, COUNT(*) AS current_count
            FROM   TournamentParticipants
            GROUP BY tournament_id
        ) tp ON tp.tournament_id = t.tournament_id
        WHERE  tp.tournament_id  IN (SELECT tournament_id FROM inserted)
          AND  tp.current_count  > t.max_teams
    )
    BEGIN
        RAISERROR('TOURNAMENT_FULL: Maximum team capacity has been reached.', 16, 1);
        ROLLBACK TRANSACTION;
    END
END;
GO

-- ============================================================
-- SECTION 5: HELPER / UTILITY QUERIES
-- (not views — meant to be called with parameters from the app)
-- ============================================================

-- ------------------------------------------------------------
-- Get all court reviews for a specific court (detail page)
-- Replace @court_id with a parameter in sp or inline SQL.
-- ------------------------------------------------------------
-- SELECT u.name AS reviewer, cr.rating, cr.comment, cr.review_id
-- FROM   CourtReviews cr
-- JOIN   Users        u  ON u.user_id = cr.user_id
-- WHERE  cr.court_id = @court_id
-- ORDER  BY cr.review_id DESC;

-- ------------------------------------------------------------
-- Availability search with filters (location + sport)
-- ------------------------------------------------------------
-- SELECT * FROM vw_AvailableCourts
-- WHERE  day_of_week = FORMAT(@date, 'ddd')
--   AND  (@location IS NULL OR location LIKE '%' + @location + '%')
--   AND  (@sport    IS NULL OR sport_name = @sport)
--   AND  NOT EXISTS (
--            SELECT 1 FROM Bookings b
--            WHERE b.slot_id = slot_id AND b.date = @date AND b.status='booked');

-- ------------------------------------------------------------
-- Sent challenges for a team
-- ------------------------------------------------------------
-- SELECT * FROM Challenges WHERE challenger_team_id = @team_id ORDER BY date DESC;

-- ------------------------------------------------------------
-- Incoming challenges for a team
-- ------------------------------------------------------------
-- SELECT * FROM Challenges WHERE opponent_team_id = @team_id ORDER BY date DESC;

-- ============================================================
-- SECTION 6: SEED DATA
-- ============================================================

-- 1. Users (Admins, Owners, and Players)
INSERT INTO Users (name, email, password, role, is_active) VALUES
('Super Admin', 'admin@quickcourt.com', 'hash_admin_123', 'admin', 1),
('John Owner', 'john@courts.com', 'hash_owner_123', 'owner', 1),
('Sarah Owner', 'sarah@arena.com', 'hash_owner_456', 'owner', 1),
('Mike Player', 'mike@gmail.com', 'hash_mike_789', 'both', 1),
('Elena Sporty', 'elena@yahoo.com', 'hash_elena_000', 'player', 1),
('David Beckham', 'david@beckham.com', 'hash_david_111', 'player', 1);
GO

-- 1. SPORTS
INSERT INTO Sports (sport_name) VALUES ('Football'), ('Cricket'), ('Tennis'), ('Badminton'), ('Padel');

-- 2. USERS (Includes Muhammad Saad as Captain)
INSERT INTO Users (name, email, password, role) VALUES 
('Muhammad Saad', 'saad@arenasync.pk', 'Pass123!', 'both'), -- ID 1
('Sajjad Abbas', 'sajjad@arenasync.pk', 'Pass123!', 'player'), -- ID 2
('Shahzaib Shoaib', 'shahzaib@arenasync.pk', 'Pass123!', 'player'), -- ID 3
('Ali Hassan', 'ali@arenasync.pk', 'Pass123!', 'player'), -- ID 4
('Umar Farooq', 'umar@arenasync.pk', 'Pass123!', 'player'), -- ID 5
('DHA Manager', 'owner.dha@arenasync.pk', 'Pass123!', 'owner'), -- ID 6
('Gulberg Manager', 'owner.gulberg@arenasync.pk', 'Pass123!', 'owner'); -- ID 7

-- 3. PLAYER STATS (Matched to your Rankings UI)
INSERT INTO PlayerSports (user_id, sport_id, rating, matches_played, wins, losses) VALUES 
(1, 1, 4.9, 20, 18, 2), (2, 1, 4.7, 20, 18, 2), 
(3, 1, 4.5, 20, 18, 2), (4, 1, 4.8, 20, 18, 2), (5, 1, 4.3, 20, 18, 2);

-- 4. COURTS & AMENITIES (NEW: Dynamic Tags)
INSERT INTO Courts (owner_id, name, location, description) VALUES 
(6, 'Arena X', 'DHA Phase 5 - Lahore', 'Premium facility with professional-grade surface.'),
(7, 'Green Field', 'Gulberg III - Lahore', 'Full size Cricket Ground with floodlights.'),
(6, 'Sky Turf', 'Model Town - Lahore', 'Rooftop Football arena.');

INSERT INTO CourtAmenities (court_id, amenity) VALUES 
(1, 'Floodlights'), (1, 'Parking'), (1, 'Changing Rooms'), (1, 'First Aid'),
(2, 'Floodlights'), (2, 'Refreshments'), (2, 'Security'),
(3, 'Rooftop View'), (3, 'Parking');

-- 5. SUBCOURTS
INSERT INTO SubCourts (court_id, sport_id, price_per_hour) VALUES 
(1, 1, 2000.00), -- Arena X (Football)
(2, 2, 1800.00), -- Green Field (Cricket)
(3, 1, 2500.00); -- Sky Turf (Football)

-- 6. TIME SLOTS (NEW: Peak Hour Logic)
-- Wednesday Evening Slots for Arena X (SubCourt 1)
INSERT INTO TimeSlots (subcourt_id, day_of_week, start_time, end_time, is_peak, peak_surcharge_pct) VALUES 
(1, 'Wed', '18:00', '19:00', 0, 0.00),
(1, 'Wed', '19:00', '20:00', 1, 20.00), -- Peak: +20%
(1, 'Wed', '20:00', '21:00', 1, 20.00); -- Peak: +20%

-- 7. TEAMS
INSERT INTO Teams (name, created_by) VALUES ('Thunder Hawks', 1), ('Storm Riders', 2), ('Iron Claws', 3);
INSERT INTO TeamMembers (team_id, user_id) VALUES (1, 1), (1, 2), (1, 3), (1, 4), (1, 5);

-- 8. BOOKINGS (NEW: Amount Paid reflects pricing logic)
INSERT INTO Bookings (user_id, subcourt_id, slot_id, date, amount_paid, status) VALUES 
(1, 1, 1, '2026-05-20', 2000.00, 'booked'),    -- Standard
(1, 1, 2, '2026-05-20', 2400.00, 'booked'),    -- Peak (2000 + 20%)
(1, 3, 1, '2026-05-10', 2500.00, 'completed'); -- Past

-- 9. CHALLENGES
INSERT INTO Challenges (challenger_team_id, opponent_team_id, subcourt_id, date, time, status) VALUES 
(2, 1, 1, '2026-05-18', '20:00:00', 'pending'), -- Incoming from Storm Riders
(1, 3, 1, '2026-05-25', '19:00:00', 'pending'); -- Sent to Iron Claws

-- 10. NOTIFICATIONS (NEW: Populates your Inbox UI)
INSERT INTO Notifications (user_id, type, message, is_read, related_id) VALUES 
(1, 'booking_confirmed', 'Booking at Arena X confirmed - May 20 at 7PM', 0, 1),
(1, 'challenge_received', 'Iron Claws sent you a challenge - May 21 at Net Zone', 0, 2),
(1, 'rating_received', '5-star sportsmanship rating from Storm Riders', 1, NULL);

-- 11. REVIEWS
INSERT INTO CourtReviews (user_id, court_id, booking_id, rating, comment) VALUES 
(2, 1, NULL, 5, 'Best turf in the area. Floodlights are excellent!');

PRINT 'Enhanced Seed Data for ArenaSync successfully inserted.';