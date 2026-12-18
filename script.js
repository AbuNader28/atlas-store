const REGEX = {
  name: /^[a-zA-Z\s]{2,50}$/,
  email: /^[a-zA-Z0-9._%+-]+@[a-zA-Z0-9.-]+\.[a-zA-Z]{2,}$/,
  password: /^(?=.*[A-Za-z])(?=.*\d)[A-Za-z\d@$!%*?&]{6,}$/
};

function showMessage(elementId, text, isError) {
  const el = document.getElementById(elementId);
  if (!el) return;
  el.textContent = text;
  el.className = isError ? "msg error" : "msg success";
}

async function apiGet(action, params) {
  const query = new URLSearchParams({ action: action, ...(params || {}) });
  const res = await fetch("api.php?" + query.toString());
  return await res.json();
}

async function apiPost(action, dataObj) {
  const body = new URLSearchParams({ action: action, ...(dataObj || {}) });
  const res = await fetch("api.php", {
    method: "POST",
    headers: { "Content-Type": "application/x-www-form-urlencoded" },
    body: body.toString()
  });
  return await res.json();
}

async function updateCartCount() {
  const el = document.getElementById("cart-count");
  if (!el) return;
  try {
    const res = await apiGet("get_cart");
    if (res.status === "ok") {
      el.textContent = res.data.count;
    }
  } catch (err) {
    el.textContent = "0";
  }
}

function loadXmlAnnouncement() {
  const box = document.getElementById("xml-banner");
  if (!box) return;
  const xhr = new XMLHttpRequest();
  xhr.open("GET", "products.xml", true);
  xhr.onload = function () {
    if (xhr.status === 200 && xhr.responseXML) {
      const xml = xhr.responseXML;
      const msg = xml.getElementsByTagName("announcement")[0]?.textContent || "";
      const days = xml.getElementsByTagName("deliveryDays")[0]?.textContent || "";
      box.textContent = msg + " Delivery: " + days + ".";
    }
  };
  xhr.send();
}

function buildProductCard(item) {
  return (
    '<article class="card">' +
      '<p class="emoji" role="img" aria-label="' + item.name + '">' + item.icon + '</p>' +
      '<h3><a href="product.html?id=' + item.id + '">' + item.name + '</a></h3>' +
      '<p class="price">' + Number(item.price).toLocaleString() + ' EGP</p>' +
      '<button class="button add" data-id="' + item.id + '">Add to cart</button> ' +
      '<button class="button delete admin-only" data-id="' + item.id + '">Delete</button>' +
    '</article>'
  );
}

async function loadProductsPage() {
  const newBox = document.getElementById("new-list");
  const usedBox = document.getElementById("used-list");
  const featuredBox = document.getElementById("featured-list");
  if (!newBox && !usedBox && !featuredBox) return;

  const res = await apiGet("get_products");
  if (res.status !== "ok") return;

  if (featuredBox) {
    featuredBox.innerHTML = res.data.slice(0, 4).map(buildProductCard).join("");
  }
  if (newBox) {
    newBox.innerHTML = res.data.filter(p => p.kind === "new").map(buildProductCard).join("");
  }
  if (usedBox) {
    usedBox.innerHTML = res.data.filter(p => p.kind === "used").map(buildProductCard).join("");
  }
}

async function loadProductDetails() {
  const container = document.getElementById("product-detail");
  if (!container) return;
  const params = new URLSearchParams(window.location.search);
  const id = params.get("id") || "1";
  const res = await apiGet("get_product", { id: id });
  if (res.status !== "ok") {
    container.innerHTML = "<p>Product not found.</p>";
    return;
  }
  const p = res.data;
  document.getElementById("detail-icon").textContent = p.icon;
  document.getElementById("detail-name").textContent = p.name;
  document.getElementById("detail-price").textContent = Number(p.price).toLocaleString() + " EGP";
  document.getElementById("detail-desc").textContent = p.description || "";
  document.getElementById("detail-add").setAttribute("data-id", p.id);

  const specsTable = document.getElementById("detail-specs");
  if (specsTable && p.specs) {
    specsTable.innerHTML = p.specs.split("|").map(row => {
      const parts = row.split(":");
      return "<tr><th>" + (parts[0] || "") + "</th><td>" + (parts[1] || "") + "</td></tr>";
    }).join("");
  }
}

async function loadCartPage() {
  const tbody = document.getElementById("cart-body");
  if (!tbody) return;
  try {
    const res = await apiGet("get_cart");
    if (res.status !== "ok") {
      tbody.innerHTML = '<tr><td colspan="5">' + res.message + '</td></tr>';
      return;
    }

    if (res.data.items.length === 0) {
      tbody.innerHTML = '<tr><td colspan="5">Your cart is empty.</td></tr>';
    } else {
      tbody.innerHTML = res.data.items.map(item =>
        "<tr>" +
          "<td>" + item.icon + " " + item.name + "</td>" +
          "<td>" + Number(item.price).toLocaleString() + " EGP</td>" +
          '<td><div class="qty-control">' +
            '<button type="button" class="qty-btn" data-cart-id="' + item.cart_id + '" data-delta="-1">-</button>' +
            '<span class="qty-val">' + item.quantity + '</span>' +
            '<button type="button" class="qty-btn" data-cart-id="' + item.cart_id + '" data-delta="1">+</button>' +
          "</div></td>" +
          "<td>" + Number(item.subtotal).toLocaleString() + " EGP</td>" +
          '<td><button type="button" class="button delete remove-cart" data-cart-id="' + item.cart_id + '">Remove</button></td>' +
        "</tr>"
      ).join("");
    }
    document.getElementById("cart-total").textContent = Number(res.data.total).toLocaleString() + " EGP";
  } catch (err) {
    tbody.innerHTML = '<tr><td colspan="5">Failed to load cart from server. Check api.php and MySQL.</td></tr>';
  }
}

async function syncAdminUI() {
  try {
    const res = await apiGet("session_info");
    if (res.status === "ok" && res.data.role === "admin") {
      document.body.classList.add("admin");
    }
  } catch (err) {}
}

document.addEventListener("click", async function (e) {
  const t = e.target;

  if (t.classList.contains("add")) {
    const id = t.getAttribute("data-id");
    if (!id) {
      alert("Missing product id. Replace index.html, products.html, and product.html with the updated code.");
      return;
    }
    try {
      const res = await apiPost("add_to_cart", { product_id: id });
      if (res.status === "ok") {
        updateCartCount();
      } else {
        alert(res.message);
      }
    } catch (err) {
      alert("Server error while adding to cart. Check api.php and MySQL.");
    }
  }

  if (t.classList.contains("delete") && !t.classList.contains("remove-cart")) {
    const id = t.getAttribute("data-id");
    const res = await apiPost("delete_product", { id: id });
    if (res.status === "ok") {
      loadProductsPage();
    } else {
      alert(res.message);
    }
  }

  if (t.classList.contains("remove-cart")) {
    const cartId = t.getAttribute("data-cart-id");
    const res = await apiPost("remove_cart_item", { cart_id: cartId });
    if (res.status === "ok") {
      loadCartPage();
      updateCartCount();
    }
  }

  if (t.classList.contains("qty-btn")) {
    const cartId = t.getAttribute("data-cart-id");
    const delta = t.getAttribute("data-delta");
    const res = await apiPost("update_cart_quantity", { cart_id: cartId, delta: delta });
    if (res.status === "ok") {
      loadCartPage();
      updateCartCount();
    }
  }

  if (t.id === "admin-btn") {
    const pass = prompt("Admin password:");
    if (!pass) return;
    const res = await apiPost("admin_login", { password: pass });
    if (res.status === "ok") {
      document.body.classList.add("admin");
    } else {
      alert(res.message);
    }
  }
});

function setupForms() {
  const adminForm = document.getElementById("admin-form");
  if (adminForm) {
    adminForm.addEventListener("submit", async function (e) {
      e.preventDefault();
      const res = await apiPost("add_product", {
        name: adminForm.item.value,
        price: adminForm.price.value,
        icon: adminForm.icon.value,
        category: adminForm.category.value,
        kind: adminForm.kind.value === "used-list" ? "used" : "new"
      });
      if (res.status === "ok") {
        adminForm.reset();
        loadProductsPage();
      } else {
        alert(res.message);
      }
    });
  }

  const loginForm = document.getElementById("login-form");
  if (loginForm) {
    loginForm.addEventListener("submit", async function (e) {
      e.preventDefault();
      const email = loginForm.email.value.trim();
      const password = loginForm.password.value;
      if (!REGEX.email.test(email)) return showMessage("login-msg", "Invalid email format.", true);
      if (password.length < 6) return showMessage("login-msg", "Password must be at least 6 characters.", true);
      const res = await apiPost("login", { email: email, password: password });
      showMessage("login-msg", res.message, res.status !== "ok");
      if (res.status === "ok") syncAdminUI();
    });
  }

  const regForm = document.getElementById("register-form");
  if (regForm) {
    regForm.addEventListener("submit", async function (e) {
      e.preventDefault();
      const name = regForm.name.value.trim();
      const email = regForm.email.value.trim();
      const password = regForm.password.value;
      const password2 = regForm.password2.value;
      const role = regForm.role.value;
      if (!REGEX.name.test(name)) return showMessage("reg-msg", "Name must contain letters only (2-50 chars).", true);
      if (!REGEX.email.test(email)) return showMessage("reg-msg", "Invalid email format.", true);
      if (!REGEX.password.test(password)) return showMessage("reg-msg", "Password needs 6+ chars with letters and numbers.", true);
      if (password !== password2) return showMessage("reg-msg", "Passwords do not match.", true);
      const res = await apiPost("register", { name: name, email: email, password: password, password2: password2, role: role });
      showMessage("reg-msg", res.message, res.status !== "ok");
    });
  }

  const contactForm = document.getElementById("contact-form");
  if (contactForm) {
    contactForm.addEventListener("submit", async function (e) {
      e.preventDefault();
      const name = contactForm.name.value.trim();
      const email = contactForm.email.value.trim();
      const subject = contactForm.subject.value;
      const message = contactForm.message.value.trim();
      if (!REGEX.name.test(name)) return showMessage("contact-msg", "Enter a valid name (letters only).", true);
      if (!REGEX.email.test(email)) return showMessage("contact-msg", "Enter a valid email address.", true);
      if (message.length < 10) return showMessage("contact-msg", "Message must be at least 10 characters.", true);
      const res = await apiPost("contact", { name: name, email: email, subject: subject, message: message });
      showMessage("contact-msg", res.message, res.status !== "ok");
      if (res.status === "ok") contactForm.reset();
    });
  }

  const checkoutForm = document.getElementById("checkout-form");
  if (checkoutForm) {
    const cardFields = document.getElementById("card-fields");
    const cardNumberInput = document.getElementById("card-number");
    const cardExpiryInput = document.getElementById("card-expiry");
    const cardCvvInput = document.getElementById("card-cvv");

    function toggleCardFields() {
      const selected = checkoutForm.querySelector('input[name="pay"]:checked');
      if (cardFields) {
        cardFields.classList.toggle("show", Boolean(selected && selected.value === "Credit card"));
      }
    }

    function isCardExpired(expiry) {
      const parts = expiry.split("/");
      const month = Number(parts[0]);
      const year = 2000 + Number(parts[1]);
      const now = new Date();
      const curYear = now.getFullYear();
      const curMonth = now.getMonth() + 1;
      return year < curYear || (year === curYear && month < curMonth);
    }

    checkoutForm.querySelectorAll('input[name="pay"]').forEach(function (radio) {
      radio.addEventListener("change", toggleCardFields);
    });

    if (cardNumberInput) {
      cardNumberInput.addEventListener("input", function () {
        const digits = this.value.replace(/\D/g, "").slice(0, 16);
        this.value = digits.replace(/(\d{4})(?=\d)/g, "$1 ");
      });
    }

    if (cardExpiryInput) {
      cardExpiryInput.addEventListener("input", function () {
        const digits = this.value.replace(/\D/g, "").slice(0, 4);
        this.value = digits.length > 2 ? digits.slice(0, 2) + "/" + digits.slice(2) : digits;
      });
    }

    if (cardCvvInput) {
      cardCvvInput.addEventListener("input", function () {
        this.value = this.value.replace(/\D/g, "").slice(0, 3);
      });
    }

    toggleCardFields();

    checkoutForm.addEventListener("submit", async function (e) {
      e.preventDefault();
      const selected = checkoutForm.querySelector('input[name="pay"]:checked');
      const payment = selected ? selected.value : "Cash on delivery";
      const payload = { payment: payment };

      if (payment === "Credit card") {
        const cardName = checkoutForm.card_name.value.trim();
        const cardNumber = checkoutForm.card_number.value.replace(/\s+/g, "");
        const cardExpiry = checkoutForm.card_expiry.value.trim();
        const cardCvv = checkoutForm.card_cvv.value.trim();

        if (!REGEX.name.test(cardName)) return showMessage("checkout-msg", "Enter a valid cardholder name (letters only).", true);
        if (!/^\d{16}$/.test(cardNumber)) return showMessage("checkout-msg", "Card number must be 16 digits.", true);
        if (!/^(0[1-9]|1[0-2])\/\d{2}$/.test(cardExpiry)) return showMessage("checkout-msg", "Expiry date must be in MM/YY format.", true);
        if (isCardExpired(cardExpiry)) return showMessage("checkout-msg", "Card is expired.", true);
        if (!/^\d{3}$/.test(cardCvv)) return showMessage("checkout-msg", "CVV must be 3 digits.", true);

        payload.card_name = cardName;
        payload.card_number = cardNumber;
        payload.card_expiry = cardExpiry;
        payload.card_cvv = cardCvv;
      }

      const res = await apiPost("checkout", payload);
      showMessage("checkout-msg", res.message, res.status !== "ok");
      if (res.status === "ok") {
        checkoutForm.reset();
        toggleCardFields();
        loadCartPage();
        updateCartCount();
      }
    });
  }
  }
  


document.addEventListener("DOMContentLoaded", function () {
  updateCartCount();
  loadXmlAnnouncement();
  loadProductsPage();
  loadProductDetails();
  loadCartPage();
  syncAdminUI();
  setupForms();
});