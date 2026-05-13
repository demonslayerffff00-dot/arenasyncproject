<%@ WebHandler Language="C#" Class="BookingsHandler" %>
using System;
using System.Collections.Generic;
using System.Data;
using System.Text;
using System.Web;
using System.Web.Script.Serialization;
using QuickCourt.DAL;

public class BookingsHandler : IHttpHandler, System.Web.SessionState.IRequiresSessionState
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
            if (ctx.Request.HttpMethod == "POST")
            {
                // Cancel booking
                string body = new System.IO.StreamReader(ctx.Request.InputStream).ReadToEnd();
                var js      = new JavaScriptSerializer();
                var req     = js.Deserialize<Dictionary<string, object>>(body);
                int bookingId = Convert.ToInt32(req["booking_id"]);
                int userId    = Convert.ToInt32(req["user_id"]);
                DatabaseHelper.CancelBooking(bookingId, userId);
                ctx.Response.Write("{\"success\":true}");
            }
            else
            {
                // GET: return user's bookings by status
                if (!int.TryParse(ctx.Request.QueryString["user_id"], out int userId))
                    userId = 1;
                string status = ctx.Request.QueryString["status"] ?? "booked";

                DataTable dt = DatabaseHelper.GetUserBookings(userId, status);
                ctx.Response.Write(DtToJson(dt));
            }
        }
        catch (Exception ex)
        {
            ctx.Response.StatusCode = 500;
            ctx.Response.Write("{\"error\":\"" + Esc(ex.Message) + "\"}");
        }
    }

    private static string DtToJson(DataTable dt)
    {
        var sb = new StringBuilder("[");
        foreach (DataRow row in dt.Rows)
        {
            sb.Append("{");
            foreach (DataColumn col in dt.Columns)
            {
                object val = row[col];
                sb.Append("\"" + col.ColumnName + "\":");
                if (val == DBNull.Value)  sb.Append("null");
                else if (col.DataType == typeof(bool))    sb.Append(val.ToString().ToLower());
                else if (col.DataType == typeof(int) ||
                         col.DataType == typeof(decimal) ||
                         col.DataType == typeof(double))  sb.Append(val.ToString());
                else sb.Append("\"" + Esc(val.ToString()) + "\"");
                sb.Append(",");
            }
            if (sb[sb.Length-1] == ',') sb.Length--;
            sb.Append("},");
        }
        if (sb[sb.Length-1] == ',') sb.Length--;
        sb.Append("]");
        return sb.ToString();
    }

    private static string Esc(string s) =>
        s?.Replace("\\","\\\\").Replace("\"","\\\"").Replace("\n"," ").Replace("\r","") ?? "";

    public bool IsReusable => false;
}
