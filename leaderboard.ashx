<%@ WebHandler Language="C#" Class="LeaderboardHandler" %>
using System;
using System.Data;
using System.Text;
using System.Web;
using QuickCourt.DAL;

public class LeaderboardHandler : IHttpHandler
{
    public void ProcessRequest(HttpContext ctx)
    {
        ctx.Response.ContentType = "application/json";
        ctx.Response.Headers.Add("Access-Control-Allow-Origin", "*");
        ctx.Response.Headers.Add("Access-Control-Allow-Methods", "GET,OPTIONS");

        if (ctx.Request.HttpMethod == "OPTIONS") { ctx.Response.StatusCode = 200; return; }

        try
        {
            DataTable teams   = DatabaseHelper.GetTeamLeaderboard();
            DataTable players = DatabaseHelper.GetPlayerProfiles();

            ctx.Response.Write("{\"teams\":"   + DtToJson(teams)
                             + ",\"players\":" + DtToJson(players) + "}");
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
                         col.DataType == typeof(long) ||
                         col.DataType == typeof(decimal) ||
                         col.DataType == typeof(double) ||
                         col.DataType == typeof(float))   sb.Append(val.ToString());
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
