<%@ WebHandler Language="C#" Class="ChallengesHandler" %>
using System;
using System.Collections.Generic;
using System.Data;
using System.Text;
using System.Web;
using System.Web.Script.Serialization;
using QuickCourt.DAL;

public class ChallengesHandler : IHttpHandler, System.Web.SessionState.IRequiresSessionState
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
            string action = ctx.Request.QueryString["action"];

            if (ctx.Request.HttpMethod == "POST")
            {
                string body = new System.IO.StreamReader(ctx.Request.InputStream).ReadToEnd();
                var js  = new JavaScriptSerializer();
                var req = js.Deserialize<Dictionary<string, object>>(body);

                if (action == "send")
                {
                    int challengerTeamId = Convert.ToInt32(req["challenger_team_id"]);
                    int opponentTeamId   = Convert.ToInt32(req["opponent_team_id"]);
                    int subcourtId       = Convert.ToInt32(req["subcourt_id"]);
                    DateTime date        = DateTime.Parse(req["date"].ToString());
                    string time          = req["time"].ToString();

                    var result = DatabaseHelper.IssueChallenge(
                        challengerTeamId, opponentTeamId, subcourtId, date, time);

                    if (result != null)
                        ctx.Response.Write("{\"challenge_id\":" + result["challenge_id"]
                            + ",\"result\":\"" + result["result"] + "\"}");
                    else
                        ctx.Response.Write("{\"error\":\"Challenge failed\"}");
                }
                else if (action == "respond")
                {
                    int    challengeId = Convert.ToInt32(req["challenge_id"]);
                    string resp        = req["action"].ToString();

                    if (resp == "accept")
                    {
                        var result = DatabaseHelper.AcceptChallenge(challengeId);
                        ctx.Response.Write("{\"match_id\":" + result["match_id"]
                            + ",\"result\":\"" + result["result"] + "\"}");
                    }
                    else
                    {
                        DatabaseHelper.RejectChallenge(challengeId);
                        ctx.Response.Write("{\"result\":\"REJECTED\"}");
                    }
                }
                else
                {
                    ctx.Response.Write("{\"error\":\"Unknown action\"}");
                }
            }
            else
            {
                // GET: return sent + incoming challenges for a team
                if (!int.TryParse(ctx.Request.QueryString["team_id"], out int teamId))
                    teamId = 1;

                DataTable sent     = DatabaseHelper.GetSentChallenges(teamId);
                DataTable incoming = DatabaseHelper.GetIncomingChallenges(teamId);

                ctx.Response.Write("{\"sent\":"     + DtToJson(sent)
                                 + ",\"incoming\":" + DtToJson(incoming) + "}");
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
