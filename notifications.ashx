<%@ WebHandler Language="C#" Class="NotificationsHandler" %>
using System;
using System.Data;
using System.Text;
using System.Web;
using QuickCourt.DAL;

public class NotificationsHandler : IHttpHandler, System.Web.SessionState.IRequiresSessionState
{
    public void ProcessRequest(HttpContext ctx)
    {
        ctx.Response.ContentType = "application/json";
        ctx.Response.Headers.Add("Access-Control-Allow-Origin",  "*");
        ctx.Response.Headers.Add("Access-Control-Allow-Methods", "GET,POST,OPTIONS");
        ctx.Response.Headers.Add("Access-Control-Allow-Headers", "Content-Type");

        if (ctx.Request.HttpMethod == "OPTIONS") { ctx.Response.StatusCode = 200; return; }

        try
        {
            if (!int.TryParse(ctx.Request.QueryString["user_id"], out int userId))
                userId = 1;

            // ?count=1  →  return unread count only (for bell badge)
            if (ctx.Request.QueryString["count"] == "1")
            {
                int unread = DatabaseHelper.GetUnreadNotificationCount(userId);
                ctx.Response.Write("{\"unread\":" + unread + "}");
                return;
            }

            // Mark as read if ?mark_read=notif_id
            if (int.TryParse(ctx.Request.QueryString["mark_read"], out int notifId))
            {
                DatabaseHelper.MarkNotificationRead(notifId);
                ctx.Response.Write("{\"success\":true}");
                return;
            }

            // Return all notifications, split into today/earlier
            DataTable dt   = DatabaseHelper.GetNotifications(userId);
            var today      = new StringBuilder("[");
            var earlier    = new StringBuilder("[");
            bool firstT    = true, firstE = true;

            foreach (DataRow row in dt.Rows)
            {
                DateTime created = row["created_at"] != DBNull.Value
                    ? Convert.ToDateTime(row["created_at"]) : DateTime.MinValue;

                var sb = created.Date == DateTime.Today ? today : earlier;
                ref bool first = ref (created.Date == DateTime.Today ? ref firstT : ref firstE);

                if (!first) sb.Append(",");
                first = false;

                sb.Append("{");
                sb.Append("\"id\":"        + row["notification_id"] + ",");
                sb.Append("\"type\":\""    + Esc(row["type"].ToString()) + "\",");
                sb.Append("\"message\":\"" + Esc(row["message"].ToString()) + "\",");
                sb.Append("\"is_read\":"   + (row["is_read"].ToString() == "True" ? "true":"false") + ",");
                sb.Append("\"created_at\":\"" + created.ToString("yyyy-MM-dd HH:mm") + "\"");
                sb.Append("}");
            }

            today.Append("]");
            earlier.Append("]");

            ctx.Response.Write("{\"today\":"   + today.ToString()
                             + ",\"earlier\":" + earlier.ToString() + "}");
        }
        catch (Exception ex)
        {
            ctx.Response.StatusCode = 500;
            ctx.Response.Write("{\"error\":\"" + Esc(ex.Message) + "\"}");
        }
    }

    private static string Esc(string s) =>
        s?.Replace("\\","\\\\").Replace("\"","\\\"").Replace("\n"," ").Replace("\r","") ?? "";

    public bool IsReusable => false;
}
