/**
 * app.js — Vanilla JS frontend for WalletX
 * Connects to Flask backend at http://localhost:5000
 */

const API_BASE = "http://localhost:5000/api";

/* ═══════════════════════════════════════════════════════════ */
/* TAB SWITCHING                                               */
/* ═══════════════════════════════════════════════════════════ */

/**
 * Switch visible section and update tab button states.
 * @param {string} tabName - One of: register, add-money, transfer, transactions, balance
 */
function switchTab(tabName) {
  // Hide all sections
  document.querySelectorAll(".section").forEach((sec) => {
    sec.classList.add("hidden");
    sec.classList.remove("active");
  });

  // Deactivate all tab buttons
  document.querySelectorAll(".tab-btn").forEach((btn) => {
    btn.classList.remove("active");
    btn.setAttribute("aria-selected", "false");
  });

  // Show target section
  const section = document.getElementById(`section-${tabName}`);
  if (section) {
    section.classList.remove("hidden");
    section.classList.add("active");
  }

  // Activate target tab button
  const tabBtn = document.getElementById(`tab-${tabName}`);
  if (tabBtn) {
    tabBtn.classList.add("active");
    tabBtn.setAttribute("aria-selected", "true");
  }
}

/* ═══════════════════════════════════════════════════════════ */
/* UTILITY HELPERS                                             */
/* ═══════════════════════════════════════════════════════════ */

/**
 * Display a message in the given container element.
 * @param {string} elementId - ID of the message div
 * @param {string} text      - Text to display
 * @param {'success'|'error'} type - CSS class to apply
 */
function showMessage(elementId, text, type) {
  const el = document.getElementById(elementId);
  if (!el) return;
  el.textContent = type === "success" ? `✅ ${text}` : `❌ ${text}`;
  el.className = `message ${type}`;
  el.classList.remove("hidden");

  // Auto-clear after 8 seconds
  clearTimeout(el._timer);
  el._timer = setTimeout(() => {
    el.classList.add("hidden");
    el.textContent = "";
    el.className = "message hidden";
  }, 8000);
}

/**
 * Toggle button loading state.
 * @param {string} btnId
 * @param {boolean} loading
 */
function setLoading(btnId, loading) {
  const btn = document.getElementById(btnId);
  if (!btn) return;
  const textEl    = btn.querySelector(".btn-text");
  const spinnerEl = btn.querySelector(".btn-spinner");
  btn.disabled = loading;
  if (textEl)    textEl.classList.toggle("hidden", loading);
  if (spinnerEl) spinnerEl.classList.toggle("hidden", !loading);
}

/**
 * Format a number as Indian Rupee currency string.
 * @param {number} amount
 * @returns {string} e.g. "₹1,23,456.78"
 */
function formatINR(amount) {
  return new Intl.NumberFormat("en-IN", {
    style: "currency",
    currency: "INR",
    minimumFractionDigits: 2,
  }).format(amount);
}

/**
 * Format an ISO date string for display.
 * @param {string} isoString
 * @returns {string}
 */
function formatDate(isoString) {
  if (!isoString) return "—";
  const d = new Date(isoString);
  return d.toLocaleString("en-IN", {
    day: "2-digit",
    month: "short",
    year: "numeric",
    hour: "2-digit",
    minute: "2-digit",
  });
}

/**
 * Show/hide password field.
 * @param {string} inputId
 * @param {HTMLElement} btn
 */
function togglePassword(inputId, btn) {
  const input = document.getElementById(inputId);
  if (!input) return;
  if (input.type === "password") {
    input.type = "text";
    btn.textContent = "🙈";
  } else {
    input.type = "password";
    btn.textContent = "👁️";
  }
}

/**
 * Set a quick amount in the Add Money form.
 * @param {number} amount
 */
function setAmount(amount) {
  const input = document.getElementById("add-amount");
  if (input) {
    input.value = amount;
    input.focus();
  }
}

/* ═══════════════════════════════════════════════════════════ */
/* API CALL: REGISTER USER                                     */
/* ═══════════════════════════════════════════════════════════ */

async function registerUser(event) {
  event.preventDefault();

  const name     = document.getElementById("reg-name").value.trim();
  const email    = document.getElementById("reg-email").value.trim();
  const phone    = document.getElementById("reg-phone").value.trim();
  const password = document.getElementById("reg-password").value;

  // Client-side validation
  if (!name || !email || !phone || !password) {
    showMessage("msg-register", "All fields are required.", "error");
    return;
  }
  if (!/^\S+@\S+\.\S+$/.test(email)) {
    showMessage("msg-register", "Please enter a valid email address.", "error");
    return;
  }
  if (phone.length < 10) {
    showMessage("msg-register", "Phone number must be at least 10 digits.", "error");
    return;
  }
  if (password.length < 8) {
    showMessage("msg-register", "Password must be at least 8 characters long.", "error");
    return;
  }

  setLoading("btn-register", true);

  try {
    const response = await fetch(`${API_BASE}/register`, {
      method: "POST",
      headers: { "Content-Type": "application/json" },
      body: JSON.stringify({ name, email, phone, password }),
    });

    const data = await response.json();

    if (response.ok && data.success) {
      showMessage("msg-register", data.message, "success");

      // Show result card with user_id and wallet_id
      document.getElementById("result-user-id").textContent  = `#${data.user_id}`;
      document.getElementById("result-wallet-id").textContent = `#${data.wallet_id}`;
      document.getElementById("register-result").classList.remove("hidden");

      // Reset form
      document.getElementById("form-register").reset();
    } else {
      showMessage("msg-register", data.error || "Registration failed.", "error");
    }
  } catch (err) {
    showMessage(
      "msg-register",
      "Cannot connect to the server. Make sure the Flask backend is running on port 5000.",
      "error"
    );
    console.error("Register error:", err);
  } finally {
    setLoading("btn-register", false);
  }
}

/* ═══════════════════════════════════════════════════════════ */
/* API CALL: ADD MONEY                                         */
/* ═══════════════════════════════════════════════════════════ */

async function addMoney(event) {
  event.preventDefault();

  const walletId = document.getElementById("add-wallet-id").value.trim();
  const amount   = parseFloat(document.getElementById("add-amount").value);

  if (!walletId) {
    showMessage("msg-add-money", "Wallet ID is required.", "error");
    return;
  }
  if (isNaN(amount) || amount <= 0) {
    showMessage("msg-add-money", "Please enter a valid amount greater than zero.", "error");
    return;
  }

  setLoading("btn-add-money", true);
  document.getElementById("add-money-result").classList.add("hidden");

  try {
    const response = await fetch(`${API_BASE}/add-money`, {
      method: "POST",
      headers: { "Content-Type": "application/json" },
      body: JSON.stringify({ wallet_id: parseInt(walletId), amount }),
    });

    const data = await response.json();

    if (response.ok && data.success) {
      showMessage("msg-add-money", data.message, "success");

      // Show new balance
      document.getElementById("result-new-balance").textContent = formatINR(data.new_balance);
      document.getElementById("add-money-result").classList.remove("hidden");

      // Reset form
      document.getElementById("form-add-money").reset();
    } else {
      showMessage("msg-add-money", data.error || "Failed to add money.", "error");
    }
  } catch (err) {
    showMessage(
      "msg-add-money",
      "Cannot connect to the server. Make sure the Flask backend is running on port 5000.",
      "error"
    );
    console.error("Add money error:", err);
  } finally {
    setLoading("btn-add-money", false);
  }
}

/* ═══════════════════════════════════════════════════════════ */
/* API CALL: TRANSFER MONEY                                    */
/* ═══════════════════════════════════════════════════════════ */

async function transferMoney(event) {
  event.preventDefault();

  const sender   = document.getElementById("sender-wallet-id").value.trim();
  const receiver = document.getElementById("receiver-wallet-id").value.trim();
  const amount   = parseFloat(document.getElementById("transfer-amount").value);

  if (!sender || !receiver) {
    showMessage("msg-transfer", "Both sender and receiver Wallet IDs are required.", "error");
    return;
  }
  if (sender === receiver) {
    showMessage("msg-transfer", "Sender and receiver wallets must be different.", "error");
    return;
  }
  if (isNaN(amount) || amount <= 0) {
    showMessage("msg-transfer", "Please enter a valid transfer amount greater than zero.", "error");
    return;
  }

  setLoading("btn-transfer", true);

  try {
    const response = await fetch(`${API_BASE}/transfer`, {
      method: "POST",
      headers: { "Content-Type": "application/json" },
      body: JSON.stringify({
        sender_wallet_id: parseInt(sender),
        receiver_wallet_id: parseInt(receiver),
        amount,
      }),
    });

    const data = await response.json();

    if (response.ok && data.success) {
      showMessage("msg-transfer", data.message, "success");
      document.getElementById("form-transfer").reset();
    } else {
      showMessage("msg-transfer", data.error || "Transfer failed.", "error");
    }
  } catch (err) {
    showMessage(
      "msg-transfer",
      "Cannot connect to the server. Make sure the Flask backend is running on port 5000.",
      "error"
    );
    console.error("Transfer error:", err);
  } finally {
    setLoading("btn-transfer", false);
  }
}

/* ═══════════════════════════════════════════════════════════ */
/* API CALL: VIEW TRANSACTIONS                                 */
/* ═══════════════════════════════════════════════════════════ */

async function viewTransactions(event) {
  event.preventDefault();

  const walletId = document.getElementById("txn-wallet-id").value.trim();

  if (!walletId) {
    showMessage("msg-transactions", "Please enter a Wallet ID.", "error");
    return;
  }

  setLoading("btn-view-txn", true);
  document.getElementById("txn-result").classList.add("hidden");

  try {
    const response = await fetch(`${API_BASE}/transactions/${parseInt(walletId)}`);
    const data     = await response.json();

    if (response.ok && data.success) {
      renderTransactionTable(data);
    } else {
      showMessage("msg-transactions", data.error || "Failed to fetch transactions.", "error");
    }
  } catch (err) {
    showMessage(
      "msg-transactions",
      "Cannot connect to the server. Make sure the Flask backend is running on port 5000.",
      "error"
    );
    console.error("View transactions error:", err);
  } finally {
    setLoading("btn-view-txn", false);
  }
}

/**
 * Build and display the transactions table.
 * @param {Object} data - API response object
 */
function renderTransactionTable(data) {
  const tbody = document.getElementById("txn-tbody");
  tbody.innerHTML = "";

  // Update header bar
  const firstTxn = data.transactions[0];
  const ownerName = firstTxn ? firstTxn.user_name : `Wallet #${data.wallet_id}`;
  document.getElementById("txn-owner-label").textContent = `📁 ${ownerName} · Wallet #${data.wallet_id}`;
  document.getElementById("txn-count-badge").textContent =
    `${data.count} transaction${data.count !== 1 ? "s" : ""}`;

  if (data.count === 0) {
    const tr = document.createElement("tr");
    tr.innerHTML = `<td colspan="5" style="text-align:center;color:var(--text-muted);padding:28px;">No transactions found for this wallet.</td>`;
    tbody.appendChild(tr);
  } else {
    data.transactions.forEach((txn) => {
      const typeBadgeClass = {
        CREDIT:   "badge-credit",
        DEBIT:    "badge-debit",
        TRANSFER: "badge-transfer",
        PAYMENT:  "badge-payment",
      }[txn.txn_type] || "";

      const statusBadgeClass = {
        SUCCESS: "badge-success",
        FAILED:  "badge-failed",
        PENDING: "badge-pending",
      }[txn.status] || "";

      const amountSign = txn.txn_type === "CREDIT" ? "+" : "-";
      const amountColor = txn.txn_type === "CREDIT"
        ? "color:var(--accent-success);font-weight:700;"
        : "color:var(--accent-danger);font-weight:700;";

      const tr = document.createElement("tr");
      tr.innerHTML = `
        <td><span style="color:var(--text-muted);font-size:0.75rem;">#</span>${txn.txn_id}</td>
        <td><span class="badge ${typeBadgeClass}">${txn.txn_type}</span></td>
        <td style="${amountColor}">${amountSign}${formatINR(txn.amount)}</td>
        <td><span class="badge ${statusBadgeClass}">${txn.status}</span></td>
        <td style="color:var(--text-secondary);font-size:0.82rem;">${formatDate(txn.txn_date)}</td>
      `;
      tbody.appendChild(tr);
    });
  }

  document.getElementById("txn-result").classList.remove("hidden");
}

/* ═══════════════════════════════════════════════════════════ */
/* API CALL: CHECK BALANCE                                     */
/* ═══════════════════════════════════════════════════════════ */

async function checkBalance(event) {
  event.preventDefault();

  const walletId = document.getElementById("bal-wallet-id").value.trim();

  if (!walletId) {
    showMessage("msg-balance", "Please enter a Wallet ID.", "error");
    return;
  }

  setLoading("btn-check-balance", true);
  document.getElementById("balance-result").classList.add("hidden");

  try {
    const response = await fetch(`${API_BASE}/balance/${parseInt(walletId)}`);
    const data     = await response.json();

    if (response.ok && data.success) {
      document.getElementById("bal-amount").textContent   = formatINR(data.balance);
      document.getElementById("bal-owner").textContent    = data.owner;
      document.getElementById("bal-currency").textContent = data.currency;
      document.getElementById("balance-result").classList.remove("hidden");
    } else {
      showMessage("msg-balance", data.error || "Wallet not found.", "error");
    }
  } catch (err) {
    showMessage(
      "msg-balance",
      "Cannot connect to the server. Make sure the Flask backend is running on port 5000.",
      "error"
    );
    console.error("Balance check error:", err);
  } finally {
    setLoading("btn-check-balance", false);
  }
}

/* ═══════════════════════════════════════════════════════════ */
/* API CALL: FETCH DIRECTORY                                   */
/* ═══════════════════════════════════════════════════════════ */

async function fetchDirectory() {
  const tbody = document.getElementById("dir-tbody");
  if (!tbody) return;
  tbody.innerHTML = `<tr><td colspan="5" style="text-align:center;padding:28px;color:var(--text-muted)">Loading...</td></tr>`;

  try {
    const response = await fetch(`${API_BASE}/users`);
    const data = await response.json();

    if (response.ok && data.success) {
      renderDirectoryTable(data.users);
    } else {
      tbody.innerHTML = `<tr><td colspan="5" style="text-align:center;color:var(--accent-danger)">Failed to load directory.</td></tr>`;
    }
  } catch (err) {
    console.error("Directory fetch error:", err);
    tbody.innerHTML = `<tr><td colspan="5" style="text-align:center;color:var(--accent-danger)">Cannot connect to server.</td></tr>`;
  }
}

function renderDirectoryTable(users) {
  const tbody = document.getElementById("dir-tbody");
  tbody.innerHTML = "";

  if (!users || users.length === 0) {
    tbody.innerHTML = `<tr><td colspan="5" style="text-align:center;padding:28px;color:var(--text-muted)">No users found in database.</td></tr>`;
    return;
  }

  users.forEach((u) => {
    const tr = document.createElement("tr");
    tr.innerHTML = `
      <td><span style="color:var(--text-muted);font-size:0.75rem;">#</span>${u.user_id}</td>
      <td style="font-weight:600;">${u.name}</td>
      <td>
        <div style="font-size:0.85rem">${u.email}</div>
        <div style="font-size:0.75rem;color:var(--text-muted)">${u.phone}</div>
      </td>
      <td><span class="badge badge-success" style="font-size:0.85em;">Wallet #${u.wallet_id}</span></td>
      <td style="font-weight:700;">${formatINR(u.balance)}</td>
    `;
    tbody.appendChild(tr);
  });
}

/* ═══════════════════════════════════════════════════════════ */
/* INIT                                                        */
/* ═══════════════════════════════════════════════════════════ */

// Ensure the Register tab is shown on page load
document.addEventListener("DOMContentLoaded", () => {
  switchTab("register");
});
