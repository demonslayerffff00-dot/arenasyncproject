<%@ Page Title="Home" Language="C#" MasterPageFile="~/Site.Master"
    AutoEventWireup="true" CodeBehind="Default.aspx.cs" Inherits="QuickCourt.Default" %>

<asp:Content ID="MainContent" ContentPlaceHolderID="MainContent" runat="server">
    <div style="padding:80px 40px;text-align:center;min-height:70vh;">
        <h1 style="color:#1db954;font-size:3.5rem;margin-bottom:16px;">QUICKCOURT</h1>
        <p style="color:#c9d1d9;font-size:1.25rem;margin-bottom:32px;">
            Book sports courts. Challenge teams. Climb the leaderboard.
        </p>
        <% if (Session["user_id"] == null) { %>
            <a href="/Login.aspx"
               style="background:#1db954;color:#000;padding:12px 28px;border-radius:8px;
                      text-decoration:none;font-weight:600;font-size:1rem;margin-right:8px;">
                Sign In
            </a>
            <a href="/Signup.aspx"
               style="background:transparent;color:#1db954;padding:12px 28px;border-radius:8px;
                      text-decoration:none;font-weight:600;font-size:1rem;
                      border:1px solid #1db954;">
                Create Account
            </a>
        <% } else { %>
            <a href="/frontend/ArenaSync_v2_Final__1_.html"
               style="background:#1db954;color:#000;padding:12px 28px;border-radius:8px;
                      text-decoration:none;font-weight:600;font-size:1rem;">
                Open App &rarr;
            </a>
        <% } %>
    </div>
</asp:Content>
