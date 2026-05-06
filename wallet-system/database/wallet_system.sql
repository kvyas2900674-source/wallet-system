-- ============================================================
-- WALLET / PAYMENT MANAGEMENT SYSTEM
-- Course: 21CSC205P – DBMS Lab | SRM Institute
-- MySQL 8.0 Compatible | Workbench-Ready
-- ============================================================

-- ============================================================
-- SECTION 2.1 — DDL: DATABASE AND TABLE CREATION
-- ============================================================

DROP DATABASE IF EXISTS wallet_system;
CREATE DATABASE wallet_system
  CHARACTER SET utf8mb4
  COLLATE utf8mb4_unicode_ci;

USE wallet_system;

-- TABLE 1: Users
CREATE TABLE Users (
    user_id       INT            NOT NULL AUTO_INCREMENT,
    name          VARCHAR(100)   NOT NULL,
    email         VARCHAR(150)   NOT NULL,
    phone         VARCHAR(15)    NOT NULL,
    password_hash VARCHAR(64)    NOT NULL,
    created_at    DATETIME       NOT NULL DEFAULT CURRENT_TIMESTAMP,
    PRIMARY KEY (user_id),
    UNIQUE KEY uq_users_email (email)
) ENGINE=InnoDB;

-- TABLE 2: Wallets
CREATE TABLE Wallets (
    wallet_id  INT             NOT NULL AUTO_INCREMENT,
    user_id    INT             NOT NULL,
    balance    DECIMAL(12, 2)  NOT NULL DEFAULT 0.00,
    currency   VARCHAR(10)     NOT NULL DEFAULT 'INR',
    created_at DATETIME        NOT NULL DEFAULT CURRENT_TIMESTAMP,
    PRIMARY KEY (wallet_id),
    UNIQUE KEY uq_wallets_user (user_id),
    CONSTRAINT fk_wallets_user FOREIGN KEY (user_id)
        REFERENCES Users(user_id) ON DELETE CASCADE ON UPDATE CASCADE,
    CONSTRAINT chk_balance CHECK (balance >= 0)
) ENGINE=InnoDB;

-- TABLE 3: Transactions
CREATE TABLE Transactions (
    txn_id    INT              NOT NULL AUTO_INCREMENT,
    wallet_id INT              NOT NULL,
    txn_type  ENUM('CREDIT','DEBIT','TRANSFER','PAYMENT') NOT NULL,
    amount    DECIMAL(12, 2)   NOT NULL,
    status    ENUM('PENDING','SUCCESS','FAILED')          NOT NULL DEFAULT 'PENDING',
    txn_date  DATETIME         NOT NULL DEFAULT CURRENT_TIMESTAMP,
    PRIMARY KEY (txn_id),
    CONSTRAINT fk_txn_wallet FOREIGN KEY (wallet_id)
        REFERENCES Wallets(wallet_id) ON DELETE RESTRICT ON UPDATE CASCADE,
    CONSTRAINT chk_amount CHECK (amount > 0)
) ENGINE=InnoDB;

-- TABLE 4: Transfers
CREATE TABLE Transfers (
    transfer_id        INT          NOT NULL AUTO_INCREMENT,
    txn_id             INT          NOT NULL,
    sender_wallet_id   INT          NOT NULL,
    receiver_wallet_id INT          NOT NULL,
    note               VARCHAR(255) DEFAULT NULL,
    PRIMARY KEY (transfer_id),
    UNIQUE KEY uq_transfer_txn (txn_id),
    CONSTRAINT fk_transfer_txn      FOREIGN KEY (txn_id)
        REFERENCES Transactions(txn_id) ON DELETE CASCADE ON UPDATE CASCADE,
    CONSTRAINT fk_transfer_sender   FOREIGN KEY (sender_wallet_id)
        REFERENCES Wallets(wallet_id) ON DELETE RESTRICT ON UPDATE CASCADE,
    CONSTRAINT fk_transfer_receiver FOREIGN KEY (receiver_wallet_id)
        REFERENCES Wallets(wallet_id) ON DELETE RESTRICT ON UPDATE CASCADE
) ENGINE=InnoDB;

-- TABLE 5: Payments
CREATE TABLE Payments (
    payment_id   INT          NOT NULL AUTO_INCREMENT,
    txn_id       INT          NOT NULL,
    merchant_name VARCHAR(150) NOT NULL,
    category     VARCHAR(100) NOT NULL DEFAULT 'General',
    reference_no VARCHAR(50)  NOT NULL,
    PRIMARY KEY (payment_id),
    UNIQUE KEY uq_payment_txn (txn_id),
    CONSTRAINT fk_payment_txn FOREIGN KEY (txn_id)
        REFERENCES Transactions(txn_id) ON DELETE CASCADE ON UPDATE CASCADE
) ENGINE=InnoDB;

-- TABLE 6: Transaction_Log
CREATE TABLE Transaction_Log (
    log_id      INT          NOT NULL AUTO_INCREMENT,
    txn_id      INT          NOT NULL,
    log_message TEXT         NOT NULL,
    logged_at   DATETIME     NOT NULL DEFAULT CURRENT_TIMESTAMP,
    PRIMARY KEY (log_id),
    CONSTRAINT fk_log_txn FOREIGN KEY (txn_id)
        REFERENCES Transactions(txn_id) ON DELETE CASCADE ON UPDATE CASCADE
) ENGINE=InnoDB;


-- ============================================================
-- SECTION 2.2 — DML: INSERT SAMPLE DATA
-- ============================================================

-- INSERT 5 Users (Indian names, realistic data)
-- Passwords are SHA-256 hashes of "Password@123"
INSERT INTO Users (name, email, phone, password_hash) VALUES
('Arjun Sharma',   'arjun.sharma@gmail.com',   '9876543210',
 'ef92b778bafe771207987d4e4adf92abf6f85df4e9aa2a87a0abf6b2e1234ba'),
('Priya Mehta',    'priya.mehta@yahoo.com',     '9823456781',
 'ef92b778bafe771207987d4e4adf92abf6f85df4e9aa2a87a0abf6b2e1234ba'),
('Rohan Verma',    'rohan.verma@outlook.com',   '9812345672',
 'ef92b778bafe771207987d4e4adf92abf6f85df4e9aa2a87a0abf6b2e1234ba'),
('Sneha Nair',     'sneha.nair@gmail.com',      '9765432103',
 'ef92b778bafe771207987d4e4adf92abf6f85df4e9aa2a87a0abf6b2e1234ba'),
('Kiran Patel',    'kiran.patel@rediffmail.com','9711234564',
 'ef92b778bafe771207987d4e4adf92abf6f85df4e9aa2a87a0abf6b2e1234ba');

-- INSERT 5 Wallets (one per user, realistic INR balances)
INSERT INTO Wallets (user_id, balance, currency) VALUES
(1, 25000.00, 'INR'),
(2, 14500.75, 'INR'),
(3,  8200.50, 'INR'),
(4, 31000.00, 'INR'),
(5,  5750.25, 'INR');

-- INSERT 8 Transactions (mix of all types)
INSERT INTO Transactions (wallet_id, txn_type, amount, status, txn_date) VALUES
(1, 'CREDIT',   10000.00, 'SUCCESS', '2026-01-05 10:00:00'),  -- txn_id=1
(1, 'DEBIT',     2000.00, 'SUCCESS', '2026-01-10 11:30:00'),  -- txn_id=2
(1, 'TRANSFER',  5000.00, 'SUCCESS', '2026-01-15 14:00:00'),  -- txn_id=3 (sender side)
(2, 'CREDIT',    5000.00, 'SUCCESS', '2026-01-15 14:00:01'),  -- txn_id=4 (receiver side)
(2, 'PAYMENT',   1200.50, 'SUCCESS', '2026-01-20 09:15:00'),  -- txn_id=5
(3, 'PAYMENT',    350.00, 'SUCCESS', '2026-01-22 18:45:00'),  -- txn_id=6
(4, 'TRANSFER',  3000.00, 'SUCCESS', '2026-01-25 12:00:00'),  -- txn_id=7 (sender side)
(5, 'CREDIT',    3000.00, 'FAILED',  '2026-01-25 12:00:01');  -- txn_id=8

-- INSERT 3 Transfers
INSERT INTO Transfers (txn_id, sender_wallet_id, receiver_wallet_id, note) VALUES
(3, 1, 2, 'Monthly rent share'),
(7, 4, 5, 'Splitting dinner bill'),
(4, 1, 2, 'Linked receiver credit entry');

-- INSERT 3 Payments
INSERT INTO Payments (txn_id, merchant_name, category, reference_no) VALUES
(5, 'Amazon India',     'Shopping',    'AMZ-INV-20260120-005'),
(6, 'Swiggy',           'Food',        'SWG-ORD-20260122-348'),
(2, 'BSNL Broadband',   'Utilities',   'BSNL-BILL-JAN-2026');

-- INSERT Transaction Log entries for all 8 transactions
INSERT INTO Transaction_Log (txn_id, log_message) VALUES
(1, 'CREDIT of INR 10000.00 processed successfully for wallet_id=1'),
(2, 'DEBIT of INR 2000.00 processed successfully for wallet_id=1'),
(3, 'TRANSFER of INR 5000.00 initiated from wallet_id=1 to wallet_id=2'),
(4, 'CREDIT of INR 5000.00 received by wallet_id=2 from wallet_id=1'),
(5, 'PAYMENT of INR 1200.50 to Amazon India by wallet_id=2; ref AMZ-INV-20260120-005'),
(6, 'PAYMENT of INR 350.00 to Swiggy by wallet_id=3; ref SWG-ORD-20260122-348'),
(7, 'TRANSFER of INR 3000.00 initiated from wallet_id=4 to wallet_id=5'),
(8, 'CREDIT of INR 3000.00 FAILED for wallet_id=5; transaction rolled back');


-- ============================================================
-- SECTION 2.3 — DQL: SELECT QUERIES
-- ============================================================

-- Q1: SELECT all users with their wallet balance (INNER JOIN)
SELECT u.user_id, u.name, u.email, w.wallet_id, w.balance, w.currency
FROM Users u
INNER JOIN Wallets w ON u.user_id = w.user_id
ORDER BY u.user_id;

-- Q2: SELECT all transactions for a specific user (JOIN across 3 tables)
SELECT u.name, w.wallet_id, t.txn_id, t.txn_type, t.amount, t.status, t.txn_date
FROM Users u
INNER JOIN Wallets w     ON u.user_id  = w.user_id
INNER JOIN Transactions t ON w.wallet_id = t.wallet_id
WHERE u.user_id = 1
ORDER BY t.txn_date DESC;

-- Q3: SELECT total amount sent by each user (GROUP BY + SUM)
SELECT u.name, SUM(t.amount) AS total_sent
FROM Users u
INNER JOIN Wallets w      ON u.user_id   = w.user_id
INNER JOIN Transactions t ON w.wallet_id  = t.wallet_id
WHERE t.txn_type IN ('DEBIT', 'TRANSFER', 'PAYMENT')
  AND t.status = 'SUCCESS'
GROUP BY u.user_id, u.name
ORDER BY total_sent DESC;

-- Q4: SELECT users with balance above average (Subquery)
SELECT u.name, w.balance
FROM Users u
INNER JOIN Wallets w ON u.user_id = w.user_id
WHERE w.balance > (SELECT AVG(balance) FROM Wallets);

-- Q5: SELECT top 3 wallets by balance (ORDER BY + LIMIT)
SELECT w.wallet_id, u.name, w.balance, w.currency
FROM Wallets w
INNER JOIN Users u ON w.user_id = u.user_id
ORDER BY w.balance DESC
LIMIT 3;

-- Q6: SELECT transaction count per wallet (COUNT + GROUP BY)
SELECT w.wallet_id, u.name, COUNT(t.txn_id) AS txn_count
FROM Wallets w
INNER JOIN Users u         ON w.user_id   = u.user_id
LEFT  JOIN Transactions t  ON w.wallet_id  = t.wallet_id
GROUP BY w.wallet_id, u.name
ORDER BY txn_count DESC;

-- Q7: LEFT JOIN to find users with no transactions
SELECT u.name, u.email, w.wallet_id
FROM Users u
INNER JOIN Wallets w      ON u.user_id   = w.user_id
LEFT  JOIN Transactions t ON w.wallet_id  = t.wallet_id
WHERE t.txn_id IS NULL;

-- Q8: SELECT all failed transactions (WHERE + ENUM filter)
SELECT t.txn_id, u.name, t.txn_type, t.amount, t.txn_date
FROM Transactions t
INNER JOIN Wallets w ON t.wallet_id = w.wallet_id
INNER JOIN Users u   ON w.user_id   = u.user_id
WHERE t.status = 'FAILED'
ORDER BY t.txn_date DESC;

-- Q9: LIKE search on merchant name in Payments
SELECT p.payment_id, p.merchant_name, p.category, p.reference_no, t.amount, t.txn_date
FROM Payments p
INNER JOIN Transactions t ON p.txn_id = t.txn_id
WHERE p.merchant_name LIKE '%Amazon%';

-- Q10: Date-range filter on Transactions
SELECT t.txn_id, u.name, t.txn_type, t.amount, t.status, t.txn_date
FROM Transactions t
INNER JOIN Wallets w ON t.wallet_id = w.wallet_id
INNER JOIN Users u   ON w.user_id   = u.user_id
WHERE t.txn_date BETWEEN '2026-01-14 00:00:00' AND '2026-01-25 23:59:59'
ORDER BY t.txn_date;


-- ============================================================
-- SECTION 2.4 — AGGREGATE FUNCTIONS
-- ============================================================

-- Total transaction volume (all successful)
SELECT SUM(amount) AS total_transaction_volume
FROM Transactions
WHERE status = 'SUCCESS';

-- Average wallet balance
SELECT AVG(balance)   AS avg_wallet_balance,
       MIN(balance)   AS min_wallet_balance,
       MAX(balance)   AS max_wallet_balance
FROM Wallets;

-- Max and min single transaction amounts
SELECT MAX(amount) AS max_transaction, MIN(amount) AS min_transaction
FROM Transactions;

-- Count of transactions per type
SELECT txn_type, COUNT(*) AS count, SUM(amount) AS total_amount
FROM Transactions
GROUP BY txn_type
ORDER BY count DESC;


-- ============================================================
-- SECTION 2.5 — VIEWS
-- ============================================================

-- VIEW 1: user_wallet_summary
CREATE OR REPLACE VIEW user_wallet_summary AS
    SELECT
        u.user_id,
        u.name,
        u.email,
        u.phone,
        w.wallet_id,
        w.balance,
        w.currency,
        w.created_at AS wallet_created_at
    FROM Users u
    INNER JOIN Wallets w ON u.user_id = w.user_id;

-- VIEW 2: transaction_history (full transaction detail with names)
CREATE OR REPLACE VIEW transaction_history AS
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
    INNER JOIN Users u   ON w.user_id   = u.user_id;

-- VIEW 3: payment_summary (payments with merchant + user info)
CREATE OR REPLACE VIEW payment_summary AS
    SELECT
        p.payment_id,
        u.name         AS user_name,
        p.merchant_name,
        p.category,
        t.amount,
        p.reference_no,
        t.txn_date
    FROM Payments p
    INNER JOIN Transactions t ON p.txn_id   = t.txn_id
    INNER JOIN Wallets w      ON t.wallet_id = w.wallet_id
    INNER JOIN Users u        ON w.user_id   = u.user_id;

-- Sample usage of views:
SELECT * FROM user_wallet_summary;
SELECT * FROM transaction_history ORDER BY txn_date DESC;
SELECT * FROM payment_summary;


-- ============================================================
-- SECTION 2.6 — TCL: TRANSACTION CONTROL
-- ============================================================
-- Demonstration: Transfer INR 2000 from wallet 1 to wallet 2

START TRANSACTION;

SAVEPOINT before_transfer;

-- Step 1: Deduct from sender
UPDATE Wallets
SET balance = balance - 2000.00
WHERE wallet_id = 1;

-- Step 2: Credit to receiver
UPDATE Wallets
SET balance = balance + 2000.00
WHERE wallet_id = 2;

-- Step 3: Insert transaction record for sender (TRANSFER)
INSERT INTO Transactions (wallet_id, txn_type, amount, status)
VALUES (1, 'TRANSFER', 2000.00, 'SUCCESS');

-- Step 4: Insert transfer record
INSERT INTO Transfers (txn_id, sender_wallet_id, receiver_wallet_id, note)
VALUES (LAST_INSERT_ID(), 1, 2, 'TCL demo transfer');

-- Simulate: If any step above fails, run:
--   ROLLBACK TO before_transfer;
-- Then:
--   ROLLBACK;

-- All steps succeeded:
COMMIT;


-- ============================================================
-- SECTION 2.7 — DCL: ACCESS CONTROL
-- ============================================================

-- Application user (read, write, but cannot update Wallets directly)
CREATE USER IF NOT EXISTS 'wallet_app'@'localhost'
    IDENTIFIED BY 'SecurePass@123';

GRANT SELECT, INSERT
    ON wallet_system.*
    TO 'wallet_app'@'localhost';

-- Read-only user for reporting / auditing
CREATE USER IF NOT EXISTS 'wallet_readonly'@'localhost'
    IDENTIFIED BY 'ReadOnly@456';

GRANT SELECT
    ON wallet_system.*
    TO 'wallet_readonly'@'localhost';

GRANT UPDATE ON wallet_system.Transactions  TO 'wallet_app'@'localhost';
GRANT UPDATE ON wallet_system.Transfers     TO 'wallet_app'@'localhost';
GRANT UPDATE ON wallet_system.Payments      TO 'wallet_app'@'localhost';
GRANT UPDATE ON wallet_system.Transaction_Log TO 'wallet_app'@'localhost';

FLUSH PRIVILEGES;


-- ============================================================
-- SECTION 2.8 — TRIGGERS
-- ============================================================

DELIMITER $$

-- TRIGGER 1: prevent_negative_balance
-- Fires BEFORE UPDATE on Wallets to block insufficient-balance updates
CREATE TRIGGER prevent_negative_balance
BEFORE UPDATE ON Wallets
FOR EACH ROW
BEGIN
    IF NEW.balance < 0 THEN
        SIGNAL SQLSTATE '45000'
            SET MESSAGE_TEXT = 'Insufficient balance: wallet balance cannot go below zero';
    END IF;
END$$

-- TRIGGER 2: auto_log_transaction
-- Fires AFTER INSERT on Transactions to write an audit entry automatically
CREATE TRIGGER auto_log_transaction
AFTER INSERT ON Transactions
FOR EACH ROW
BEGIN
    DECLARE v_msg TEXT;
    SET v_msg = CONCAT(
        'Auto-log: txn_id=', NEW.txn_id,
        ' | type=', NEW.txn_type,
        ' | amount=INR ', FORMAT(NEW.amount, 2),
        ' | status=', NEW.status,
        ' | wallet_id=', NEW.wallet_id
    );
    INSERT INTO Transaction_Log (txn_id, log_message)
    VALUES (NEW.txn_id, v_msg);
END$$

DELIMITER ;


-- ============================================================
-- SECTION 2.9 — STORED PROCEDURE: transfer_money
-- ============================================================

DELIMITER $$

CREATE PROCEDURE transfer_money(
    IN  p_sender_wallet   INT,
    IN  p_receiver_wallet INT,
    IN  p_amount          DECIMAL(10,2)
)
BEGIN
    -- Error handler: rolls back on any SQL exception
    DECLARE EXIT HANDLER FOR SQLEXCEPTION
    BEGIN
        ROLLBACK;
        RESIGNAL;
    END;

    -- Validate amount
    IF p_amount <= 0 THEN
        SIGNAL SQLSTATE '45000'
            SET MESSAGE_TEXT = 'Transfer amount must be greater than zero';
    END IF;

    START TRANSACTION;

    -- Check sender has sufficient balance (with row lock)
    IF (SELECT balance FROM Wallets WHERE wallet_id = p_sender_wallet FOR UPDATE) < p_amount THEN
        SIGNAL SQLSTATE '45000'
            SET MESSAGE_TEXT = 'Insufficient balance in sender wallet';
    END IF;

    -- Lock receiver row
    SELECT balance FROM Wallets WHERE wallet_id = p_receiver_wallet FOR UPDATE;

    -- Deduct from sender
    UPDATE Wallets
    SET balance = balance - p_amount
    WHERE wallet_id = p_sender_wallet;

    -- Credit to receiver
    UPDATE Wallets
    SET balance = balance + p_amount
    WHERE wallet_id = p_receiver_wallet;

    -- Insert sender-side transaction record
    INSERT INTO Transactions (wallet_id, txn_type, amount, status)
    VALUES (p_sender_wallet, 'TRANSFER', p_amount, 'SUCCESS');

    -- Insert transfer detail record
    INSERT INTO Transfers (txn_id, sender_wallet_id, receiver_wallet_id, note)
    VALUES (LAST_INSERT_ID(), p_sender_wallet, p_receiver_wallet, 'Stored procedure transfer');

    COMMIT;
END$$

DELIMITER ;

-- Example call:
-- CALL transfer_money(1, 2, 500.00);


-- ============================================================
-- SECTION 2.10 — CURSOR: generate_transaction_summary
-- ============================================================

DELIMITER $$

CREATE PROCEDURE generate_transaction_summary()
BEGIN
    -- Variables for cursor
    DECLARE v_done       INT DEFAULT FALSE;
    DECLARE v_type       VARCHAR(20);
    DECLARE v_amount     DECIMAL(12,2);

    -- Accumulators
    DECLARE v_credit_total   DECIMAL(12,2) DEFAULT 0;
    DECLARE v_debit_total    DECIMAL(12,2) DEFAULT 0;
    DECLARE v_transfer_total DECIMAL(12,2) DEFAULT 0;
    DECLARE v_payment_total  DECIMAL(12,2) DEFAULT 0;

    -- Declare cursor over all successful transactions
    DECLARE txn_cursor CURSOR FOR
        SELECT txn_type, amount
        FROM Transactions
        WHERE status = 'SUCCESS';

    -- Handler: exit loop when no more rows
    DECLARE CONTINUE HANDLER FOR NOT FOUND SET v_done = TRUE;

    OPEN txn_cursor;

    read_loop: LOOP
        FETCH txn_cursor INTO v_type, v_amount;

        IF v_done THEN
            LEAVE read_loop;
        END IF;

        -- Accumulate by type
        CASE v_type
            WHEN 'CREDIT'   THEN SET v_credit_total   = v_credit_total   + v_amount;
            WHEN 'DEBIT'    THEN SET v_debit_total    = v_debit_total    + v_amount;
            WHEN 'TRANSFER' THEN SET v_transfer_total = v_transfer_total + v_amount;
            WHEN 'PAYMENT'  THEN SET v_payment_total  = v_payment_total  + v_amount;
        END CASE;
    END LOOP;

    CLOSE txn_cursor;

    -- Output summary
    SELECT
        v_credit_total   AS total_credits,
        v_debit_total    AS total_debits,
        v_transfer_total AS total_transfers,
        v_payment_total  AS total_payments,
        (v_credit_total + v_debit_total + v_transfer_total + v_payment_total) AS grand_total;
END$$

DELIMITER ;

-- Example call:
-- CALL generate_transaction_summary();


-- ============================================================
-- SECTION 2.11 — NORMALIZATION (Commented for reference)
-- ============================================================

/*
=== UNNORMALIZED FORM (UNF) ===
A single flat table combining all data:

  FlatWalletData(
    user_id, user_name, email, phone,
    wallet_id, balance,
    txn_id1, txn_type1, amount1, status1,
    txn_id2, txn_type2, amount2, status2,
    merchant_name, reference_no
  )

  Anomalies in UNF:
  - INSERT anomaly: Cannot add a transaction without duplicating user info
  - UPDATE anomaly: Changing user_name requires updating multiple rows
  - DELETE anomaly: Deleting last transaction deletes user record too
  - Repeating groups: txn_id1/txn_id2 columns break atomic rule

=== FIRST NORMAL FORM (1NF) ===
Remove repeating groups. Ensure each column holds atomic values.

  UserTransactions(
    user_id, user_name, email, phone,
    wallet_id, balance,
    txn_id, txn_type, amount, status, txn_date,
    merchant_name, reference_no
  )

  Fix: One row per transaction; no repeating columns.
  Still has redundancy: user_name/email repeated for every transaction.

=== SECOND NORMAL FORM (2NF) ===
Remove partial dependencies (all non-key attrs must depend on full PK).
Composite key was: (user_id, txn_id)

  Partial dependencies found:
  - user_name, email, phone → depend only on user_id (not txn_id)
  - balance → depends only on wallet_id

  Split result:
  Users(user_id PK, user_name, email, phone)
  Wallets(wallet_id PK, user_id FK, balance)
  Transactions(txn_id PK, wallet_id FK, txn_type, amount, status, txn_date,
               merchant_name, reference_no)

=== THIRD NORMAL FORM (3NF) ===
Remove transitive dependencies (non-key → non-key dependencies).

  In Transactions table:
  - merchant_name, reference_no → not directly related to txn_id;
    they depend on whether txn_type = 'PAYMENT'
  - Transitive: txn_id → txn_type → merchant_name (indirect)

  Split result:
  Transactions(txn_id PK, wallet_id FK, txn_type, amount, status, txn_date)
  Payments(payment_id PK, txn_id FK, merchant_name, category, reference_no)
  Transfers(transfer_id PK, txn_id FK, sender_wallet_id FK, receiver_wallet_id FK, note)
  Transaction_Log(log_id PK, txn_id FK, log_message, logged_at)

  FINAL SCHEMA (3NF) matches the 6-table design defined in DDL above. ✓
*/


-- ============================================================
-- SECTION 2.12 — CONCURRENCY CONTROL
-- ============================================================

/*
=== LOST UPDATE PROBLEM ===

Scenario: Two sessions read wallet_id=1 balance simultaneously (INR 10,000).
  Session A deducts INR 3,000 → writes 7,000.
  Session B deducts INR 2,000 → reads OLD value, writes 8,000.
  Final balance: INR 8,000 (should be 5,000). INR 3,000 lost!

=== SOLUTION: SELECT ... FOR UPDATE (Pessimistic Locking) ===
*/

-- Session A (safe transfer with row-level lock):
START TRANSACTION;
SELECT balance FROM Wallets WHERE wallet_id = 1 FOR UPDATE;   -- acquires lock
UPDATE Wallets SET balance = balance - 3000 WHERE wallet_id = 1;
COMMIT;

-- Session B must wait for Session A to COMMIT before reading.

-- Isolation Level Examples:
-- (Run these before starting a transaction)

-- Allows dirty reads (not recommended for financial systems)
-- SET TRANSACTION ISOLATION LEVEL READ UNCOMMITTED;

-- Prevents dirty reads; allows non-repeatable reads
SET TRANSACTION ISOLATION LEVEL READ COMMITTED;
START TRANSACTION;
SELECT balance FROM Wallets WHERE wallet_id = 1;
COMMIT;

-- Prevents dirty + non-repeatable reads; allows phantom reads
-- SET TRANSACTION ISOLATION LEVEL REPEATABLE READ;   -- MySQL default

-- Full isolation: prevents dirty, non-repeatable, and phantom reads
SET TRANSACTION ISOLATION LEVEL SERIALIZABLE;
START TRANSACTION;
SELECT balance FROM Wallets WHERE wallet_id = 1;
COMMIT;

/*
=== ISOLATION LEVEL SUMMARY ===

| Level            | Dirty Read | Non-Repeatable | Phantom |
|------------------|------------|----------------|---------|
| READ UNCOMMITTED | Possible   | Possible       | Possible|
| READ COMMITTED   | Prevented  | Possible       | Possible|
| REPEATABLE READ  | Prevented  | Prevented      | Possible|
| SERIALIZABLE     | Prevented  | Prevented      | Prevented|

Production Recommendation: REPEATABLE READ (MySQL default) for most
wallet operations; SERIALIZABLE for critical balance checks.
*/

-- ============================================================
-- END OF wallet_system.sql
-- ============================================================
