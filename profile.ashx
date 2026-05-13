<%@ WebHandler Language="C#" Class="ProfileHandler" %>
using System;
using System.Collections.Generic;
using System.Data;
using System.Text;
using System.Web;
using System.Web.Script.Serialization;
using QuickCourt.DAL;

public class ProfileHandler : IHttpHandler, System.Web.SessionState.IRequiresSessionState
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
                // Submit player rating
                string body = new System.IO.StreamReader(ctx.Request.InputStream).ReadToEnd();
                var js  = new JavaScriptSerializer();
                var req = js.Deserialize<Dictionary<string, object>>(body);

                int reviewerId      = Convert.ToInt32(req["reviewer_id"]);
                int reviewedUserId  = Convert.ToInt32(req["reviewed_user_id"]);
                int matchId         = Convert.ToInt32(req["match_id"]);
                int rating          = Convert.ToInt32(req["rating"]);
                string comment      = req.ContainsKey("comment") ? req["comment"].ToString() : "";

                DatabaseHelper.SubmitPlayerRating(reviewerId, reviewedUserId, matchId, rating, comment);
                ctx.Response.Write("{\"success\":true}");
            }
            else
            {
                if (!int.TryParse(ctx.Request.QueryString["user_id"], out int userId))
                    userId = 1;

                DataRow   profile = DatabaseHelper.GetPlayerProfile(userId);
                DataTable matches = DatabaseHelper.GetPlayerMatchHistory(userId);

                var sb = new StringBuilder();
                sb.Append("{\"profile\":");

                if (profile != null)
                {
                    sb.Append("{");
                    foreach (DataColumn col in profile.Table.Columns)
                    {
                        object val = profile[col];
                        sb.Append("\"" + col.ColumnName + "\":");
                        if (val == DBNull.Value)  sb.Append("null");
                        else if (col.DataType == typeof(bool))    sb.Append(val.ToString().ToLower());
                        else if (col.DataType == typeof(int) ||
                                 col.DataType == typeof(decimal) ||
                                 col.DataType == typeof(double) ||
                                 col.DataType == typeof(float))   sb.Append(val.ToString());
                        else sb.Append("\"" + Esc(val.ToString()) + "\"");
                        sb.Append(",");
                    }
                    if (sb[sb.Length-1] == ',') sb.Length--;
                    sb.Append("}");
                }
                else sb.Append("null");

                sb.Append(",\"matches\":" + DtToJson(matches) + "}");
                ctx.Response.Write(sb.ToString());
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
