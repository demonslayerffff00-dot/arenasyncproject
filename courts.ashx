<%@ WebHandler Language="C#" Class="CourtsHandler" %>
using System;
using System.Data;
using System.Text;
using System.Web;
using QuickCourt.DAL;

public class CourtsHandler : IHttpHandler
{
    public void ProcessRequest(HttpContext ctx)
    {
        ctx.Response.ContentType = "application/json";
        ctx.Response.Headers.Add("Access-Control-Allow-Origin",  "*");
        ctx.Response.Headers.Add("Access-Control-Allow-Methods", "GET,OPTIONS");

        if (ctx.Request.HttpMethod == "OPTIONS") { ctx.Response.StatusCode = 200; return; }

        try
        {
            string location = ctx.Request.QueryString["location"];
            string sport    = ctx.Request.QueryString["sport"];
            string dateStr  = ctx.Request.QueryString["date"];
            DateTime date   = string.IsNullOrEmpty(dateStr)
                ? DateTime.Today : DateTime.Parse(dateStr);

            DataTable dt = DatabaseHelper.SearchCourts(date, location, sport);

            var sb = new StringBuilder("[");
            bool first = true;
            foreach (DataRow row in dt.Rows)
            {
                if (!first) sb.Append(",");
                first = false;
                // Map vw_AvailableCourts columns to what the React frontend expects
                sb.Append("{");
                sb.Append("\"id\":"      + row["court_id"]       + ",");
                sb.Append("\"name\":\""  + Esc(row["court_name"]) + "\",");
                sb.Append("\"loc\":\""   + Esc(row["location"])   + "\",");
                sb.Append("\"sport\":\"" + Esc(row["sport_name"]) + "\",");
                sb.Append("\"price\":"   + row["effective_price"] + ",");
                sb.Append("\"peak\":"    + (row["is_peak"].ToString() == "True" ? "true":"false") + ",");
                sb.Append("\"rating\":"  + (row.Table.Columns.Contains("avg_rating") && row["avg_rating"] != DBNull.Value ? row["avg_rating"].ToString() : "4.5") + ",");
                sb.Append("\"slots\":"   + (row.Table.Columns.Contains("available_slots") && row["available_slots"] != DBNull.Value ? row["available_slots"].ToString() : "5") + ",");
                sb.Append("\"subcourt_id\":" + (row.Table.Columns.Contains("subcourt_id") ? row["subcourt_id"].ToString() : "1"));
                sb.Append("}");
            }
            sb.Append("]");
            ctx.Response.Write(sb.ToString());
        }
        catch (Exception ex)
        {
            ctx.Response.StatusCode = 500;
            ctx.Response.Write("{\"error\":\"" + Esc(ex.Message) + "\"}");
        }
    }

    private static string Esc(object o) =>
        o?.ToString().Replace("\\","\\\\").Replace("\"","\\\"") ?? "";

    public bool IsReusable => false;
}
