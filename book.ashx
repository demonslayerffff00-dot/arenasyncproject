<%@ WebHandler Language="C#" Class="BookHandler" %>
using System;
using System.Collections.Generic;
using System.Web;
using System.Web.Script.Serialization;
using QuickCourt.DAL;

public class BookHandler : IHttpHandler, System.Web.SessionState.IRequiresSessionState
{
    public void ProcessRequest(HttpContext ctx)
    {
        ctx.Response.ContentType = "application/json";
        ctx.Response.Headers.Add("Access-Control-Allow-Origin",  "*");
        ctx.Response.Headers.Add("Access-Control-Allow-Methods", "POST,OPTIONS");
        ctx.Response.Headers.Add("Access-Control-Allow-Headers", "Content-Type");

        if (ctx.Request.HttpMethod == "OPTIONS") { ctx.Response.StatusCode = 200; return; }

        try
        {
            string body = new System.IO.StreamReader(ctx.Request.InputStream).ReadToEnd();
            var js  = new JavaScriptSerializer();
            var req = js.Deserialize<Dictionary<string, object>>(body);

            int      userId     = Convert.ToInt32(req["user_id"]);
            int      subcourtId = Convert.ToInt32(req["subcourt_id"]);
            int      slotId     = Convert.ToInt32(req["slot_id"]);
            DateTime date       = DateTime.Parse(req["date"].ToString());

            var result = DatabaseHelper.CreateBooking(userId, subcourtId, slotId, date);

            if (result != null)
            {
                ctx.Response.Write("{\"booking_id\":"  + result["booking_id"]
                    + ",\"amount\":"    + result["amount_charged"]
                    + ",\"pricing\":\"" + result["pricing"] + "\"}");
            }
            else
            {
                ctx.Response.Write("{\"error\":\"Booking failed\"}");
            }
        }
        catch (Exception ex)
        {
            string msg = ex.Message;
            if (msg.Contains("SLOT_ALREADY_BOOKED") || msg.Contains("DOUBLE_BOOKING"))
                ctx.Response.Write("{\"error\":\"This slot is already booked for that date.\"}");
            else if (msg.Contains("DATE_SLOT_DOW_MISMATCH"))
                ctx.Response.Write("{\"error\":\"The selected date does not match this slot.\"}");
            else
            {
                ctx.Response.StatusCode = 500;
                ctx.Response.Write("{\"error\":\"" + Esc(msg) + "\"}");
            }
        }
    }

    private static string Esc(string s) =>
        s?.Replace("\\","\\\\").Replace("\"","\\\"").Replace("\n"," ").Replace("\r","") ?? "";

    public bool IsReusable => false;
}
