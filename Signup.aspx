<%@ Page Title="Sign Up" Language="C#" MasterPageFile="~/Site.Master"
    AutoEventWireup="true" CodeBehind="Signup.aspx.cs" Inherits="QuickCourt.Signup" %>

<asp:Content ID="HeadContent" ContentPlaceHolderID="HeadContent" runat="server">
    <style>
        .signup-wrap {
            min-height: 100vh;
            display: flex;
            align-items: center;
            justify-content: center;
            background: #0d1117;
            padding: 40px 16px;
        }
        .signup-card {
            background: #161b22;
            border: 1px solid #30363d;
            border-radius: 12px;
            padding: 40px;
            width: 100%;
            max-width: 460px;
        }
        .signup-card h1 { color: #1db954; font-size: 1.8rem; text-align: center; margin-bottom: 4px; }
        .signup-card p.sub { color: #8b949e; text-align: center; margin-bottom: 24px; font-size: 0.875rem; }
        .form-group { margin-bottom: 18px; }
        .form-group label { display: block; color: #c9d1d9; font-size: 0.875rem; margin-bottom: 5px; }
        .field {
            width: 100%; background: #0d1117; border: 1px solid #30363d;
            border-radius: 6px; color: #c9d1d9; padding: 10px 14px;
            font-size: 0.9rem; box-sizing: border-box; transition: border-color 0.2s;
        }
        .field:focus { outline: none; border-color: #1db954; }
        select.field { appearance: none; }
        .validator-msg { color: #f85149; font-size: 0.78rem; margin-top: 3px; display: block; }
        .strength-bar-wrap { margin-top: 6px; height: 4px; background: #30363d; border-radius: 2px; }
        .strength-bar { height: 4px; border-radius: 2px; width: 0; transition: width 0.3s, background 0.3s; }
        .strength-label { color: #8b949e; font-size: 0.75rem; margin-top: 3px; }
        .btn-signup {
            width: 100%; background: #1db954; color: #000; border: none;
            border-radius: 6px; padding: 12px; font-size: 1rem;
            font-weight: 600; cursor: pointer; transition: background 0.2s;
        }
        .btn-signup:hover { background: #1ed760; }
        .error-panel {
            background: #3d1f1f; border: 1px solid #f85149; border-radius: 6px;
            color: #f85149; padding: 10px 14px; margin-bottom: 14px; font-size: 0.875rem;
        }
        .success-panel {
            background: #1a3a1a; border: 1px solid #1db954; border-radius: 6px;
            color: #1db954; padding: 10px 14px; margin-bottom: 14px; font-size: 0.875rem;
        }
        .login-link { text-align: center; color: #8b949e; font-size: 0.875rem; margin-top: 18px; }
        .login-link a { color: #1db954; text-decoration: none; }
        .checkbox-row { display: flex; align-items: flex-start; gap: 10px; }
        .checkbox-row input[type=checkbox] { margin-top: 3px; accent-color: #1db954; }
        .checkbox-row label { color: #8b949e; font-size: 0.85rem; line-height: 1.4; }
        #sport-group { display: none; }
    </style>
</asp:Content>

<asp:Content ID="MainContent" ContentPlaceHolderID="MainContent" runat="server">
    <div class="signup-wrap">
        <div class="signup-card">
            <h1>QUICKCOURT</h1>
            <p class="sub">Create your account</p>

            <asp:Panel ID="ErrorPanel"   runat="server" Visible="false" CssClass="error-panel">
                <asp:Literal ID="ErrorMessage" runat="server" />
            </asp:Panel>
            <asp:Panel ID="SuccessPanel" runat="server" Visible="false" CssClass="success-panel">
                Account created! <a href="Login.aspx" style="color:#1db954;">Sign in</a>
            </asp:Panel>

            <!-- Full Name -->
            <div class="form-group">
                <label>Full Name</label>
                <asp:TextBox ID="NameBox" runat="server" CssClass="field" placeholder="Muhammad Ali" />
                <asp:RequiredFieldValidator runat="server" ControlToValidate="NameBox"
                    ValidationGroup="SignupGroup" CssClass="validator-msg"
                    ErrorMessage="Full name is required." />
                <asp:RegularExpressionValidator runat="server" ControlToValidate="NameBox"
                    ValidationGroup="SignupGroup" CssClass="validator-msg"
                    ValidationExpression="^[A-Za-z\s]{2,100}$"
                    ErrorMessage="Name must be letters only, 2–100 characters." />
            </div>

            <!-- Email -->
            <div class="form-group">
                <label>Email Address</label>
                <asp:TextBox ID="EmailBox" runat="server" TextMode="Email"
                    CssClass="field" placeholder="you@example.com" />
                <asp:RequiredFieldValidator runat="server" ControlToValidate="EmailBox"
                    ValidationGroup="SignupGroup" CssClass="validator-msg"
                    ErrorMessage="Email is required." />
                <asp:RegularExpressionValidator runat="server" ControlToValidate="EmailBox"
                    ValidationGroup="SignupGroup" CssClass="validator-msg"
                    ValidationExpression="^[^@\s]+@[^@\s]+\.[^@\s]+$"
                    ErrorMessage="Enter a valid email address." />
            </div>

            <!-- Role -->
            <div class="form-group">
                <label>I am a…</label>
                <asp:DropDownList ID="RoleList" runat="server" CssClass="field"
                    onchange="toggleSportField(this.value)">
                    <asp:ListItem Value=""      Text="— select role —" />
                    <asp:ListItem Value="player" Text="Player" />
                    <asp:ListItem Value="owner"  Text="Court Owner" />
                    <asp:ListItem Value="both"   Text="Player &amp; Owner" />
                </asp:DropDownList>
                <asp:RequiredFieldValidator runat="server" ControlToValidate="RoleList"
                    InitialValue="" ValidationGroup="SignupGroup" CssClass="validator-msg"
                    ErrorMessage="Please select a role." />
            </div>

            <!-- Primary Sport (shown for player/both) -->
            <div class="form-group" id="sport-group">
                <label>Primary Sport</label>
                <asp:DropDownList ID="SportList" runat="server" CssClass="field">
                    <asp:ListItem Value="" Text="— select sport —" />
                </asp:DropDownList>
            </div>

            <!-- Password -->
            <div class="form-group">
                <label>Password</label>
                <asp:TextBox ID="PasswordBox" runat="server" TextMode="Password"
                    CssClass="field" placeholder="Min 8 chars, 1 uppercase, 1 number"
                    oninput="updateStrength(this.value)" />
                <asp:RequiredFieldValidator runat="server" ControlToValidate="PasswordBox"
                    ValidationGroup="SignupGroup" CssClass="validator-msg"
                    ErrorMessage="Password is required." />
                <asp:RegularExpressionValidator runat="server" ControlToValidate="PasswordBox"
                    ValidationGroup="SignupGroup" CssClass="validator-msg"
                    ValidationExpression="^(?=.*[A-Z])(?=.*\d).{8,}$"
                    ErrorMessage="Min 8 characters, at least 1 uppercase and 1 digit." />
                <div class="strength-bar-wrap"><div class="strength-bar" id="strengthBar"></div></div>
                <div class="strength-label" id="strengthLabel">Enter a password</div>
            </div>

            <!-- Confirm Password -->
            <div class="form-group">
                <label>Confirm Password</label>
                <asp:TextBox ID="ConfirmBox" runat="server" TextMode="Password"
                    CssClass="field" placeholder="Repeat password" />
                <asp:RequiredFieldValidator runat="server" ControlToValidate="ConfirmBox"
                    ValidationGroup="SignupGroup" CssClass="validator-msg"
                    ErrorMessage="Please confirm your password." />
                <asp:CompareValidator runat="server"
                    ControlToValidate="ConfirmBox" ControlToCompare="PasswordBox"
                    ValidationGroup="SignupGroup" CssClass="validator-msg"
                    ErrorMessage="Passwords do not match." />
            </div>

            <!-- Terms -->
            <div class="form-group">
                <div class="checkbox-row">
                    <asp:CheckBox ID="TermsCheck" runat="server" />
                    <label>I agree to the Terms of Service and Privacy Policy</label>
                </div>
                <asp:CustomValidator ID="cvTerms" runat="server"
                    ValidationGroup="SignupGroup" CssClass="validator-msg"
                    OnServerValidate="cvTerms_ServerValidate"
                    ErrorMessage="You must accept the terms to continue." />
            </div>

            <asp:Button ID="SignupBtn" runat="server" Text="Create Account"
                CssClass="btn-signup" ValidationGroup="SignupGroup"
                OnClick="SignupBtn_Click" />

            <div class="login-link">
                Already have an account? <a href="Login.aspx">Sign in</a>
            </div>
        </div>
    </div>

    <script>
        function toggleSportField(role) {
            var g = document.getElementById('sport-group');
            g.style.display = (role === 'player' || role === 'both') ? 'block' : 'none';
        }

        function updateStrength(pw) {
            var bar   = document.getElementById('strengthBar');
            var label = document.getElementById('strengthLabel');
            var score = 0;
            if (pw.length >= 8)              score++;
            if (/[A-Z]/.test(pw))            score++;
            if (/\d/.test(pw))               score++;
            if (/[^A-Za-z0-9]/.test(pw))     score++;

            var widths = ['0%','25%','50%','75%','100%'];
            var colors = ['#30363d','#f85149','#e3b341','#1db954','#1db954'];
            var labels = ['Enter a password','Weak','Fair','Good','Strong'];

            bar.style.width      = widths[score];
            bar.style.background = colors[score];
            label.textContent    = labels[score];
        }
    </script>
</asp:Content>
