# WalletX — Wallet / Payment Management System

> **Course:** 21CSC205P – DBMS Lab | SRM Institute  
> **Type:** Mini Project | MySQL 8.0 + Flask + Vanilla JS

---

## Project Structure

```
wallet-system/
├── database/
│   └── wallet_system.sql      # Complete DDL + DML + all SQL components
├── backend/
│   ├── app.py                 # Flask REST API (5 endpoints)
│   ├── config.py              # DB credentials
│   ├── db.py                  # MySQL connection factory
│   └── requirements.txt       # Python dependencies
├── frontend/
│   ├── index.html             # Single-page UI
│   ├── style.css              # Dark fintech design
│   └── app.js                 # Vanilla JS with fetch() API
└── README.md
```

---

## Quick Start

### Step 1 — Database Setup

1. Open **MySQL Workbench**
2. Open `database/wallet_system.sql`
3. Run the entire file (Ctrl+Shift+Enter)
4. Verify all 6 tables created: `Users`, `Wallets`, `Transactions`, `Transfers`, `Payments`, `Transaction_Log`

### Step 2 — Backend Setup

```bash
cd backend
pip install -r requirements.txt
```

Edit `config.py` and set your MySQL password:
```python
DB_PASSWORD = "your_actual_mysql_password"
```

Start the server:
```bash
python app.py
```

Server runs at **http://localhost:5000**

### Step 3 — Frontend Setup

Simply open `frontend/index.html` in a browser.  
No build step required. Make sure the Flask backend is running.

---

## API Endpoints

| Method | Endpoint                          | Description               |
|--------|-----------------------------------|---------------------------|
| POST   | `/api/register`                   | Register user + auto-create wallet |
| POST   | `/api/add-money`                  | Credit wallet balance     |
| POST   | `/api/transfer`                   | Transfer between wallets  |
| GET    | `/api/transactions/<wallet_id>`   | Get transaction history   |
| GET    | `/api/balance/<wallet_id>`        | Get current balance       |

---

## API Testing with cURL

### Register a User
```bash
curl -X POST http://localhost:5000/api/register \
  -H "Content-Type: application/json" \
  -d '{"name":"Test User","email":"test@example.com","phone":"9876543210","password":"Password@123"}'
```
**Expected:**
```json
{"success": true, "message": "User registered and wallet created successfully", "user_id": 6, "wallet_id": 6}
```

### Add Money
```bash
curl -X POST http://localhost:5000/api/add-money \
  -H "Content-Type: application/json" \
  -d '{"wallet_id": 6, "amount": 5000}'
```
**Expected:**
```json
{"success": true, "message": "INR 5000.00 credited successfully", "wallet_id": 6, "new_balance": 5000.0}
```

### Transfer Money
```bash
curl -X POST http://localhost:5000/api/transfer \
  -H "Content-Type: application/json" \
  -d '{"sender_wallet_id": 6, "receiver_wallet_id": 1, "amount": 1000}'
```
**Expected:**
```json
{"success": true, "message": "INR 1000.00 transferred from wallet 6 to wallet 1"}
```

### View Transactions
```bash
curl http://localhost:5000/api/transactions/1
```
**Expected:**
```json
{"success": true, "wallet_id": 1, "count": 3, "transactions": [...]}
```

### Check Balance
```bash
curl http://localhost:5000/api/balance/1
```
**Expected:**
```json
{"success": true, "wallet_id": 1, "owner": "Arjun Sharma", "balance": 26000.0, "currency": "INR"}
```

---

## Sample Test Flow

```
1. Register User A (arjun@test.com)         → get wallet_id = 6
2. Add ₹10,000 to wallet 6                  → balance = 10,000
3. Register User B (priya@test.com)         → get wallet_id = 7
4. Transfer ₹3,000 from wallet 6 to 7       → wallet 6 = 7,000 | wallet 7 = 3,000
5. View transactions for wallet 6           → shows CREDIT + TRANSFER
6. Check balance of wallet 7               → shows 3,000
```

---

## DBMS Concepts Covered

| Concept               | Implementation                                    |
|-----------------------|---------------------------------------------------|
| DDL                   | 6 tables with PK, FK, UNIQUE, CHECK, DEFAULT      |
| DML                   | INSERT with realistic Indian data                  |
| DQL                   | 10 SELECT queries (JOIN, subquery, GROUP BY, etc.) |
| Aggregate Functions   | SUM, AVG, MIN, MAX, COUNT                          |
| Views                 | 3 views (user_wallet_summary, etc.)               |
| TCL                   | BEGIN / SAVEPOINT / ROLLBACK / COMMIT              |
| DCL                   | GRANT / REVOKE on two user roles                  |
| Triggers              | prevent_negative_balance, auto_log_transaction     |
| Stored Procedure      | transfer_money() with error handling              |
| Cursor                | generate_transaction_summary()                    |
| Normalization         | UNF → 1NF → 2NF → 3NF                            |
| Concurrency Control   | SELECT FOR UPDATE, isolation levels               |
