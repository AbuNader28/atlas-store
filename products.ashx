<%@ WebHandler Language="C#" Class="Products" %>

using System.Collections.Generic;
using System.Configuration;
using System.Data.SqlClient;
using System.Web;
using System.Web.Script.Serialization;

// Returns approved products as JSON
public class Products : IHttpHandler
{
    public void ProcessRequest(HttpContext context)
    {
        var list = new List<object>();
        string cs = ConfigurationManager.ConnectionStrings["atlas"].ConnectionString;

        using (var con = new SqlConnection(cs))
        {
            var cmd = new SqlCommand("SELECT id, name, price, image, description, is_used FROM products WHERE status = 'approved'", con);
            con.Open();
            using (var r = cmd.ExecuteReader())
            {
                while (r.Read())
                {
                    list.Add(new {
                        id = r["id"], name = r["name"], price = r["price"],
                        image = r["image"], description = r["description"], used = r["is_used"]
                    });
                }
            }
        }

        context.Response.ContentType = "application/json";
        context.Response.Write(new JavaScriptSerializer().Serialize(list));
    }

    public bool IsReusable { get { return false; } }
}
