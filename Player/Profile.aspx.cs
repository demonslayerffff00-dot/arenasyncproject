using System;
using System.Web.UI;

namespace QuickCourt.Player
{
    public partial class Profile : Page
    {
        protected void Page_Load(object sender, EventArgs e)
        {
            if (Session["user_id"] == null)
                Response.Redirect("~/Login.aspx");
        }
    }
}
