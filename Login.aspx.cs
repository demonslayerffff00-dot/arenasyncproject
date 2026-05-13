using System;
using System.Web.UI;
using QuickCourt.DAL;

namespace QuickCourt
{
    public partial class Login : Page
    {
        protected void Page_Load(object sender, EventArgs e)
        {
            // Already logged in? Skip the login page
            if (!IsPostBack && Session["user_id"] != null)
                RedirectByRole(Session["role"].ToString());
        }

        protected void LoginBtn_Click(object sender, EventArgs e)
        {
            // Validators fire client-side, but re-check server-side too
            if (!Page.IsValid) return;

            string email    = EmailBox.Text.Trim();
            string password = PasswordBox.Text;

            try
            {
                string hashedPassword = PasswordHelper.Hash(password);
                var user = DatabaseHelper.LoginUser(email, hashedPassword);

                if (user != null)
                {
                    // Store session
                    Session["user_id"] = user["user_id"].ToString();
                    Session["name"]    = user["name"].ToString();
                    Session["email"]   = user["email"].ToString();
                    Session["role"]    = user["role"].ToString();

                    RedirectByRole(user["role"].ToString());
                }
                else
                {
                    ShowError("Invalid email or password. Please try again.");
                }
            }
            catch (Exception ex)
            {
                // sp_LoginUser raises an error for invalid credentials
                if (ex.Message.Contains("INVALID_CREDENTIALS") ||
                    ex.Message.Contains("USER_NOT_FOUND"))
                    ShowError("Invalid email or password. Please try again.");
                else
                    ShowError("An error occurred. Please try again later.");
            }
        }

        private void RedirectByRole(string role)
        {
            switch (role)
            {
                case "admin":
                    Response.Redirect("~/Admin/Dashboard.aspx");
                    break;
                case "owner":
                    Response.Redirect("~/Owner/Dashboard.aspx");
                    break;
                default: // player, both
                    Response.Redirect("~/Player/Profile.aspx");
                    break;
            }
        }

        private void ShowError(string message)
        {
            ErrorPanel.Visible  = true;
            ErrorMessage.Text   = message;
        }
    }
}
