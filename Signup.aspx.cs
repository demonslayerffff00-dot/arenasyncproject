using System;
using System.Data;
using System.Web.UI;
using QuickCourt.DAL;

namespace QuickCourt
{
    public partial class Signup : Page
    {
        protected void Page_Load(object sender, EventArgs e)
        {
            if (!IsPostBack)
                LoadSports();
        }

        private void LoadSports()
        {
            DataTable sports = DatabaseHelper.GetSports();
            SportList.DataSource     = sports;
            SportList.DataTextField  = "sport_name";
            SportList.DataValueField = "sport_id";
            SportList.DataBind();
            SportList.Items.Insert(0,
                new System.Web.UI.WebControls.ListItem("— select sport —", ""));
        }

        protected void cvTerms_ServerValidate(object source,
            System.Web.UI.WebControls.ServerValidateEventArgs args)
        {
            args.IsValid = TermsCheck.Checked;
        }

        protected void SignupBtn_Click(object sender, EventArgs e)
        {
            if (!Page.IsValid) return;

            string name     = NameBox.Text.Trim();
            string email    = EmailBox.Text.Trim();
            string role     = RoleList.SelectedValue;
            string password = PasswordBox.Text;

            int? sportId = null;
            if ((role == "player" || role == "both") &&
                !string.IsNullOrEmpty(SportList.SelectedValue))
            {
                if (int.TryParse(SportList.SelectedValue, out int sid))
                    sportId = sid;
            }

            try
            {
                string hashed = PasswordHelper.Hash(password);
                var result    = DatabaseHelper.RegisterUser(name, email, hashed, role, sportId);

                if (result != null)
                {
                    SuccessPanel.Visible = true;
                    ErrorPanel.Visible   = false;
                    // Clear form
                    NameBox.Text = EmailBox.Text = PasswordBox.Text = ConfirmBox.Text = "";
                }
                else
                {
                    ShowError("Registration failed. Please try again.");
                }
            }
            catch (Exception ex)
            {
                if (ex.Message.Contains("EMAIL_EXISTS"))
                    ShowError("An account with that email already exists.");
                else if (ex.Message.Contains("PASSWORD_TOO_SHORT"))
                    ShowError("Password must be at least 8 characters.");
                else
                    ShowError("Registration error: " + ex.Message);
            }
        }

        private void ShowError(string msg)
        {
            ErrorPanel.Visible  = true;
            ErrorMessage.Text   = msg;
            SuccessPanel.Visible = false;
        }
    }
}
