using System;
using System.Collections.Generic;
using System.Configuration;
using System.Data;
using System.Data.SqlClient;
using System.Security.Cryptography;
using System.Text;

namespace QuickCourt.DAL
{
    // ============================================================
    //  PasswordHelper  — SHA-256 hashing only, no business logic
    // ============================================================
    public static class PasswordHelper
    {
        public static string Hash(string plainText)
        {
            using (SHA256 sha = SHA256.Create())
            {
                byte[] bytes = sha.ComputeHash(Encoding.UTF8.GetBytes(plainText));
                StringBuilder sb = new StringBuilder();
                foreach (byte b in bytes)
                    sb.Append(b.ToString("x2"));
                return sb.ToString();
            }
        }
    }

    // ============================================================
    //  DatabaseHelper  — all DB calls, no business logic
    // ============================================================
    public static class DatabaseHelper
    {
        private static string ConnStr =>
            ConfigurationManager.ConnectionStrings["QuickCourtDB"].ConnectionString;

        // --------------------------------------------------------
        // Auth
        // --------------------------------------------------------
        public static DataRow LoginUser(string email, string hashedPassword)
        {
            using (SqlConnection conn = new SqlConnection(ConnStr))
            {
                SqlCommand cmd = new SqlCommand("sp_LoginUser", conn)
                {
                    CommandType = CommandType.StoredProcedure
                };
                cmd.Parameters.AddWithValue("@email",    email);
                cmd.Parameters.AddWithValue("@password", hashedPassword);
                conn.Open();
                SqlDataAdapter da = new SqlDataAdapter(cmd);
                DataTable dt = new DataTable();
                da.Fill(dt);
                return dt.Rows.Count > 0 ? dt.Rows[0] : null;
            }
        }

        public static DataRow RegisterUser(string name, string email,
                                           string hashedPassword, string role,
                                           int? sportId = null)
        {
            using (SqlConnection conn = new SqlConnection(ConnStr))
            {
                SqlCommand cmd = new SqlCommand("sp_RegisterUser", conn)
                {
                    CommandType = CommandType.StoredProcedure
                };
                cmd.Parameters.AddWithValue("@name",     name);
                cmd.Parameters.AddWithValue("@email",    email);
                cmd.Parameters.AddWithValue("@password", hashedPassword);
                cmd.Parameters.AddWithValue("@role",     role);
                cmd.Parameters.AddWithValue("@sport_id",
                    sportId.HasValue ? (object)sportId.Value : DBNull.Value);
                conn.Open();
                SqlDataAdapter da = new SqlDataAdapter(cmd);
                DataTable dt = new DataTable();
                da.Fill(dt);
                return dt.Rows.Count > 0 ? dt.Rows[0] : null;
            }
        }

        // --------------------------------------------------------
        // Courts
        // --------------------------------------------------------
        public static DataTable SearchCourts(DateTime date, string location, string sport)
        {
            using (SqlConnection conn = new SqlConnection(ConnStr))
            {
                string sql = @"
                    SELECT *
                    FROM   vw_AvailableCourts
                    WHERE  day_of_week = FORMAT(@date, 'ddd')
                      AND  (@location IS NULL OR location LIKE '%' + @location + '%')
                      AND  (@sport    IS NULL OR sport_name = @sport)
                      AND  NOT EXISTS (
                               SELECT 1 FROM Bookings b
                               WHERE  b.slot_id   = slot_id
                                 AND  b.date      = @date
                                 AND  b.status    = 'booked')";

                SqlCommand cmd = new SqlCommand(sql, conn);
                cmd.Parameters.AddWithValue("@date",
                    date == default ? (object)DateTime.Today : date);
                cmd.Parameters.AddWithValue("@location",
                    string.IsNullOrEmpty(location) ? (object)DBNull.Value : location);
                cmd.Parameters.AddWithValue("@sport",
                    string.IsNullOrEmpty(sport) ? (object)DBNull.Value : sport);

                conn.Open();
                SqlDataAdapter da = new SqlDataAdapter(cmd);
                DataTable dt = new DataTable();
                da.Fill(dt);
                return dt;
            }
        }

        public static DataTable GetCourtSlotsToday()
        {
            return ExecuteQuery("SELECT * FROM vw_CourtSlotsToday");
        }

        public static DataRow GetCourtDetails(int courtId)
        {
            using (SqlConnection conn = new SqlConnection(ConnStr))
            {
                SqlCommand cmd = new SqlCommand(
                    "SELECT * FROM vw_CourtDetails WHERE court_id = @id", conn);
                cmd.Parameters.AddWithValue("@id", courtId);
                conn.Open();
                SqlDataAdapter da = new SqlDataAdapter(cmd);
                DataTable dt = new DataTable();
                da.Fill(dt);
                return dt.Rows.Count > 0 ? dt.Rows[0] : null;
            }
        }

        public static DataTable GetCourtReviews(int courtId)
        {
            using (SqlConnection conn = new SqlConnection(ConnStr))
            {
                SqlCommand cmd = new SqlCommand(@"
                    SELECT u.name AS reviewer, cr.rating, cr.comment, cr.review_id
                    FROM   CourtReviews cr
                    JOIN   Users u ON u.user_id = cr.user_id
                    WHERE  cr.court_id = @id
                    ORDER  BY cr.review_id DESC", conn);
                cmd.Parameters.AddWithValue("@id", courtId);
                conn.Open();
                SqlDataAdapter da = new SqlDataAdapter(cmd);
                DataTable dt = new DataTable();
                da.Fill(dt);
                return dt;
            }
        }

        public static DataTable GetAvailableSlotsForCourt(int courtId, DateTime date)
        {
            using (SqlConnection conn = new SqlConnection(ConnStr))
            {
                string sql = @"
                    SELECT ts.slot_id, ts.start_time, ts.end_time,
                           ts.is_peak, ts.peak_surcharge_pct,
                           sc.price_per_hour,
                           sc.subcourt_id,
                           sc.price_per_hour * (1 + ts.peak_surcharge_pct / 100.0) AS effective_price,
                           CASE WHEN EXISTS (
                               SELECT 1 FROM Bookings b
                               WHERE  b.slot_id = ts.slot_id
                                 AND  b.date    = @date
                                 AND  b.status  = 'booked') THEN 1 ELSE 0 END AS is_taken
                    FROM   TimeSlots ts
                    JOIN   SubCourts sc ON sc.subcourt_id = ts.subcourt_id
                    WHERE  sc.court_id   = @courtId
                      AND  ts.day_of_week = FORMAT(@date, 'ddd')";

                SqlCommand cmd = new SqlCommand(sql, conn);
                cmd.Parameters.AddWithValue("@courtId", courtId);
                cmd.Parameters.AddWithValue("@date",    date);
                conn.Open();
                SqlDataAdapter da = new SqlDataAdapter(cmd);
                DataTable dt = new DataTable();
                da.Fill(dt);
                return dt;
            }
        }

        // --------------------------------------------------------
        // Bookings
        // --------------------------------------------------------
        public static DataRow CreateBooking(int userId, int subcourtId, int slotId, DateTime date)
        {
            using (SqlConnection conn = new SqlConnection(ConnStr))
            {
                SqlCommand cmd = new SqlCommand("sp_CreateBooking", conn)
                {
                    CommandType = CommandType.StoredProcedure
                };
                cmd.Parameters.AddWithValue("@user_id",     userId);
                cmd.Parameters.AddWithValue("@subcourt_id", subcourtId);
                cmd.Parameters.AddWithValue("@slot_id",     slotId);
                cmd.Parameters.AddWithValue("@date",        date);
                conn.Open();
                SqlDataAdapter da = new SqlDataAdapter(cmd);
                DataTable dt = new DataTable();
                da.Fill(dt);
                return dt.Rows.Count > 0 ? dt.Rows[0] : null;
            }
        }

        public static DataTable GetUserBookings(int userId, string status)
        {
            using (SqlConnection conn = new SqlConnection(ConnStr))
            {
                string sql = @"
                    SELECT b.booking_id AS id,
                           c.name       AS court,
                           s.sport_name AS sport,
                           b.date,
                           ts.start_time,
                           ts.end_time,
                           b.status,
                           b.amount_paid
                    FROM   Bookings  b
                    JOIN   SubCourts sc ON sc.subcourt_id = b.subcourt_id
                    JOIN   Courts    c  ON c.court_id     = sc.court_id
                    JOIN   Sports    s  ON s.sport_id     = sc.sport_id
                    JOIN   TimeSlots ts ON ts.slot_id     = b.slot_id
                    WHERE  b.user_id = @uid
                      AND  b.status  = @status
                    ORDER  BY b.date DESC";

                SqlCommand cmd = new SqlCommand(sql, conn);
                cmd.Parameters.AddWithValue("@uid",    userId);
                cmd.Parameters.AddWithValue("@status", status);
                conn.Open();
                SqlDataAdapter da = new SqlDataAdapter(cmd);
                DataTable dt = new DataTable();
                da.Fill(dt);
                return dt;
            }
        }

        public static bool CancelBooking(int bookingId, int userId)
        {
            using (SqlConnection conn = new SqlConnection(ConnStr))
            {
                SqlCommand cmd = new SqlCommand("sp_CancelBooking", conn)
                {
                    CommandType = CommandType.StoredProcedure
                };
                cmd.Parameters.AddWithValue("@booking_id", bookingId);
                cmd.Parameters.AddWithValue("@user_id",    userId);
                conn.Open();
                cmd.ExecuteNonQuery();
                return true;
            }
        }

        // --------------------------------------------------------
        // Leaderboard
        // --------------------------------------------------------
        public static DataTable GetTeamLeaderboard()
        {
            return ExecuteQuery("SELECT * FROM vw_TeamLeaderboard");
        }

        public static DataTable GetPlayerProfiles()
        {
            return ExecuteQuery("SELECT * FROM vw_PlayerProfiles");
        }

        public static DataRow GetPlayerProfile(int userId)
        {
            using (SqlConnection conn = new SqlConnection(ConnStr))
            {
                SqlCommand cmd = new SqlCommand(
                    "SELECT * FROM vw_PlayerProfiles WHERE user_id = @id", conn);
                cmd.Parameters.AddWithValue("@id", userId);
                conn.Open();
                SqlDataAdapter da = new SqlDataAdapter(cmd);
                DataTable dt = new DataTable();
                da.Fill(dt);
                return dt.Rows.Count > 0 ? dt.Rows[0] : null;
            }
        }

        public static DataTable GetPlayerMatchHistory(int userId)
        {
            using (SqlConnection conn = new SqlConnection(ConnStr))
            {
                string sql = @"
                    SELECT m.match_id, m.date,
                           t1.name AS team_a, t2.name AS team_b,
                           mr.score, mr.winner_team_id,
                           c.name  AS court
                    FROM   MatchParticipants mp
                    JOIN   Matches    m  ON m.match_id     = mp.match_id
                    LEFT   JOIN MatchResults mr ON mr.match_id = m.match_id
                    JOIN   SubCourts  sc ON sc.subcourt_id = m.subcourt_id
                    JOIN   Courts     c  ON c.court_id     = sc.court_id
                    JOIN   Challenges ch ON ch.challenge_id = m.challenge_id
                    JOIN   Teams      t1 ON t1.team_id      = ch.challenger_team_id
                    JOIN   Teams      t2 ON t2.team_id      = ch.opponent_team_id
                    WHERE  mp.user_id = @uid
                    ORDER  BY m.date DESC";

                SqlCommand cmd = new SqlCommand(sql, conn);
                cmd.Parameters.AddWithValue("@uid", userId);
                conn.Open();
                SqlDataAdapter da = new SqlDataAdapter(cmd);
                DataTable dt = new DataTable();
                da.Fill(dt);
                return dt;
            }
        }

        // --------------------------------------------------------
        // Challenges
        // --------------------------------------------------------
        public static DataTable GetSentChallenges(int teamId)
        {
            using (SqlConnection conn = new SqlConnection(ConnStr))
            {
                string sql = @"
                    SELECT c.challenge_id, t.name AS opponent, c.date, c.time, c.status,
                           co.name AS court
                    FROM   Challenges c
                    JOIN   Teams     t  ON t.team_id      = c.opponent_team_id
                    JOIN   SubCourts sc ON sc.subcourt_id = c.subcourt_id
                    JOIN   Courts    co ON co.court_id    = sc.court_id
                    WHERE  c.challenger_team_id = @tid
                    ORDER  BY c.date DESC";

                SqlCommand cmd = new SqlCommand(sql, conn);
                cmd.Parameters.AddWithValue("@tid", teamId);
                conn.Open();
                SqlDataAdapter da = new SqlDataAdapter(cmd);
                DataTable dt = new DataTable();
                da.Fill(dt);
                return dt;
            }
        }

        public static DataTable GetIncomingChallenges(int teamId)
        {
            using (SqlConnection conn = new SqlConnection(ConnStr))
            {
                string sql = @"
                    SELECT c.challenge_id, t.name AS challenger, c.date, c.time, c.status,
                           co.name AS court
                    FROM   Challenges c
                    JOIN   Teams     t  ON t.team_id      = c.challenger_team_id
                    JOIN   SubCourts sc ON sc.subcourt_id = c.subcourt_id
                    JOIN   Courts    co ON co.court_id    = sc.court_id
                    WHERE  c.opponent_team_id = @tid
                    ORDER  BY c.date DESC";

                SqlCommand cmd = new SqlCommand(sql, conn);
                cmd.Parameters.AddWithValue("@tid", teamId);
                conn.Open();
                SqlDataAdapter da = new SqlDataAdapter(cmd);
                DataTable dt = new DataTable();
                da.Fill(dt);
                return dt;
            }
        }

        public static DataRow IssueChallenge(int challengerTeamId, int opponentTeamId,
                                             int subcourtId, DateTime date, string time)
        {
            using (SqlConnection conn = new SqlConnection(ConnStr))
            {
                SqlCommand cmd = new SqlCommand("sp_IssueChallenge", conn)
                {
                    CommandType = CommandType.StoredProcedure
                };
                cmd.Parameters.AddWithValue("@challenger_team_id", challengerTeamId);
                cmd.Parameters.AddWithValue("@opponent_team_id",   opponentTeamId);
                cmd.Parameters.AddWithValue("@subcourt_id",        subcourtId);
                cmd.Parameters.AddWithValue("@date",               date);
                cmd.Parameters.AddWithValue("@time",               time);
                conn.Open();
                SqlDataAdapter da = new SqlDataAdapter(cmd);
                DataTable dt = new DataTable();
                da.Fill(dt);
                return dt.Rows.Count > 0 ? dt.Rows[0] : null;
            }
        }

        public static DataRow AcceptChallenge(int challengeId)
        {
            using (SqlConnection conn = new SqlConnection(ConnStr))
            {
                SqlCommand cmd = new SqlCommand("sp_AcceptChallenge", conn)
                {
                    CommandType = CommandType.StoredProcedure
                };
                cmd.Parameters.AddWithValue("@challenge_id", challengeId);
                conn.Open();
                SqlDataAdapter da = new SqlDataAdapter(cmd);
                DataTable dt = new DataTable();
                da.Fill(dt);
                return dt.Rows.Count > 0 ? dt.Rows[0] : null;
            }
        }

        public static bool RejectChallenge(int challengeId)
        {
            using (SqlConnection conn = new SqlConnection(ConnStr))
            {
                SqlCommand cmd = new SqlCommand(
                    "UPDATE Challenges SET status='rejected' WHERE challenge_id=@id", conn);
                cmd.Parameters.AddWithValue("@id", challengeId);
                conn.Open();
                cmd.ExecuteNonQuery();
                return true;
            }
        }

        // --------------------------------------------------------
        // Teams
        // --------------------------------------------------------
        public static DataTable GetTeamRoster(int teamId)
        {
            using (SqlConnection conn = new SqlConnection(ConnStr))
            {
                string sql = @"
                    SELECT u.user_id, u.name, u.email,
                           ps.rating, ps.matches_played, ps.wins, ps.losses
                    FROM   TeamMembers tm
                    JOIN   Users       u  ON u.user_id  = tm.user_id
                    LEFT   JOIN PlayerSports ps ON ps.user_id = u.user_id AND ps.sport_id = 1
                    WHERE  tm.team_id = @tid";

                SqlCommand cmd = new SqlCommand(sql, conn);
                cmd.Parameters.AddWithValue("@tid", teamId);
                conn.Open();
                SqlDataAdapter da = new SqlDataAdapter(cmd);
                DataTable dt = new DataTable();
                da.Fill(dt);
                return dt;
            }
        }

        public static DataTable GetFreePlayersToday()
        {
            return ExecuteQuery("SELECT * FROM vw_FreePlayersToday");
        }

        // --------------------------------------------------------
        // Notifications
        // --------------------------------------------------------
        public static DataTable GetNotifications(int userId)
        {
            using (SqlConnection conn = new SqlConnection(ConnStr))
            {
                SqlCommand cmd = new SqlCommand(@"
                    SELECT notification_id, type, message, is_read, created_at
                    FROM   Notifications
                    WHERE  user_id = @uid
                    ORDER  BY created_at DESC", conn);
                cmd.Parameters.AddWithValue("@uid", userId);
                conn.Open();
                SqlDataAdapter da = new SqlDataAdapter(cmd);
                DataTable dt = new DataTable();
                da.Fill(dt);
                return dt;
            }
        }

        public static int GetUnreadNotificationCount(int userId)
        {
            using (SqlConnection conn = new SqlConnection(ConnStr))
            {
                SqlCommand cmd = new SqlCommand(@"
                    SELECT COUNT(*) FROM Notifications
                    WHERE  user_id = @uid AND is_read = 0", conn);
                cmd.Parameters.AddWithValue("@uid", userId);
                conn.Open();
                return (int)cmd.ExecuteScalar();
            }
        }

        public static bool MarkNotificationRead(int notificationId)
        {
            using (SqlConnection conn = new SqlConnection(ConnStr))
            {
                SqlCommand cmd = new SqlCommand("sp_MarkNotificationRead", conn)
                {
                    CommandType = CommandType.StoredProcedure
                };
                cmd.Parameters.AddWithValue("@notification_id", notificationId);
                conn.Open();
                cmd.ExecuteNonQuery();
                return true;
            }
        }

        // --------------------------------------------------------
        // Player Reviews
        // --------------------------------------------------------
        public static bool SubmitPlayerRating(int reviewerId, int reviewedUserId,
                                              int matchId, int rating, string comment = "")
        {
            using (SqlConnection conn = new SqlConnection(ConnStr))
            {
                SqlCommand cmd = new SqlCommand(@"
                    INSERT INTO PlayerReviews
                        (reviewer_id, reviewed_user_id, match_id, rating, comment)
                    VALUES (@rid, @uid, @mid, @rating, @comment)", conn);
                cmd.Parameters.AddWithValue("@rid",     reviewerId);
                cmd.Parameters.AddWithValue("@uid",     reviewedUserId);
                cmd.Parameters.AddWithValue("@mid",     matchId);
                cmd.Parameters.AddWithValue("@rating",  rating);
                cmd.Parameters.AddWithValue("@comment", string.IsNullOrEmpty(comment)
                    ? (object)DBNull.Value : comment);
                conn.Open();
                cmd.ExecuteNonQuery();
                return true;
            }
        }

        // --------------------------------------------------------
        // Sports list (for Signup dropdown)
        // --------------------------------------------------------
        public static DataTable GetSports()
        {
            return ExecuteQuery("SELECT sport_id, sport_name FROM Sports ORDER BY sport_name");
        }

        // --------------------------------------------------------
        // Private helper
        // --------------------------------------------------------
        private static DataTable ExecuteQuery(string sql)
        {
            using (SqlConnection conn = new SqlConnection(ConnStr))
            {
                SqlDataAdapter da = new SqlDataAdapter(sql, conn);
                DataTable dt = new DataTable();
                conn.Open();
                da.Fill(dt);
                return dt;
            }
        }
    }
}
