USE BankBranchAccountsDB;
GO

-- TASK 1: Create transaction and audit tables

CREATE TABLE dbo.AccountTransaction (
    TransactionID INT IDENTITY PRIMARY KEY,
    AccountID INT NOT NULL,
    TransactionType VARCHAR(20) CHECK (TransactionType IN ('Deposit','Withdrawal')),
    Amount DECIMAL(15,2) CHECK (Amount > 0),
    TransactionDate DATETIME2 DEFAULT SYSDATETIME(),
    Description NVARCHAR(200),
    FOREIGN KEY (AccountID) REFERENCES dbo.Accounts(AccountID)
);
GO

CREATE TABLE dbo.AccountTransactionAudit (
    AuditID BIGINT IDENTITY PRIMARY KEY,
    TransactionID INT,
    ActionType VARCHAR(10),
    AccountID INT,
    OldTransactionType VARCHAR(20),
    NewTransactionType VARCHAR(20),
    OldAmount DECIMAL(15,2),
    NewAmount DECIMAL(15,2),
    ChangedAt DATETIME2 DEFAULT SYSDATETIME(),
    ChangedBy SYSNAME DEFAULT ORIGINAL_LOGIN()
);
GO

-- AFTER INSERT trigger

CREATE OR ALTER TRIGGER trg_Transaction_Insert
ON dbo.AccountTransaction
AFTER INSERT
AS
BEGIN
    SET NOCOUNT ON;
    INSERT INTO dbo.AccountTransactionAudit
    (TransactionID,ActionType,AccountID,NewTransactionType,NewAmount)
    SELECT TransactionID,'INSERT',AccountID,TransactionType,Amount
    FROM inserted;
END;
GO

-- AFTER UPDATE trigger

CREATE OR ALTER TRIGGER trg_Transaction_Update
ON dbo.AccountTransaction
AFTER UPDATE
AS
BEGIN
    SET NOCOUNT ON;
    INSERT INTO dbo.AccountTransactionAudit
    (TransactionID,ActionType,AccountID,OldTransactionType,NewTransactionType,OldAmount,NewAmount)
    SELECT i.TransactionID,'UPDATE',i.AccountID,d.TransactionType,i.TransactionType,d.Amount,i.Amount
    FROM inserted i JOIN deleted d ON i.TransactionID=d.TransactionID;
END;
GO

-- AFTER DELETE trigger

CREATE OR ALTER TRIGGER trg_Transaction_Delete
ON dbo.AccountTransaction
AFTER DELETE
AS
BEGIN
    SET NOCOUNT ON;
    INSERT INTO dbo.AccountTransactionAudit
    (TransactionID,ActionType,AccountID,OldTransactionType,OldAmount)
    SELECT TransactionID,'DELETE',AccountID,TransactionType,Amount
    FROM deleted;
END;
GO

-- Prevent audit modification

CREATE OR ALTER TRIGGER trg_Audit_PreventModification
ON dbo.AccountTransactionAudit
AFTER UPDATE,DELETE
AS
BEGIN
    THROW 50010,'Audit records cannot be modified or deleted.',1;
END;
GO

-- TASK 2: View and INSTEAD OF UPDATE trigger

CREATE OR ALTER VIEW dbo.vw_AccountBalance
AS
SELECT a.AccountID,a.AccountNumber,at.TypeName AS AccountType,a.Balance
FROM dbo.Accounts a
JOIN dbo.AccountTypes at ON a.AccountTypeID=at.AccountTypeID;
GO

CREATE OR ALTER TRIGGER trg_PreventNegativeSavingsBalance
ON dbo.vw_AccountBalance
INSTEAD OF UPDATE
AS
BEGIN
    SET NOCOUNT ON;
    IF EXISTS (SELECT 1 FROM inserted WHERE AccountType LIKE '%Savings%' AND Balance<0)
        THROW 50011,'Savings balance cannot be negative.',1;
    UPDATE a SET Balance=i.Balance
    FROM dbo.Accounts a JOIN inserted i ON a.AccountID=i.AccountID;
END;
GO

-- TASK 3: Batch update five accounts

DECLARE @InvalidAccountID INT;
DECLARE @BatchAccounts TABLE(AccountID INT PRIMARY KEY);

INSERT INTO @BatchAccounts
SELECT TOP 1 a.AccountID
FROM dbo.Accounts a JOIN dbo.AccountTypes at ON a.AccountTypeID=at.AccountTypeID
WHERE at.TypeName LIKE '%Savings%'
ORDER BY a.AccountID;

INSERT INTO @BatchAccounts
SELECT TOP 4 a.AccountID
FROM dbo.Accounts a
WHERE NOT EXISTS (SELECT 1 FROM @BatchAccounts b WHERE b.AccountID=a.AccountID)
ORDER BY a.AccountID;

IF (SELECT COUNT(*) FROM @BatchAccounts)<>5
    THROW 50012,'Five accounts are required.',1;

SELECT @InvalidAccountID=AccountID FROM @BatchAccounts
WHERE AccountID IN (
    SELECT a.AccountID FROM dbo.Accounts a
    JOIN dbo.AccountTypes at ON a.AccountTypeID=at.AccountTypeID
    WHERE at.TypeName LIKE '%Savings%'
);

BEGIN TRY
    UPDATE v
    SET Balance=CASE WHEN v.AccountID=@InvalidAccountID THEN -100 ELSE v.Balance+100 END
    FROM dbo.vw_AccountBalance v
    JOIN @BatchAccounts b ON v.AccountID=b.AccountID;
END TRY
BEGIN CATCH
    PRINT ERROR_MESSAGE();
END CATCH;

SELECT AccountID,Balance FROM dbo.Accounts
WHERE AccountID IN (SELECT AccountID FROM @BatchAccounts);
GO

-- TASK 4: Nested triggers

CREATE TABLE dbo.TriggerDemoA(ID INT IDENTITY PRIMARY KEY,Name VARCHAR(50));
CREATE TABLE dbo.TriggerDemoB(ID INT IDENTITY PRIMARY KEY,Description VARCHAR(100));
GO

CREATE OR ALTER TRIGGER trg_DemoA
ON dbo.TriggerDemoA
AFTER INSERT
AS
BEGIN
    INSERT INTO dbo.TriggerDemoB(Description)
    SELECT Name FROM inserted;
END;
GO

INSERT INTO dbo.TriggerDemoA(Name) VALUES('Nested Trigger Test');
SELECT * FROM dbo.TriggerDemoB;
GO

-- Recursive trigger with loop prevention

CREATE TABLE dbo.TriggerRecursionDemo(
    ID INT PRIMARY KEY,
    Value INT,
    TouchCount INT DEFAULT 0
);
GO

INSERT INTO dbo.TriggerRecursionDemo VALUES(1,100,0);
GO

CREATE OR ALTER TRIGGER trg_RecursiveDemo
ON dbo.TriggerRecursionDemo
AFTER UPDATE
AS
BEGIN
    IF TRIGGER_NESTLEVEL()>1 RETURN;
    UPDATE r SET TouchCount=TouchCount+1
    FROM dbo.TriggerRecursionDemo r
    JOIN inserted i ON r.ID=i.ID;
END;
GO

ALTER DATABASE CURRENT SET RECURSIVE_TRIGGERS ON;
UPDATE dbo.TriggerRecursionDemo SET Value=200 WHERE ID=1;
SELECT * FROM dbo.TriggerRecursionDemo;
ALTER DATABASE CURRENT SET RECURSIVE_TRIGGERS OFF;
GO

-- TASK 5: Dynamic SQL account search

CREATE OR ALTER PROCEDURE dbo.usp_SearchAccounts
    @AccountNumber VARCHAR(20)=NULL,
    @BranchID INT=NULL,
    @AccountTypeID INT=NULL,
    @MinBalance DECIMAL(15,2)=NULL,
    @MaxBalance DECIMAL(15,2)=NULL
AS
BEGIN
    SET NOCOUNT ON;
    DECLARE @SQL NVARCHAR(MAX)=N'
        SELECT a.AccountID,a.AccountNumber,at.TypeName AS AccountType,a.BranchID,a.Balance
        FROM dbo.Accounts a
        JOIN dbo.AccountTypes at ON a.AccountTypeID=at.AccountTypeID
        WHERE 1=1';

    IF @AccountNumber IS NOT NULL SET @SQL+=N' AND a.AccountNumber=@AccountNumber';
    IF @BranchID IS NOT NULL SET @SQL+=N' AND a.BranchID=@BranchID';
    IF @AccountTypeID IS NOT NULL SET @SQL+=N' AND a.AccountTypeID=@AccountTypeID';
    IF @MinBalance IS NOT NULL SET @SQL+=N' AND a.Balance>=@MinBalance';
    IF @MaxBalance IS NOT NULL SET @SQL+=N' AND a.Balance<=@MaxBalance';

    EXEC sp_executesql @SQL,
        N'@AccountNumber VARCHAR(20),@BranchID INT,@AccountTypeID INT,@MinBalance DECIMAL(15,2),@MaxBalance DECIMAL(15,2)',
        @AccountNumber,@BranchID,@AccountTypeID,@MinBalance,@MaxBalance;
END;
GO

-- Test dynamic SQL

EXEC dbo.usp_SearchAccounts;
EXEC dbo.usp_SearchAccounts @BranchID=1;
EXEC dbo.usp_SearchAccounts @MinBalance=20000;
EXEC dbo.usp_SearchAccounts @BranchID=1,@AccountTypeID=1,@MinBalance=10000,@MaxBalance=100000;
GO