<%@ WebHandler Language="C#" Class="Auth" %>

using System;
using System.Configuration;
using System.Data.SqlClient;
using System.Security.Cryptography;
using System.Text.RegularExpressions;
using System.Web;
using System.Web.Script.Serialization;
using System.Web.SessionState;

// Register, login, logout and "who is logged in"
public class Auth : IHttpHandler, IRequiresSessionState
{
    HttpContext ctx;
    string cs = ConfigurationManager.ConnectionStrings["atlas"].ConnectionString;

    public void ProcessRequest(HttpContext context)
    {
        ctx = context;
        string action = ctx.Request.QueryString["action"];
        bool post = ctx.Request.HttpMethod == "POST";

        if (action == "register" && post) Register();
        else if (action == "login" && post) Login();
        else if (action == "logout" && post) { ctx.Session.Clear(); Reply(true, "Logged out."); }
        else Reply(true, "");
    }

    void Register()
    {
        string name = (ctx.Request.Form["name"] ?? "").Trim();
        string email = (ctx.Request.Form["email"] ?? "").Trim();
        string password = ctx.Request.Form["password"] ?? "";

        // server-side validation
        if (!Regex.IsMatch(name, @"^[\p{L} ]{3,50}$")) { Reply(false, "Name must be 3 to 50 letters."); return; }
        if (email.Length > 100 || !Regex.IsMatch(email, @"^[^@\s]+@[^@\s]+\.[^@\s]+$")) { Reply(false, "Enter a valid email."); return; }
        if (password.Length < 6) { Reply(false, "Password needs 6 or more characters."); return; }

        byte[] salt = new byte[16];
        using (var rng = RandomNumberGenerator.Create()) rng.GetBytes(salt);
        string stored = Convert.ToBase64String(salt) + ":" + Hash(password, salt);

        using (var con = new SqlConnection(cs))
        {
            con.Open();
            var check = new SqlCommand("SELECT COUNT(*) FROM users WHERE email = @e", con);
            check.Parameters.AddWithValue("@e", email);
            if ((int)check.ExecuteScalar() > 0) { Reply(false, "This email is already registered."); return; }

            var cmd = new SqlCommand("INSERT INTO users (name, email, password) VALUES (@n, @e, @p)", con);
            cmd.Parameters.AddWithValue("@n", name);
            cmd.Parameters.AddWithValue("@e", email);
            cmd.Parameters.AddWithValue("@p", stored);
            cmd.ExecuteNonQuery();
        }
        Reply(true, "Account created. You can log in now.");
    }

    void Login()
    {
        using (var con = new SqlConnection(cs))
        {
            var cmd = new SqlCommand("SELECT id, name, password, role FROM users WHERE email = @e", con);
            cmd.Parameters.AddWithValue("@e", (ctx.Request.Form["email"] ?? "").Trim());
            con.Open();
            using (var r = cmd.ExecuteReader())
            {
                if (r.Read())
                {
                    string[] parts = r["password"].ToString().Split(':');
                    if (Hash(ctx.Request.Form["password"] ?? "", Convert.FromBase64String(parts[0])) == parts[1])
                    {
                        ctx.Session["userId"] = r["id"];
                        ctx.Session["name"] = r["name"];
                        ctx.Session["role"] = r["role"];
                        Reply(true, "Welcome back!");
                        return;
                    }
                }
            }
        }
        Reply(false, "Wrong email or password.");
    }

    // passwords are never saved as plain text
    string Hash(string password, byte[] salt)
    {
        using (var h = new Rfc2898DeriveBytes(password, salt, 10000))
            return Convert.ToBase64String(h.GetBytes(20));
    }

    void Reply(bool ok, string message)
    {
        ctx.Response.ContentType = "application/json";
        ctx.Response.Cache.SetCacheability(HttpCacheability.NoCache);
        ctx.Response.Write(new JavaScriptSerializer().Serialize(new {
            ok = ok, message = message, name = ctx.Session["name"], role = ctx.Session["role"]
        }));
    }

    public bool IsReusable { get { return false; } }
}
