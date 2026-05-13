<%@ Page Title="Login" Language="C#" MasterPageFile="~/Site.Master"
    AutoEventWireup="true" CodeBehind="Login.aspx.cs" Inherits="QuickCourt.Login" %>

<asp:Content ID="HeadContent" ContentPlaceHolderID="HeadContent" runat="server">
    <style>
        .login-wrap {
            min-height: 100vh;
            display: flex;
            align-items: center;
            justify-content: center;
            background: #0d1117;
            padding: 40px 16px;
        }
        .login-card {
            background: #161b22;
            border: 1px solid #30363d;
            border-radius: 12px;
            padding: 40px;
            width: 100%;
            max-width: 400px;
        }
        .login-card h1 {
            color: #1db954;
            font-size: 2rem;
            text-align: center;
            margin-bottom: 8px;
        }
        .login-card p.sub {
            color: #8b949e;
            text-align: center;
            margin-bottom: 28px;
            font-size: 0.9rem;
        }
        .form-group {
            margin-bottom: 20px;
        }
        .form-group label {
            display: block;
            color: #c9d1d9;
            font-size: 0.875rem;
            margin-bottom: 6px;
        }
        .form-group .field {
            width: 100%;
            background: #0d1117;
            border: 1px solid #30363d;
            border-radius: 6px;
            color: #c9d1d9;
            padding: 10px 14px;
            font-size: 0.95rem;
            box-sizing: border-box;
            transition: border-color 0.2s;
        }
        .form-group .field:focus {
            outline: none;
            border-color: #1db954;
        }
        .validator-msg {
            color: #f85149;
            font-size: 0.8rem;
            margin-top: 4px;
            display: block;
        }
        .btn-login {
            width: 100%;
            background: #1db954;
            color: #000;
            border: none;
            border-radius: 6px;
            padding: 12px;
            font-size: 1rem;
            font-weight: 600;
            cursor: pointer;
            transition: background 0.2s;
        }
        .btn-login:hover { background: #1ed760; }
        .error-panel {
            background: #3d1f1f;
            border: 1px solid #f85149;
            border-radius: 6px;
            color: #f85149;
            padding: 10px 14px;
            margin-bottom: 16px;
            font-size: 0.875rem;
        }
        .signup-link {
            text-align: center;
            color: #8b949e;
            font-size: 0.875rem;
            margin-top: 20px;
        }
        .signup-link a { color: #1db954; text-decoration: none; }
    </style>
</asp:Content>

<asp:Content ID="MainContent" ContentPlaceHolderID="MainContent" runat="server">
    <div class="login-wrap">
        <div class="login-card">
            <h1>QUICKCOURT</h1>
            <p class="sub">Sign in to your account</p>

            <!-- Server-side error panel (shown on invalid credentials) -->
            <asp:Panel ID="ErrorPanel" runat="server" Visible="false" CssClass="error-panel">
                <asp:Literal ID="ErrorMessage" runat="server" />
            </asp:Panel>

            <!-- Email -->
            <div class="form-group">
                <label for="EmailBox">Email address</label>
                <asp:TextBox ID="EmailBox" runat="server" TextMode="Email"
                    CssClass="field" placeholder="you@example.com" ClientIDMode="Static" />
                <asp:RequiredFieldValidator ID="rfvEmail" runat="server"
                    ControlToValidate="EmailBox" ValidationGroup="LoginGroup"
                    CssClass="validator-msg" ErrorMessage="Email is required." />
                <asp:RegularExpressionValidator ID="revEmail" runat="server"
                    ControlToValidate="EmailBox" ValidationGroup="LoginGroup"
                    ValidationExpression="^[^@\s]+@[^@\s]+\.[^@\s]+$"
                    CssClass="validator-msg" ErrorMessage="Enter a valid email address." />
            </div>

            <!-- Password -->
            <div class="form-group">
                <label for="PasswordBox">Password</label>
                <asp:TextBox ID="PasswordBox" runat="server" TextMode="Password"
                    CssClass="field" placeholder="••••••••" ClientIDMode="Static" />
                <asp:RequiredFieldValidator ID="rfvPassword" runat="server"
                    ControlToValidate="PasswordBox" ValidationGroup="LoginGroup"
                    CssClass="validator-msg" ErrorMessage="Password is required." />
            </div>

            <!-- Submit -->
            <asp:Button ID="LoginBtn" runat="server" Text="Sign In"
                CssClass="btn-login" ValidationGroup="LoginGroup"
                OnClick="LoginBtn_Click" />

            <div class="signup-link">
                Don't have an account? <a href="Signup.aspx">Sign up</a>
            </div>
        </div>
    </div>
</asp:Content>
