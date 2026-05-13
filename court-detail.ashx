<%@ WebHandler Language="C#" Class="CourtDetailHandler" %>
using System;
using System.Data;
using System.Text;
using System.Web;
using QuickCourt.DAL;

public class CourtDetailHandler : IHttpHandler
{
    public void ProcessRequest(HttpContext ctx)
    {
        ctx.Response.ContentType = "application/json";
        ctx.Response.Headers.Add("Access-Control-Allow-Origin", "*");
        ctx.Response.Headers.Add("Access-Control-Allow-Methods", "GET,OPTIONS");

        if (ctx.Request.HttpMethod == "OPTIONS") { ctx.Response.StatusCode = 200; return; }

        try
        {
            if (!int.TryParse(ctx.Request.QueryString["id"], out int courtId))
            { ctx.Response.Write("{\"error\":\"Missing court id\"}"); return; }

            string dateStr = ctx.Request.QueryString["date"];
            DateTime date  = string.IsNullOrEmpty(dateStr)
                ? DateTime.Today : DateTime.Parse(dateStr);

            DataRow  detail  = DatabaseHelper.GetCourtDetails(courtId);
            DataTable slots  = DatabaseHelper.GetAvailableSlotsForCourt(courtId, date);
            DataTable reviews = DatabaseHelper.GetCourtReviews(courtId);

            var sb = new StringBuilder();
            sb.Append("{\"court\":");

            if (detail != null)
            {
                sb.Append("{");
                foreach (DataColumn col in detail.Table.Columns)
                {
                    object val = detail[col];
                    sb.Append("\"" + col.ColumnName + "\":");
                    if (val == DBNull.Value) sb.Append("null");
                    else if (col.DataType == typeof(bool))   sb.Append(val.ToString().ToLower());
                    else if (col.DataType == typeof(int) ||
                             col.DataType == typeof(decimal) ||
                             col.DataType == typeof(double) ||
                             col.DataType == typeof(float))  sb.Append(val.ToString());
                    else sb.Append("\"" + Esc(val.ToString()) + "\"");
                    sb.Append(",");
                }
                if (sb[sb.Length-1] == ',') sb.Length--;
                sb.Append("}");
            }
            else sb.Append("null");

            sb.Append(",\"slots\":" + DtToJson(slots));
            sb.Append(",\"reviews\":" + DtToJson(reviews));
            sb.Append("}");

            ctx.Response.Write(sb.ToString());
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
                if (val == DBNull.Value) sb.Append("null");
                else if (col.DataType == typeof(bool))   sb.Append(val.ToString().ToLower());
                else if (col.DataType == typeof(int) ||
                         col.DataType == typeof(decimal) ||
                         col.DataType == typeof(double)  ||
                         col.DataType == typeof(float))  sb.Append(val.ToString());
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
