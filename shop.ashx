<%@ WebHandler Language="C#" Class="Shop" %>

using System;
using System.Collections.Generic;
using System.Configuration;
using System.Data.SqlClient;
using System.IO;
using System.Text.RegularExpressions;
using System.Web;
using System.Web.Script.Serialization;
using System.Web.SessionState;

// Orders, contact messages, reviews, new products and admin approval
public class Shop : IHttpHandler, IRequiresSessionState
{
    HttpContext ctx;
    string cs = ConfigurationManager.ConnectionStrings["atlas"].ConnectionString;

    public class CartItem
    {
        public string id { get; set; }
        public int qty { get; set; }
    }

    public void ProcessRequest(HttpContext context)
    {
        ctx = context;
        ctx.Response.ContentType = "application/json";
        ctx.Response.Cache.SetCacheability(HttpCacheability.NoCache);
        string action = ctx.Request.QueryString["action"];

        if (action == "pending") { Pending(); return; }
        if (action == "messages") { Messages(); return; }
        if (action == "orders") { Orders(); return; }
        if (ctx.Request.HttpMethod != "POST") { Reply(false, "Invalid request."); return; }

        if (action == "order") Order();
        else if (action == "cartorder") CartOrder();
        else if (action == "contact") Contact();
        else if (action == "review") Review();
        else if (action == "add") AddProduct();
        else if (action == "decide") Decide();
        else Reply(false, "Unknown action.");
    }

    bool CheckVisa()
    {
        string cardName = Get("card_name");
        string cardNum = Get("card_number").Replace(" ", "");
        string expiry = Get("card_expiry");
        string cvv = Get("card_cvv");

        if (!Regex.IsMatch(cardName, @"^[\p{L} ]{3,50}$")) { Reply(false, "Enter the cardholder name."); return false; }
        if (!Regex.IsMatch(cardNum, @"^[0-9]{16}$")) { Reply(false, "Enter a valid 16-digit Visa card number."); return false; }
        if (!Regex.IsMatch(expiry, @"^(0[1-9]|1[0-2])\/[0-9]{2}$")) { Reply(false, "Enter expiry date as MM/YY."); return false; }
        if (!Regex.IsMatch(cvv, @"^[0-9]{3}$")) { Reply(false, "Enter a valid 3-digit CVV."); return false; }
        return true;
    }

    void Order()
    {
        int qty;
        string name = Get("fullname"), phone = Get("phone"), address = Get("address"), pay = Get("pay");
        if (!int.TryParse(Get("qty"), out qty) || qty < 1 || qty > 10) { Reply(false, "Quantity must be 1 to 10."); return; }
        if (!Regex.IsMatch(name, @"^[\p{L} ]{3,50}$")) { Reply(false, "Enter your full name."); return; }
        if (!Regex.IsMatch(phone, @"^01[0125][0-9]{8}$")) { Reply(false, "Enter a valid Egyptian phone number."); return; }
        if (address.Length < 5 || address.Length > 255) { Reply(false, "Enter your address."); return; }
        if (pay != "cod" && pay != "card") { Reply(false, "Choose Cash on delivery or Visa."); return; }
        if (pay == "card" && !CheckVisa()) return;

        // the price comes from the database, not from the browser
        int rows = Run(@"INSERT INTO orders (user_id, product_id, quantity, total, fullname, phone, address, payment)
            SELECT @p0, id, @p1, price * @p1, @p2, @p3, @p4, @p5 FROM products WHERE id = @p6 AND status = 'approved'",
            ctx.Session["userId"] ?? DBNull.Value, qty, name, phone, address, pay, Get("item"));
        Reply(rows == 1, rows == 1 ? "Order saved. Thank you!" : "Product not found.");
    }

    void CartOrder()
    {
        string name = Get("fullname"), phone = Get("phone"), address = Get("address"), pay = Get("pay");
        if (!Regex.IsMatch(name, @"^[\p{L} ]{3,50}$")) { Reply(false, "Enter your full name."); return; }
        if (!Regex.IsMatch(phone, @"^01[0125][0-9]{8}$")) { Reply(false, "Enter a valid Egyptian phone number."); return; }
        if (address.Length < 5 || address.Length > 255) { Reply(false, "Enter your address."); return; }
        if (pay != "cod" && pay != "card") { Reply(false, "Choose Cash on delivery or Visa."); return; }
       if (pay == "card" && !CheckVisa()) return;

        List<CartItem> items;
        try { items = new JavaScriptSerializer().Deserialize<List<CartItem>>(Get("items")); }
        catch { Reply(false, "Invalid cart data."); return; }
        if (items == null || items.Count == 0) { Reply(false, "Your cart is empty."); return; }

        int saved = 0;
        foreach (var item in items)
        {
            if (string.IsNullOrEmpty(item.id) || item.qty < 1 || item.qty > 10) continue;
            saved += Run(@"INSERT INTO orders (user_id, product_id, quantity, total, fullname, phone, address, payment)
                SELECT @p0, id, @p1, price * @p1, @p2, @p3, @p4, @p5 FROM products WHERE id = @p6 AND status = 'approved'",
                ctx.Session["userId"] ?? DBNull.Value, item.qty, name, phone, address, pay, item.id);
        }
        Reply(saved > 0, saved > 0 ? "Order saved (" + saved + " item(s)). Thank you!" : "No valid products found in cart.");
    }

    void Orders()
    {
        if ((ctx.Session["role"] as string) != "admin") { Reply(false, "Admins only."); return; }
        var list = new List<object>();
        using (var con = new SqlConnection(cs))
        {
            var cmd = new SqlCommand(@"SELECT o.id, p.name AS product, o.quantity, o.total, o.fullname, o.phone, o.address, o.payment, o.created_at
                FROM orders o JOIN products p ON o.product_id = p.id ORDER BY o.created_at DESC", con);
            con.Open();
            using (var r = cmd.ExecuteReader())
                while (r.Read())
                    list.Add(new { id = r["id"], product = r["product"], quantity = r["quantity"], total = r["total"], fullname = r["fullname"], phone = r["phone"], address = r["address"], payment = r["payment"], date = Convert.ToDateTime(r["created_at"]).ToString("yyyy-MM-dd HH:mm") });
        }
        ctx.Response.Write(new JavaScriptSerializer().Serialize(new { ok = true, orders = list }));
    }

    void Contact()
    {
        string name = Get("name"), email = Get("email"), subject = Get("subject"), message = Get("message");
        if (!Regex.IsMatch(name, @"^[\p{L} ]{3,50}$")) { Reply(false, "Enter your name."); return; }
        if (email.Length > 100 || !Regex.IsMatch(email, @"^[^@\s]+@[^@\s]+\.[^@\s]+$")) { Reply(false, "Enter a valid email."); return; }
        if (subject.Length > 100 || message.Length == 0 || message.Length > 1000) { Reply(false, "Write a message (up to 1000 characters)."); return; }
        Run("INSERT INTO messages (name, email, subject, message) VALUES (@p0, @p1, @p2, @p3)", name, email, subject, message);
        Reply(true, "Message sent.");
    }

    void Messages()
    {
        if ((ctx.Session["role"] as string) != "admin") { Reply(false, "Admins only."); return; }
        var list = new List<object>();
        using (var con = new SqlConnection(cs))
        {
            var cmd = new SqlCommand("SELECT id, name, email, subject, message, created_at FROM messages ORDER BY created_at DESC", con);
            con.Open();
            using (var r = cmd.ExecuteReader())
                while (r.Read())
                    list.Add(new { id = r["id"], name = r["name"], email = r["email"], subject = r["subject"], message = r["message"], date = Convert.ToDateTime(r["created_at"]).ToString("yyyy-MM-dd HH:mm") });
        }
        ctx.Response.Write(new JavaScriptSerializer().Serialize(new { ok = true, messages = list }));
    }

    void Review()
    {
        if (ctx.Session["userId"] == null) { Reply(false, "Log in to write a review."); return; }
        string comment = Get("comment");
        if (comment.Length < 3 || comment.Length > 255) { Reply(false, "Review must be 3 to 255 characters."); return; }
        int rows = Run("INSERT INTO reviews (product_id, author, comment) SELECT id, @p0, @p1 FROM products WHERE id = @p2 AND status = 'approved'",
            ctx.Session["name"], comment, Get("product"));
        Reply(rows == 1, rows == 1 ? "Review added." : "Product not found.");
    }

    void AddProduct()
    {
        if (ctx.Session["userId"] == null) { Reply(false, "Log in first."); return; }
        int price;
        string name = Get("name"), description = Get("description");
        if (name.Length < 3 || name.Length > 100) { Reply(false, "Product name must be 3 to 100 characters."); return; }
        if (!int.TryParse(Get("price"), out price) || price < 1 || price > 1000000) { Reply(false, "Enter a valid price."); return; }
        if (description.Length < 5 || description.Length > 255) { Reply(false, "Description must be 5 to 255 characters."); return; }

        HttpPostedFile file = ctx.Request.Files["image"];
        string ext = file == null ? "" : Path.GetExtension(file.FileName).ToLower();
        if ((ext != ".jpg" && ext != ".jpeg" && ext != ".png") || file.ContentLength > 2000000) { Reply(false, "Choose a JPG or PNG under 2 MB."); return; }

        string id = "p" + Guid.NewGuid().ToString("N").Substring(0, 10);
        string image = "images/" + id + ext;
        Directory.CreateDirectory(ctx.Server.MapPath("images"));
        file.SaveAs(ctx.Server.MapPath(image));

        bool admin = (ctx.Session["role"] as string) == "admin";
        Run("INSERT INTO products (id, name, price, image, description, is_used, status, seller_id) VALUES (@p0, @p1, @p2, @p3, @p4, @p5, @p6, @p7)",
            id, name, price, image, description, Get("used") == "1", admin ? "approved" : "pending", ctx.Session["userId"]);
        Reply(true, admin ? "Product added." : "Sent. Waiting for admin approval.");
    }

    void Pending()
    {
        if ((ctx.Session["role"] as string) != "admin") { Reply(false, "Admins only."); return; }
        var list = new List<object>();
        using (var con = new SqlConnection(cs))
        {
            var cmd = new SqlCommand("SELECT id, name, price, image, description FROM products WHERE status = 'pending'", con);
            con.Open();
            using (var r = cmd.ExecuteReader())
                while (r.Read())
                    list.Add(new { id = r["id"], name = r["name"], price = r["price"], image = r["image"], description = r["description"] });
        }
        ctx.Response.Write(new JavaScriptSerializer().Serialize(new { ok = true, products = list }));
    }

    void Decide()
    {
        if ((ctx.Session["role"] as string) != "admin") { Reply(false, "Admins only."); return; }
        string status = Get("status");
        if (status != "approved" && status != "rejected") { Reply(false, "Invalid status."); return; }
        Run("UPDATE products SET status = @p0 WHERE id = @p1", status, Get("id"));
        Reply(true, "Product " + status + ".");
    }

    string Get(string key) { return (ctx.Request.Form[key] ?? "").Trim(); }

    int Run(string sql, params object[] values)
    {
        using (var con = new SqlConnection(cs))
        {
            var cmd = new SqlCommand(sql, con);
            for (int i = 0; i < values.Length; i++) cmd.Parameters.AddWithValue("@p" + i, values[i]);
            con.Open();
            return cmd.ExecuteNonQuery();
        }
    }

    void Reply(bool ok, string message) { ctx.Response.Write(new JavaScriptSerializer().Serialize(new { ok = ok, message = message })); }

    public bool IsReusable { get { return false; } }
}