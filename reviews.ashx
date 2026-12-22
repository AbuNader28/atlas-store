<%@ WebHandler Language="C#" Class="Reviews" %>

using System.Configuration;
using System.Data.SqlClient;
using System.Web;
using System.Xml;

// Returns the reviews of one product as XML
public class Reviews : IHttpHandler
{
    public void ProcessRequest(HttpContext context)
    {
        string cs = ConfigurationManager.ConnectionStrings["atlas"].ConnectionString;
        context.Response.ContentType = "text/xml";

        using (var con = new SqlConnection(cs))
        using (var xml = XmlWriter.Create(context.Response.OutputStream))
        {
            var cmd = new SqlCommand("SELECT author, comment FROM reviews WHERE product_id = @id", con);
            cmd.Parameters.AddWithValue("@id", context.Request.QueryString["id"] ?? "");
            con.Open();

            xml.WriteStartElement("reviews");
            using (var r = cmd.ExecuteReader())
            {
                while (r.Read())
                {
                    xml.WriteStartElement("review");
                    xml.WriteElementString("author", r["author"].ToString());
                    xml.WriteElementString("comment", r["comment"].ToString());
                    xml.WriteEndElement();
                }
            }
            xml.WriteEndElement();
        }
    }

    public bool IsReusable { get { return false; } }
}
