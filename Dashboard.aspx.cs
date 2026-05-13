using System;
using System.Web.UI;

namespace QuickCourt.Admin
{
    public partial class Dashboard : Page
    {
        protected void Page_Load(object sender, EventArgs e)
        {
            if (Session["user_id"] == null)
                Response.Redirect("~/Login.aspx");
        }
    }
}
