USE wallet_system;

DROP PROCEDURE IF EXISTS transfer_money;
DROP PROCEDURE IF EXISTS generate_transaction_summary;
DROP TRIGGER IF EXISTS prevent_negative_balance;
DROP TRIGGER IF EXISTS auto_log_transaction;

DELIMITER $$

CREATE TRIGGER prevent_negative_balance
BEFORE UPDATE ON Wallets
FOR EACH ROW
BEGIN
    IF NEW.balance < 0 THEN
        SIGNAL SQLSTATE '45000'
            SET MESSAGE_TEXT = 'Insufficient balance: wallet balance cannot go below zero';
    END IF;
END$$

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

CREATE PROCEDURE transfer_money(
    IN  p_sender_wallet   INT,
    IN  p_receiver_wallet INT,
    IN  p_amount          DECIMAL(10,2)
)
BEGIN
    DECLARE EXIT HANDLER FOR SQLEXCEPTION
    BEGIN
        ROLLBACK;
        RESIGNAL;
    END;

    IF p_amount <= 0 THEN
        SIGNAL SQLSTATE '45000'
            SET MESSAGE_TEXT = 'Transfer amount must be greater than zero';
    END IF;

    START TRANSACTION;

    IF (SELECT balance FROM Wallets WHERE wallet_id = p_sender_wallet FOR UPDATE) < p_amount THEN
        SIGNAL SQLSTATE '45000'
            SET MESSAGE_TEXT = 'Insufficient balance in sender wallet';
    END IF;

    SELECT balance FROM Wallets WHERE wallet_id = p_receiver_wallet FOR UPDATE;

    UPDATE Wallets SET balance = balance - p_amount WHERE wallet_id = p_sender_wallet;
    UPDATE Wallets SET balance = balance + p_amount WHERE wallet_id = p_receiver_wallet;

    INSERT INTO Transactions (wallet_id, txn_type, amount, status)
    VALUES (p_sender_wallet, 'TRANSFER', p_amount, 'SUCCESS');

    INSERT INTO Transfers (txn_id, sender_wallet_id, receiver_wallet_id, note)
    VALUES (LAST_INSERT_ID(), p_sender_wallet, p_receiver_wallet, 'Stored procedure transfer');

    COMMIT;
END$$

CREATE PROCEDURE generate_transaction_summary()
BEGIN
    DECLARE v_done       INT DEFAULT FALSE;
    DECLARE v_type       VARCHAR(20);
    DECLARE v_amount     DECIMAL(12,2);
    DECLARE v_credit_total   DECIMAL(12,2) DEFAULT 0;
    DECLARE v_debit_total    DECIMAL(12,2) DEFAULT 0;
    DECLARE v_transfer_total DECIMAL(12,2) DEFAULT 0;
    DECLARE v_payment_total  DECIMAL(12,2) DEFAULT 0;

    DECLARE txn_cursor CURSOR FOR
        SELECT txn_type, amount FROM Transactions WHERE status = 'SUCCESS';

    DECLARE CONTINUE HANDLER FOR NOT FOUND SET v_done = TRUE;

    OPEN txn_cursor;

    read_loop: LOOP
        FETCH txn_cursor INTO v_type, v_amount;
        IF v_done THEN LEAVE read_loop; END IF;
        CASE v_type
            WHEN 'CREDIT'   THEN SET v_credit_total   = v_credit_total   + v_amount;
            WHEN 'DEBIT'    THEN SET v_debit_total    = v_debit_total    + v_amount;
            WHEN 'TRANSFER' THEN SET v_transfer_total = v_transfer_total + v_amount;
            WHEN 'PAYMENT'  THEN SET v_payment_total  = v_payment_total  + v_amount;
        END CASE;
    END LOOP;

    CLOSE txn_cursor;

    SELECT
        v_credit_total   AS total_credits,
        v_debit_total    AS total_debits,
        v_transfer_total AS total_transfers,
        v_payment_total  AS total_payments,
        (v_credit_total + v_debit_total + v_transfer_total + v_payment_total) AS grand_total;
END$$

DELIMITER ;

SELECT 'Triggers and Procedures loaded OK' AS status;
