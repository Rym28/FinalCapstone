-- =========================
-- ROLES
-- =========================
INSERT INTO roles (role_id, name)
VALUES (1, 'ROLE_USER'),
       (2, 'ROLE_ADMIN'),
       (3, 'ROLE_EMPLOYEE');

-- =========================
-- USERS
-- =========================
-- password for all users = "password" (BCrypt)
INSERT INTO users (user_id, username, password, first_name, last_name, email, phone, enabled)
VALUES (1, 'john_doe', '$2a$10$7QJ6Zk5n5pZ2H8uV8g9UQOZ7wZp2N2oYhO6gkLkH3C6QZP1nJH8dC', 'John', 'Doe',
        'john@example.com', '1111111111', true),
       (2, 'jane_smith', '$2a$10$7QJ6Zk5n5pZ2H8uV8g9UQOZ7wZp2N2oYhO6gkLkH3C6QZP1nJH8dC', 'Jane', 'Smith',
        'jane@example.com', '2222222222', true),
       (3, 'mike_brown', '$2a$10$7QJ6Zk5n5pZ2H8uV8g9UQOZ7wZp2N2oYhO6gkLkH3C6QZP1nJH8dC', 'Mike', 'Brown',
        'mike@example.com', '3333333333', true),
       (4, 'admin', '$2a$10$7QJ6Zk5n5pZ2H8uV8g9UQOZ7wZp2N2oYhO6gkLkH3C6QZP1nJH8dC', 'Admin', 'User',
        'admin@example.com', '9999999999', true),
       (5, 'employee1', '$2a$10$7QJ6Zk5n5pZ2H8uV8g9UQOZ7wZp2N2oYhO6gkLkH3C6QZP1nJH8dC', 'Emily', 'Clark',
        'emily@example.com', '5555555555', true);

-- =========================
-- USER ROLES
-- =========================
INSERT INTO user_role (user_role_id, user_id, role_id)
VALUES (1, 1, 1),
       (2, 2, 1),
       (3, 3, 1),
       (4, 4, 2),
       (5, 5, 3);

-- =========================
-- PRIMARY ACCOUNTS
-- =========================
INSERT INTO primary_accounts (id, account_number, account_balance, user_id)
VALUES (1, 100000001, 4800.00, 1),
       (2, 100000002, 12000.00, 2),
       (3, 100000003, 3000.00, 3),
       (4, 100000004, 55000.00, 4),
       (5, 100000005, 8000.00, 5);

-- =========================
-- SAVINGS ACCOUNTS
-- =========================
INSERT INTO savings_accounts (id, account_number, account_balance, user_id)
VALUES (1, 200000001, 15000.00, 1),
       (2, 200000002, 22000.00, 2),
       (3, 200000003, 5000.00, 3),
       (4, 200000004, 80000.00, 4),
       (5, 200000005, 12000.00, 5);

-- =========================
-- TRANSACTIONS
-- =========================
INSERT INTO transactions (id, date, description, type, status, amount, available_balance, account_number, account_type)
VALUES (1, NOW(), 'Initial Deposit', 'CREDIT', 'COMPLETED', 5000.00, 5000.00, 100000001, 'PRIMARY'),
       (2, NOW(), 'ATM Withdrawal', 'DEBIT', 'COMPLETED', 200.00, 4800.00, 100000001, 'PRIMARY'),
       (3, NOW(), 'Salary Deposit', 'CREDIT', 'COMPLETED', 7000.00, 12000.00, 100000002, 'PRIMARY'),
       (4, NOW(), 'Online Purchase', 'DEBIT', 'COMPLETED', 500.00, 11500.00, 100000002, 'PRIMARY'),
       (5, NOW(), 'Savings Deposit', 'CREDIT', 'COMPLETED', 15000.00, 15000.00, 200000001, 'SAVINGS'),
       (6, NOW(), 'Interest Credit', 'CREDIT', 'COMPLETED', 150.00, 15150.00, 200000001, 'SAVINGS'),
       (7, NOW(), 'Utility Bill Payment', 'DEBIT', 'COMPLETED', 300.00, 2700.00, 100000003, 'PRIMARY'),
       (8, NOW(), 'Large Transfer', 'CREDIT', 'COMPLETED', 50000.00, 55000.00, 100000004, 'PRIMARY');

-- =========================
-- APPOINTMENTS
-- =========================
INSERT INTO appointments (id, date, time, description, user_id, confirmed)
VALUES (1, CURDATE(), '09:00:00', 'Open New Account', 1, false),
       (2, CURDATE(), '11:00:00', 'Credit Card Inquiry', 2, true),
       (3, CURDATE(), '14:00:00', 'Loan Consultation', 3, false),
       (4, DATE_ADD(CURDATE(), INTERVAL 1 DAY), '10:30:00', 'Mortgage Discussion', 1, false),
       (5, DATE_ADD(CURDATE(), INTERVAL 2 DAY), '15:00:00', 'Investment Advice', 4, true),
       (6, DATE_SUB(CURDATE(), INTERVAL 1 DAY), '13:00:00', 'Account Review', 5, true);
