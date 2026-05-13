<%@ WebHandler Language="C#" Class="AuthHandler" %>
using System;
using System.Collections.Generic;
using System.Web;
using System.Web.Script.Serialization;
using QuickCourt.DAL;

public class AuthHandler : IHttpHandler, System.Web.SessionState.IRequiresSessionState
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
            string body = new System.IO.StreamReader(ctx.Request.InputStream).ReadToEnd();
            var js      = new JavaScriptSerializer();
            var req     = js.Deserialize<Dictionary<string, string>>(body);

            string email  = req["email"];
            string hashed = PasswordHelper.Hash(req["password"]);
            var user      = DatabaseHelper.LoginUser(email, hashed);

            if (user != null)
            {
                ctx.Session["user_id"] = user["user_id"].ToString();
                ctx.Session["name"]    = user["name"].ToString();
                ctx.Session["email"]   = user["email"].ToString();
                ctx.Session["role"]    = user["role"].ToString();

                ctx.Response.Write("{\"success\":true,\"user_id\":"  + user["user_id"]
                    + ",\"name\":\""  + Escape(user["name"].ToString())
                    + "\",\"role\":\"" + user["role"].ToString() + "\"}");
            }
            else
            {
                ctx.Response.Write("{\"success\":false,\"error\":\"Invalid credentials\"}");
            }
        }
        catch (Exception ex)
        {
            ctx.Response.StatusCode = 500;
            ctx.Response.Write("{\"success\":false,\"error\":\"" + Escape(ex.Message) + "\"}");
        }
    }

    private static string Escape(string s) =>
        s?.Replace("\\","\\\\").Replace("\"","\\\"").Replace("\n"," ").Replace("\r","") ?? "";

    public bool IsReusable => false;
}
