# app.py — Flask REST API for Wallet / Payment Management System
# Run: python app.py | Server starts on http://localhost:5000

import os
import hashlib
import mysql.connector
from flask import Flask, request, jsonify, send_from_directory
from db import get_connection

# Serve the frontend from the sibling 'frontend' directory
FRONTEND_DIR = os.path.join(os.path.dirname(__file__), '..', 'frontend')
app = Flask(__name__, static_folder=FRONTEND_DIR, static_url_path='')

# ---------------------------------------------------------------------------
# Helper: hash a plain-text password with SHA-256
# ---------------------------------------------------------------------------
def hash_password(plain: str) -> str:
    return hashlib.sha256(plain.encode("utf-8")).hexdigest()


# ---------------------------------------------------------------------------
# Helper: uniform error response
# ---------------------------------------------------------------------------
def error_response(message: str, code: int = 400):
    return jsonify({"success": False, "error": message}), code


# ---------------------------------------------------------------------------
# POST /api/register
# Body JSON: { "name", "email", "phone", "password" }
# - Hashes password
# - Inserts into Users
# - Auto-creates Wallet with balance=0
# Returns: user_id, wallet_id, success message
# ---------------------------------------------------------------------------
@app.route("/api/register", methods=["POST"])
def register():
    data = request.get_json(silent=True)
    if not data:
        return error_response("Invalid JSON body", 400)

    name     = data.get("name", "").strip()
    email    = data.get("email", "").strip().lower()
    phone    = data.get("phone", "").strip()
    password = data.get("password", "")

    # Basic validation
    if not all([name, email, phone, password]):
        return error_response("All fields (name, email, phone, password) are required", 400)

    if len(phone) < 10:
        return error_response("Phone number must be at least 10 digits", 400)

    pw_hash = hash_password(password)

    conn   = None
    cursor = None
    try:
        conn   = get_connection()
        cursor = conn.cursor()

        # Insert user
        cursor.execute(
            "INSERT INTO Users (name, email, phone, password_hash) VALUES (%s, %s, %s, %s)",
            (name, email, phone, pw_hash),
        )
        user_id = cursor.lastrowid

        # Auto-create wallet with INR 0 balance
        cursor.execute(
            "INSERT INTO Wallets (user_id, balance, currency) VALUES (%s, %s, %s)",
            (user_id, 0.00, "INR"),
        )
        wallet_id = cursor.lastrowid

        conn.commit()

        return jsonify({
            "success"  : True,
            "message"  : "User registered and wallet created successfully",
            "user_id"  : user_id,
            "wallet_id": wallet_id,
        }), 201

    except mysql.connector.IntegrityError as e:
        if conn:
            conn.rollback()
        if "uq_users_email" in str(e) or "Duplicate entry" in str(e):
            return error_response("Email already registered", 409)
        return error_response(str(e), 400)

    except mysql.connector.Error as e:
        if conn:
            conn.rollback()
        return error_response(f"Database error: {e}", 500)

    finally:
        if cursor:
            cursor.close()
        if conn:
            conn.close()


# ---------------------------------------------------------------------------
# POST /api/add-money
# Body JSON: { "wallet_id", "amount" }
# - Credits wallet balance
# - Inserts a CREDIT transaction record
# Returns: new balance
# ---------------------------------------------------------------------------
@app.route("/api/add-money", methods=["POST"])
def add_money():
    data = request.get_json(silent=True)
    if not data:
        return error_response("Invalid JSON body", 400)

    wallet_id = data.get("wallet_id")
    amount    = data.get("amount")

    if wallet_id is None or amount is None:
        return error_response("wallet_id and amount are required", 400)

    try:
        amount = float(amount)
        if amount <= 0:
            return error_response("Amount must be greater than zero", 400)
    except (TypeError, ValueError):
        return error_response("Amount must be a numeric value", 400)

    conn   = None
    cursor = None
    try:
        conn   = get_connection()
        cursor = conn.cursor(dictionary=True)

        # Verify wallet exists (row lock for update)
        cursor.execute(
            "SELECT wallet_id, balance FROM Wallets WHERE wallet_id = %s FOR UPDATE",
            (wallet_id,),
        )
        wallet = cursor.fetchone()
        if not wallet:
            return error_response("Wallet not found", 404)

        # Credit balance
        cursor.execute(
            "UPDATE Wallets SET balance = balance + %s WHERE wallet_id = %s",
            (amount, wallet_id),
        )

        # Insert CREDIT transaction
        cursor.execute(
            "INSERT INTO Transactions (wallet_id, txn_type, amount, status) VALUES (%s, 'CREDIT', %s, 'SUCCESS')",
            (wallet_id, amount),
        )

        conn.commit()

        # Fetch updated balance
        cursor.execute("SELECT balance FROM Wallets WHERE wallet_id = %s", (wallet_id,))
        new_balance = cursor.fetchone()["balance"]

        return jsonify({
            "success"    : True,
            "message"    : f"INR {amount:.2f} credited successfully",
            "wallet_id"  : wallet_id,
            "new_balance": float(new_balance),
        }), 200

    except mysql.connector.Error as e:
        if conn:
            conn.rollback()
        return error_response(f"Database error: {e}", 500)

    finally:
        if cursor:
            cursor.close()
        if conn:
            conn.close()


# ---------------------------------------------------------------------------
# POST /api/transfer
# Body JSON: { "sender_wallet_id", "receiver_wallet_id", "amount" }
# - Calls the stored procedure transfer_money()
# Returns: success or error message
# ---------------------------------------------------------------------------
@app.route("/api/transfer", methods=["POST"])
def transfer():
    data = request.get_json(silent=True)
    if not data:
        return error_response("Invalid JSON body", 400)

    sender   = data.get("sender_wallet_id")
    receiver = data.get("receiver_wallet_id")
    amount   = data.get("amount")

    if None in (sender, receiver, amount):
        return error_response("sender_wallet_id, receiver_wallet_id, and amount are required", 400)

    if sender == receiver:
        return error_response("Sender and receiver wallets must be different", 400)

    try:
        amount = float(amount)
        if amount <= 0:
            return error_response("Transfer amount must be greater than zero", 400)
    except (TypeError, ValueError):
        return error_response("Amount must be a numeric value", 400)

    conn   = None
    cursor = None
    try:
        conn   = get_connection()
        cursor = conn.cursor()

        # Call stored procedure (handles its own transaction internally)
        cursor.callproc("transfer_money", [sender, receiver, amount])

        conn.commit()

        return jsonify({
            "success" : True,
            "message" : f"INR {amount:.2f} transferred from wallet {sender} to wallet {receiver}",
        }), 200

    except mysql.connector.errors.DatabaseError as e:
        if conn:
            conn.rollback()
        # Expose the SIGNAL message text from the procedure
        return error_response(str(e.msg if hasattr(e, "msg") else e), 400)

    except mysql.connector.Error as e:
        if conn:
            conn.rollback()
        return error_response(f"Database error: {e}", 500)

    finally:
        if cursor:
            cursor.close()
        if conn:
            conn.close()


# ---------------------------------------------------------------------------
# GET /api/transactions/<wallet_id>
# Returns all transactions for a wallet with user info
# ---------------------------------------------------------------------------
@app.route("/api/transactions/<int:wallet_id>", methods=["GET"])
def get_transactions(wallet_id: int):
    conn   = None
    cursor = None
    try:
        conn   = get_connection()
        cursor = conn.cursor(dictionary=True)

        # Verify wallet exists
        cursor.execute("SELECT wallet_id FROM Wallets WHERE wallet_id = %s", (wallet_id,))
        if not cursor.fetchone():
            return error_response("Wallet not found", 404)

        # Join across 3 tables: Transactions ← Wallets ← Users
        query = """
            SELECT
                t.txn_id,
                u.name        AS user_name,
                u.email,
                w.wallet_id,
                t.txn_type,
                t.amount,
                t.status,
                t.txn_date
            FROM Transactions t
            INNER JOIN Wallets w ON t.wallet_id = w.wallet_id
            INNER JOIN Users u   ON w.user_id   = u.user_id
            WHERE t.wallet_id = %s
            ORDER BY t.txn_date DESC
        """
        cursor.execute(query, (wallet_id,))
        rows = cursor.fetchall()

        # Convert Decimal/datetime to serialisable types
        for row in rows:
            row["amount"]   = float(row["amount"])
            row["txn_date"] = row["txn_date"].isoformat() if row["txn_date"] else None

        return jsonify({
            "success"     : True,
            "wallet_id"   : wallet_id,
            "transactions": rows,
            "count"       : len(rows),
        }), 200

    except mysql.connector.Error as e:
        return error_response(f"Database error: {e}", 500)

    finally:
        if cursor:
            cursor.close()
        if conn:
            conn.close()


# ---------------------------------------------------------------------------
# GET /api/balance/<wallet_id>
# Returns current wallet balance
# ---------------------------------------------------------------------------
@app.route("/api/balance/<int:wallet_id>", methods=["GET"])
def get_balance(wallet_id: int):
    conn   = None
    cursor = None
    try:
        conn   = get_connection()
        cursor = conn.cursor(dictionary=True)

        cursor.execute(
            "SELECT w.wallet_id, u.name, w.balance, w.currency "
            "FROM Wallets w INNER JOIN Users u ON w.user_id = u.user_id "
            "WHERE w.wallet_id = %s",
            (wallet_id,),
        )
        row = cursor.fetchone()

        if not row:
            return error_response("Wallet not found", 404)

        return jsonify({
            "success"  : True,
            "wallet_id": row["wallet_id"],
            "owner"    : row["name"],
            "balance"  : float(row["balance"]),
            "currency" : row["currency"],
        }), 200

    except mysql.connector.Error as e:
        return error_response(f"Database error: {e}", 500)

    finally:
        if cursor:
            cursor.close()
        if conn:
            conn.close()


# ---------------------------------------------------------------------------
# GET /api/users
# Returns all dummy users and wallets from user_wallet_summary view
# ---------------------------------------------------------------------------
@app.route("/api/users", methods=["GET"])
def get_users():
    conn   = None
    cursor = None
    try:
        conn   = get_connection()
        cursor = conn.cursor(dictionary=True)
        cursor.execute("SELECT * FROM user_wallet_summary ORDER BY user_id")
        rows = cursor.fetchall()
        for row in rows:
            if "balance" in row:
                row["balance"] = float(row["balance"])
            if "wallet_created_at" in row and row["wallet_created_at"]:
                row["wallet_created_at"] = row["wallet_created_at"].isoformat()

        return jsonify({
            "success": True,
            "users": rows
        }), 200
    except mysql.connector.Error as e:
        return error_response(f"Database error: {e}", 500)
    finally:
        if cursor:
            cursor.close()
        if conn:
            conn.close()

# ---------------------------------------------------------------------------
# Serve frontend (index.html + static files)
# ---------------------------------------------------------------------------
@app.route('/', defaults={'path': ''})
@app.route('/<path:path>')
def serve_frontend(path):
    if path and os.path.exists(os.path.join(FRONTEND_DIR, path)):
        return send_from_directory(FRONTEND_DIR, path)
    return send_from_directory(FRONTEND_DIR, 'index.html')


# ---------------------------------------------------------------------------
# CORS headers — allow frontend to call API from any origin
# ---------------------------------------------------------------------------
@app.after_request
def add_cors_headers(response):
    response.headers['Access-Control-Allow-Origin']  = '*'
    response.headers['Access-Control-Allow-Methods'] = 'GET, POST, OPTIONS'
    response.headers['Access-Control-Allow-Headers'] = 'Content-Type'
    return response


# ---------------------------------------------------------------------------
# Entry point
# ---------------------------------------------------------------------------
if __name__ == "__main__":
    app.run(host="0.0.0.0", port=5000, debug=True)
