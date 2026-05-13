<%@ Page Title="Profile" Language="C#" MasterPageFile="~/Site.Master"
    AutoEventWireup="true" CodeBehind="Profile.aspx.cs" Inherits="QuickCourt.Player.Profile" %>

<asp:Content ID="MainContent" ContentPlaceHolderID="MainContent" runat="server">
    <div style="padding:80px 40px;text-align:center;min-height:70vh;">
        <h1 style="color:#1db954;font-size:3rem;margin-bottom:12px;">QUICKCOURT</h1>
        <h2 style="color:#c9d1d9;font-size:1.5rem;margin-bottom:8px;">
            Welcome back, <strong><%=Session["name"]%></strong>!
        </h2>
        <p style="color:#8b949e;margin-bottom:4px;">Role: <%=Session["role"]%></p>
        <p style="color:#8b949e;margin-bottom:32px;">Email: <%=Session["email"]%></p>
        <a href="/frontend/ArenaSync_v2_Final__1_.html"
           style="background:#1db954;color:#000;padding:12px 28px;border-radius:8px;
                  text-decoration:none;font-weight:600;font-size:1rem;">
            Open App &rarr;
        </a>
        <br/><br/>
        <a href="/Logout.aspx" style="color:#8b949e;font-size:0.875rem;">Sign Out</a>
    </div>
</asp:Content>
