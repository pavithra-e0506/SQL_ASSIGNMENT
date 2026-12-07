-- Create database
CREATE DATABASE BankBranchAccountsDB;
USE BankBranchAccountsDB;

-- Create master tables
-- Customer details
CREATE TABLE Customers
(
    CustomerID INT IDENTITY(1,1) PRIMARY KEY,
    CustomerCode VARCHAR(15) UNIQUE NOT NULL,
    CustomerName VARCHAR(100) NOT NULL,
    Email VARCHAR(100) UNIQUE,
    Phone VARCHAR(15),
    Address VARCHAR(250) NOT NULL
);

-- Bank branch details
CREATE TABLE Branches
(
    BranchID INT IDENTITY(1,1) PRIMARY KEY,
    BranchCode VARCHAR(15) UNIQUE NOT NULL,
    BranchName VARCHAR(100) NOT NULL,
    City VARCHAR(50) NOT NULL
);

-- Relationship manager details
CREATE TABLE RelationshipManagers
(
    ManagerID INT IDENTITY(1,1) PRIMARY KEY,
    EmployeeCode VARCHAR(15) UNIQUE NOT NULL,
    ManagerName VARCHAR(100) NOT NULL,
    BranchID INT NOT NULL,

    CONSTRAINT FK_Manager_Branch
    FOREIGN KEY (BranchID)
    REFERENCES Branches(BranchID)
    ON DELETE NO ACTION
);

-- Account type details
CREATE TABLE AccountTypes
(
    AccountTypeID INT IDENTITY(1,1) PRIMARY KEY,
    TypeName VARCHAR(30) UNIQUE NOT NULL,
    MinimumBalance DECIMAL(12,2) NOT NULL,

    CONSTRAINT CK_MinimumBalance
    CHECK (MinimumBalance >= 0)
);

-- create accounts table with JSON column for KYC details
CREATE TABLE Accounts
(
    AccountID INT IDENTITY(1,1) PRIMARY KEY,
    AccountNumber VARCHAR(20) UNIQUE NOT NULL,

    AccountTypeID INT NOT NULL,
    BranchID INT NOT NULL,

    Balance DECIMAL(15,2) NOT NULL,
    OpeningDate DATE NOT NULL,
    AccountStatus VARCHAR(20) DEFAULT 'Active',

    -- SQL Server 2025 native JSON data type
    KYCDetails JSON NOT NULL,

    CONSTRAINT CK_Account_Balance
    CHECK (Balance >= 0),

    CONSTRAINT CK_Account_Status
    CHECK (AccountStatus IN ('Active', 'Inactive', 'Closed')),

    CONSTRAINT CK_Account_KYC
    CHECK (ISJSON(KYCDetails) = 1),

    CONSTRAINT FK_Account_Type
    FOREIGN KEY (AccountTypeID)
    REFERENCES AccountTypes(AccountTypeID)
    ON DELETE NO ACTION,

    CONSTRAINT FK_Account_Branch
    FOREIGN KEY (BranchID)
    REFERENCES Branches(BranchID)
    ON DELETE NO ACTION
);

-- CREATE ACCOUNT HOLDERS TABLE
-- Composite Primary Key: CustomerID + AccountID
-- Supports multiple and joint account holders

CREATE TABLE AccountHolders
(
    CustomerID INT NOT NULL,
    AccountID INT NOT NULL,
    HolderRole VARCHAR(20) DEFAULT 'Primary',

    CONSTRAINT PK_AccountHolders
    PRIMARY KEY (CustomerID, AccountID),

    CONSTRAINT FK_Holder_Customer
    FOREIGN KEY (CustomerID)
    REFERENCES Customers(CustomerID)
    ON DELETE CASCADE,

    CONSTRAINT FK_Holder_Account
    FOREIGN KEY (AccountID)
    REFERENCES Accounts(AccountID)
    ON DELETE CASCADE
);

-- Insert into master tables
INSERT INTO Customers
(CustomerCode, CustomerName, Email, Phone, Address)
VALUES
('C001', 'Arun Kumar', 'arun@gmail.com', '9876543210', 'Coimbatore'),
('C002', 'Divya S', 'divya@gmail.com', '9876543211', 'Chennai'),
('C003', 'Karthik R', 'karthik@gmail.com', '9876543212', 'Salem'),
('C004', 'Priya M', 'priya@gmail.com', '9876543213', 'Coimbatore'),
('C005', 'Rahul K', 'rahul@gmail.com', '9876543214', 'Erode');

INSERT INTO Branches
(BranchCode, BranchName, City)
VALUES
('B001', 'Peelamedu Branch', 'Coimbatore'),
('B002', 'Gandhipuram Branch', 'Coimbatore'),
('B003', 'Anna Nagar Branch', 'Chennai');

INSERT INTO RelationshipManagers
(EmployeeCode, ManagerName, BranchID)
VALUES
('EMP001', 'Priya Sharma', 1),
('EMP002', 'Kumar Raj', 2),
('EMP003', 'Anitha S', 3);

INSERT INTO AccountTypes
(TypeName, MinimumBalance)
VALUES
('Savings', 1000),
('Current', 5000),
('Fixed Deposit', 10000);

-- INSERT ACCOUNT DATA - KYC details are stored as JSON documents
INSERT INTO Accounts
(
    AccountNumber,
    AccountTypeID,
    BranchID,
    Balance,
    OpeningDate,
    AccountStatus,
    KYCDetails
)
VALUES
(
    'ACC1001', 1, 1, 25000.00, '2026-10-05', 'Active',
    '{"Aadhaar":"XXXX1234","PAN":"ABCDE1234F","Verified":true}'
),
(
    'ACC1002', 2, 1, 75000.00, '2026-10-12', 'Active',
    '{"Aadhaar":"XXXX5678","PAN":"FGHIJ5678K","Verified":true}'
),
(
    'ACC1003', 1, 2, 15000.00, '2026-10-20', 'Active',
    '{"Aadhaar":"XXXX9012","PAN":"LMNOP9012Q","Verified":true}'
),
(
    'ACC1004', 3, 3, 100000.00, '2026-09-15', 'Active',
    '{"Aadhaar":"XXXX3456","PAN":"QRSTU3456V","Verified":true}'
),
(
    'ACC1005', 1, 3, 8000.00, '2026-11-05', 'Active',
    '{"Aadhaar":"XXXX7890","PAN":"VWXYZ7890A","Verified":true}'
);

INSERT INTO AccountHolders
(CustomerID, AccountID, HolderRole)
VALUES
(1, 1, 'Primary'),
(1, 2, 'Primary'),
(2, 3, 'Primary'),
(3, 4, 'Primary'),
(4, 5, 'Primary'),
(5, 1, 'Joint');

--verify table data
SELECT * FROM Customers;
SELECT * FROM Branches;
SELECT * FROM RelationshipManagers;
SELECT * FROM AccountTypes;
SELECT * FROM Accounts;
SELECT * FROM AccountHolders;

-- Check whether KYC details contain valid JSON
SELECT
    AccountNumber,
    KYCDetails,
    ISJSON(KYCDetails) AS IsValidJSON
FROM Accounts;

-- Extract individual values from JSON
SELECT
    AccountNumber,
    JSON_VALUE(KYCDetails, '$.PAN') AS PANNumber,
    JSON_VALUE(KYCDetails, '$.Verified') AS VerificationStatus
FROM Accounts;

-- Task 3 : differentiate between DELETE, TRUNCATE and DROP
-- Create a temporary demonstration table

CREATE TABLE DeleteTest
(
    ID INT IDENTITY(1,1) PRIMARY KEY,
    Name VARCHAR(50)
);

-- Insert sample records
INSERT INTO DeleteTest (Name)
VALUES
('Arun'),
('Divya'),
('Karthik');

SELECT * FROM DeleteTest;

-- 1. DELETE: Removes selected records, Identity value is not reset.

DELETE FROM DeleteTest
WHERE ID = 2;

SELECT * FROM DeleteTest;

-- Insert another record to check identity
INSERT INTO DeleteTest (Name)
VALUES ('Rahul');

SELECT * FROM DeleteTest;


-- 2. TRUNCATE: Removes all records, Resets identity value, Cannot use WHERE.

TRUNCATE TABLE DeleteTest;
SELECT * FROM DeleteTest;

-- Insert again to verify identity reset
INSERT INTO DeleteTest (Name)
VALUES ('Priya');

SELECT * FROM DeleteTest;

-- 3. DROP: Removes the complete table structure and data.

DROP TABLE DeleteTest;

-- Recreate table for rollback demonstrations
CREATE TABLE DeleteTest
(
    ID INT IDENTITY(1,1) PRIMARY KEY,
    Name VARCHAR(50)
);

INSERT INTO DeleteTest (Name)
VALUES ('Arun'), ('Divya'), ('Karthik');

-- ROLLBACK DELETE
BEGIN TRANSACTION;

DELETE FROM DeleteTest
WHERE ID = 1;

SELECT * FROM DeleteTest;
ROLLBACK TRANSACTION;

-- Original data is restored
SELECT * FROM DeleteTest;

-- ROLLBACK TRUNCATE
BEGIN TRANSACTION;

TRUNCATE TABLE DeleteTest;

SELECT * FROM DeleteTest;

ROLLBACK TRANSACTION;

-- Original records and identity state are restored
SELECT * FROM DeleteTest;

-- ROLLBACK DROP
BEGIN TRANSACTION;

DROP TABLE DeleteTest;

ROLLBACK TRANSACTION;

-- Table structure and records are restored
SELECT * FROM DeleteTest;

-- Task 4 : Create an archive table to log account operations (INSERT, UPDATE, DELETE) 
-- output clause is used to capture the old and new values during these operations.
CREATE TABLE AccountArchive
(
    ArchiveID INT IDENTITY(1,1) PRIMARY KEY,
    AccountID INT,
    AccountNumber VARCHAR(20),
    Balance DECIMAL(15,2),
    OperationType VARCHAR(20),
    ArchiveDate DATETIME2 DEFAULT SYSDATETIME()
);

-- OUTPUT DURING INSERT - inserted returns newly inserted values.
INSERT INTO Accounts
(
    AccountNumber,
    AccountTypeID,
    BranchID,
    Balance,
    OpeningDate,
    AccountStatus,
    KYCDetails
)
OUTPUT
    inserted.AccountID,
    inserted.AccountNumber,
    inserted.Balance,
    'INSERT'
INTO AccountArchive
(
    AccountID,
    AccountNumber,
    Balance,
    OperationType
)
VALUES
(
    'ACC1006',
    1,
    1,
    30000.00,
    '2026-11-10',
    'Active',
    '{"Aadhaar":"XXXX1122","PAN":"ABCDE1122F","Verified":true}'
);

--OUTPUT DURING UPDATE - deleted returns old values before modification
UPDATE Accounts
SET Balance = 40000.00
OUTPUT
    deleted.AccountID,
    deleted.AccountNumber,
    deleted.Balance,
    'UPDATE_OLD'
INTO AccountArchive
(
    AccountID,
    AccountNumber,
    Balance,
    OperationType
)
WHERE AccountNumber = 'ACC1006';

-- Capture updated values separately
UPDATE Accounts
SET Balance = 45000.00
OUTPUT
    inserted.AccountID,
    inserted.AccountNumber,
    inserted.Balance,
    'UPDATE_NEW'
INTO AccountArchive
(
    AccountID,
    AccountNumber,
    Balance,
    OperationType
)
WHERE AccountNumber = 'ACC1006';

-- OUTPUT DURING DELETE- deleted returns the deleted record values
DELETE FROM Accounts
OUTPUT
    deleted.AccountID,
    deleted.AccountNumber,
    deleted.Balance,
    'DELETE'
INTO AccountArchive
(
    AccountID,
    AccountNumber,
    Balance,
    OperationType
)
WHERE AccountNumber = 'ACC1006';

-- Verify archive records
SELECT * FROM AccountArchive;

-- WHERE clause with AND, OR, IN, BETWEEN and LIKE operators
-- retrieve accounts opened in the last quarter with a balance above a threshold
--use column and table aliases.

SELECT *
FROM Accounts
WHERE Balance > 20000;

-- AND operator: both conditions must be true
SELECT *
FROM Accounts
WHERE Balance > 20000
AND AccountStatus = 'Active';

--OR operator: either condition can be true
SELECT *
FROM Accounts
WHERE BranchID = 1
OR BranchID = 3;

-- IN operator: matches any value in a list
SELECT *
FROM Accounts
WHERE AccountTypeID IN (1, 2);

-- BETWEEN operator: includes both boundary values
SELECT *
FROM Accounts
WHERE Balance BETWEEN 10000 AND 50000;

-- LIKE operator: pattern matching
-- Retrieve customers whose names start with 'A'
SELECT *
FROM Customers
WHERE CustomerName LIKE 'A%';

-- Additional LIKE examples

SELECT * FROM Customers
WHERE CustomerName LIKE '%a';

SELECT * FROM Customers
WHERE CustomerName LIKE '%ar%';

SELECT * FROM Customers
WHERE CustomerName LIKE '_a%';

/*============================================================
  TASK 5: COMBINED ACCOUNT REPORT
  Requirement:
  Retrieve accounts opened in the previous calendar quarter
  with balance above a specified threshold.

  Current date: November 19, 2026
  Previous quarter: Q3 2026
  Start date: July 1, 2026
  End date (exclusive): October 1, 2026
============================================================*/

DECLARE @BalanceThreshold DECIMAL(15,2) = 10000;

DECLARE @QuarterStart DATE = '2026-07-01';
DECLARE @QuarterEnd DATE = '2026-10-01';

SELECT
    A.AccountNumber,
    C.CustomerName,
    AT.TypeName AS AccountType,
    B.BranchName,
    RM.ManagerName,
    A.Balance,
    A.OpeningDate,
    A.AccountStatus

FROM Accounts AS A

INNER JOIN AccountTypes AS AT
    ON A.AccountTypeID = AT.AccountTypeID

INNER JOIN Branches AS B
    ON A.BranchID = B.BranchID

INNER JOIN RelationshipManagers AS RM
    ON B.BranchID = RM.BranchID

INNER JOIN AccountHolders AS AH
    ON A.AccountID = AH.AccountID
    AND AH.HolderRole = 'Primary'

INNER JOIN Customers AS C
    ON AH.CustomerID = C.CustomerID

WHERE
    A.OpeningDate >= @QuarterStart
    AND A.OpeningDate < @QuarterEnd
    AND A.Balance > @BalanceThreshold
    AND A.AccountTypeID IN (1, 2)
    AND A.AccountStatus = 'Active'
    AND C.CustomerName LIKE 'A%'

ORDER BY A.Balance DESC;

-- View remaining accounts
SELECT * FROM Accounts;

-- View all archive operations
SELECT
    ArchiveID,
    AccountNumber,
    Balance,
    OperationType,
    ArchiveDate
FROM AccountArchive
ORDER BY ArchiveID;