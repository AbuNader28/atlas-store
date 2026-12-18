<?php
require_once "config.php";

$action = $_GET["action"] ?? $_POST["action"] ?? "";

function respond($status, $message, $data = null) {
    echo json_encode(["status" => $status, "message" => $message, "data" => $data]);
    exit;
}

function isValidEmail($email) {
    return preg_match("/^[a-zA-Z0-9._%+-]+@[a-zA-Z0-9.-]+\.[a-zA-Z]{2,}$/", $email);
}

function isValidName($name) {
    return preg_match("/^[a-zA-Z\s]{2,50}$/", $name);
}

function isValidPassword($password) {
    return preg_match("/^(?=.*[A-Za-z])(?=.*\d)[A-Za-z\d@$!%*?&]{6,}$/", $password);
}

if ($action === "get_products") {
    $res = $conn->query("SELECT * FROM products ORDER BY id ASC");
    $items = [];
    while ($row = $res->fetch_assoc()) {
        $items[] = $row;
    }
    respond("ok", "Products loaded", $items);
}

if ($action === "get_product") {
    $id = intval($_GET["id"] ?? 1);
    $stmt = $conn->prepare("SELECT * FROM products WHERE id = ?");
    $stmt->bind_param("i", $id);
    $stmt->execute();
    $product = $stmt->get_result()->fetch_assoc();
    if (!$product) respond("error", "Product not found");
    respond("ok", "Product loaded", $product);
}

if ($action === "add_product") {
    if (($_SESSION["role"] ?? "") !== "admin") {
        respond("error", "Admin login required");
    }
    $name = trim($_POST["name"] ?? "");
    $price = floatval($_POST["price"] ?? 0);
    $icon = trim($_POST["icon"] ?? "");
    $category = trim($_POST["category"] ?? "Electronics");
    $kind = ($_POST["kind"] ?? "new") === "used" ? "used" : "new";

    if (strlen($name) < 2 || $price <= 0 || $icon === "") {
        respond("error", "Invalid product details");
    }
    $stmt = $conn->prepare("INSERT INTO products (name, price, icon, category, kind, description, specs) VALUES (?, ?, ?, ?, ?, ?, ?)");
    $desc = "Added by admin.";
    $specs = "Condition: " . ucfirst($kind);
    $stmt->bind_param("sdsssss", $name, $price, $icon, $category, $kind, $desc, $specs);
    $stmt->execute();
    respond("ok", "Product added", ["id" => $stmt->insert_id]);
}

if ($action === "delete_product") {
    if (($_SESSION["role"] ?? "") !== "admin") {
        respond("error", "Admin login required");
    }
    $id = intval($_POST["id"] ?? 0);
    $stmt = $conn->prepare("DELETE FROM products WHERE id = ?");
    $stmt->bind_param("i", $id);
    $stmt->execute();
    respond("ok", "Product deleted");
}

if ($action === "get_cart") {
    $sql = "SELECT c.id AS cart_id, c.quantity, p.id AS product_id, p.name, p.price, p.icon FROM cart c JOIN products p ON c.product_id = p.id";
    $res = $conn->query($sql);
    $items = [];
    $total = 0;
    $count = 0;
    while ($row = $res->fetch_assoc()) {
        $row["subtotal"] = $row["price"] * $row["quantity"];
        $total += $row["subtotal"];
        $count += intval($row["quantity"]);
        $items[] = $row;
    }
    respond("ok", "Cart loaded", ["items" => $items, "total" => $total, "count" => $count]);
}

if ($action === "add_to_cart") {
    $productId = intval($_POST["product_id"] ?? 0);
    if ($productId <= 0) respond("error", "Invalid product");

    $stmt = $conn->prepare("SELECT id, quantity FROM cart WHERE product_id = ?");
    $stmt->bind_param("i", $productId);
    $stmt->execute();
    $existing = $stmt->get_result()->fetch_assoc();

    if ($existing) {
        $newQty = $existing["quantity"] + 1;
        $upd = $conn->prepare("UPDATE cart SET quantity = ? WHERE id = ?");
        $upd->bind_param("ii", $newQty, $existing["id"]);
        $upd->execute();
    } else {
        $ins = $conn->prepare("INSERT INTO cart (product_id, quantity) VALUES (?, 1)");
        $ins->bind_param("i", $productId);
        $ins->execute();
    }
    respond("ok", "Added to cart");
}

if ($action === "remove_cart_item") {
    $cartId = intval($_POST["cart_id"] ?? 0);
    $stmt = $conn->prepare("DELETE FROM cart WHERE id = ?");
    $stmt->bind_param("i", $cartId);
    $stmt->execute();
    respond("ok", "Item removed");
}

if ($action === "checkout") {
    $payment = trim($_POST["payment"] ?? "Cash on delivery");
    $allowed = ["Cash on delivery", "Credit card", "Mobile wallet"];
    if (!in_array($payment, $allowed, true)) {
        respond("error", "Invalid payment method");
    }

    $res = $conn->query("SELECT SUM(p.price * c.quantity) AS total FROM cart c JOIN products p ON c.product_id = p.id");
    $row = $res->fetch_assoc();
    $total = floatval($row["total"] ?? 0);
    if ($total <= 0) respond("error", "Your cart is empty");

    $savedPayment = $payment;

    if ($payment === "Credit card") {
        $cardName = trim($_POST["card_name"] ?? "");
        $cardNumber = preg_replace("/\s+/", "", $_POST["card_number"] ?? "");
        $cardExpiry = trim($_POST["card_expiry"] ?? "");
        $cardCvv = trim($_POST["card_cvv"] ?? "");

        if (!isValidName($cardName)) {
            respond("error", "Enter a valid cardholder name (letters only)");
        }
        if (!preg_match("/^\d{16}$/", $cardNumber)) {
            respond("error", "Card number must be 16 digits");
        }
        if (!preg_match("/^(0[1-9]|1[0-2])\/\d{2}$/", $cardExpiry)) {
            respond("error", "Expiry date must be in MM/YY format");
        }
        $parts = explode("/", $cardExpiry);
        $expMonth = intval($parts[0]);
        $expYear = 2000 + intval($parts[1]);
        $curYear = intval(date("Y"));
        $curMonth = intval(date("n"));
        if ($expYear < $curYear || ($expYear === $curYear && $expMonth < $curMonth)) {
            respond("error", "Card is expired");
        }
        if (!preg_match("/^\d{3}$/", $cardCvv)) {
            respond("error", "CVV must be 3 digits");
        }

        $savedPayment = "Credit card (**** " . substr($cardNumber, -4) . ")";
    }

    $userId = $_SESSION["user_id"] ?? null;
    $stmt = $conn->prepare("INSERT INTO orders (user_id, payment_method, total) VALUES (?, ?, ?)");
    $stmt->bind_param("isd", $userId, $savedPayment, $total);
    $stmt->execute();
    $conn->query("DELETE FROM cart");
    respond("ok", "Order placed successfully (" . $savedPayment . ")", ["total" => $total]);
}

if ($action === "register") {
    $name = trim($_POST["name"] ?? "");
    $email = trim($_POST["email"] ?? "");
    $password = $_POST["password"] ?? "";
    $password2 = $_POST["password2"] ?? "";
    $role = ($_POST["role"] ?? "buyer") === "seller" ? "seller" : "buyer";

    if (!isValidName($name)) respond("error", "Name must contain letters only (2-50 chars)");
    if (!isValidEmail($email)) respond("error", "Invalid email format");
    if (!isValidPassword($password)) respond("error", "Password must be at least 6 chars with letters and numbers");
    if ($password !== $password2) respond("error", "Passwords do not match");

    $check = $conn->prepare("SELECT id FROM users WHERE email = ?");
    $check->bind_param("s", $email);
    $check->execute();
    if ($check->get_result()->fetch_assoc()) respond("error", "Email already registered");

    $hash = password_hash($password, PASSWORD_DEFAULT);
    $stmt = $conn->prepare("INSERT INTO users (name, email, password, role) VALUES (?, ?, ?, ?)");
    $stmt->bind_param("ssss", $name, $email, $hash, $role);
    $stmt->execute();
    $_SESSION["user_id"] = $stmt->insert_id;
    $_SESSION["name"] = $name;
    $_SESSION["role"] = $role;
    respond("ok", "Account created successfully", ["name" => $name, "role" => $role]);
}

if ($action === "login") {
    $email = trim($_POST["email"] ?? "");
    $password = $_POST["password"] ?? "";

    if (!isValidEmail($email)) respond("error", "Invalid email format");
    if (strlen($password) < 6) respond("error", "Password is too short");

    $stmt = $conn->prepare("SELECT id, name, password, role FROM users WHERE email = ?");
    $stmt->bind_param("s", $email);
    $stmt->execute();
    $user = $stmt->get_result()->fetch_assoc();

    if ($email === "admin@atlas.com" && $password === "admin123") {
        $_SESSION["user_id"] = $user["id"] ?? 1;
        $_SESSION["name"] = "Admin";
        $_SESSION["role"] = "admin";
        respond("ok", "Welcome Admin", ["name" => "Admin", "role" => "admin"]);
    }

    if (!$user || !password_verify($password, $user["password"])) {
        respond("error", "Wrong email or password");
    }

    $_SESSION["user_id"] = $user["id"];
    $_SESSION["name"] = $user["name"];
    $_SESSION["role"] = $user["role"];
    respond("ok", "Logged in successfully", ["name" => $user["name"], "role" => $user["role"]]);
}

if ($action === "admin_login") {
    $password = $_POST["password"] ?? "";
    if ($password === "admin123") {
        $_SESSION["role"] = "admin";
        respond("ok", "Admin mode enabled");
    }
    respond("error", "Wrong admin password");
}

if ($action === "session_info") {
    respond("ok", "Session", [
        "name" => $_SESSION["name"] ?? null,
        "role" => $_SESSION["role"] ?? "guest"
    ]);
}

if ($action === "logout") {
    session_destroy();
    respond("ok", "Logged out");
}

if ($action === "contact") {
    $name = trim($_POST["name"] ?? "");
    $email = trim($_POST["email"] ?? "");
    $subject = trim($_POST["subject"] ?? "Other");
    $message = trim($_POST["message"] ?? "");

    if (!isValidName($name)) respond("error", "Please enter a valid name");
    if (!isValidEmail($email)) respond("error", "Please enter a valid email");
    if (strlen($message) < 10) respond("error", "Message must be at least 10 characters");

    $stmt = $conn->prepare("INSERT INTO messages (name, email, subject, message) VALUES (?, ?, ?, ?)");
    $stmt->bind_param("ssss", $name, $email, $subject, $message);
    $stmt->execute();
    respond("ok", "Message sent successfully");
}
if ($action === "update_cart_quantity") {
    $cartId = intval($_POST["cart_id"] ?? 0);
    $delta = intval($_POST["delta"] ?? 0);
    if ($cartId <= 0 || ($delta !== 1 && $delta !== -1)) {
        respond("error", "Invalid cart update");
    }

    $stmt = $conn->prepare("SELECT quantity FROM cart WHERE id = ?");
    $stmt->bind_param("i", $cartId);
    $stmt->execute();
    $item = $stmt->get_result()->fetch_assoc();
    if (!$item) {
        respond("error", "Item not found in cart");
    }

    $newQty = intval($item["quantity"]) + $delta;
    if ($newQty <= 0) {
        $del = $conn->prepare("DELETE FROM cart WHERE id = ?");
        $del->bind_param("i", $cartId);
        $del->execute();
        respond("ok", "Item removed from cart");
    }

    $upd = $conn->prepare("UPDATE cart SET quantity = ? WHERE id = ?");
    $upd->bind_param("ii", $newQty, $cartId);
    $upd->execute();
    respond("ok", "Quantity updated");
}
respond("error", "Unknown action");
?>