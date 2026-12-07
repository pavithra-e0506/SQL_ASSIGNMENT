-- CREATE LOAN-RELATED TABLES over Day5 - BankBranchAccountsDB

CREATE TABLE dbo.Loans
(
    LoanID INT PRIMARY KEY,
    CustomerID INT NOT NULL,
    BranchID INT NOT NULL,
    LoanAmount DECIMAL(18,2) NOT NULL,
    InterestRate DECIMAL(5,2),
    LoanDate DATE NOT NULL,

    FOREIGN KEY (CustomerID)
        REFERENCES dbo.Customers(CustomerID),

    FOREIGN KEY (BranchID)
        REFERENCES dbo.Branches(BranchID),
    CHECK (LoanAmount > 0)
);

CREATE TABLE dbo.LoanInstallments
(
    InstallmentID INT PRIMARY KEY,
    LoanID INT NOT NULL,
    InstallmentNo INT NOT NULL,
    DueDate DATE NOT NULL,
    DueAmount DECIMAL(18,2) NOT NULL,

    FOREIGN KEY (LoanID)
        REFERENCES dbo.Loans(LoanID),

    CHECK (DueAmount > 0),

    UNIQUE (LoanID, InstallmentNo)
);

CREATE TABLE dbo.LoanRepayments
(
    RepaymentID INT PRIMARY KEY,
    LoanID INT NOT NULL,
    InstallmentID INT NOT NULL,
    PaymentDate DATE NOT NULL,
    AmountPaid DECIMAL(18,2) NOT NULL,

    FOREIGN KEY (LoanID)
        REFERENCES dbo.Loans(LoanID),

    FOREIGN KEY (InstallmentID)
        REFERENCES dbo.LoanInstallments(InstallmentID),

    CHECK (AmountPaid > 0)
);

CREATE TABLE dbo.LoanGuarantors
(
    LoanID INT NOT NULL,
    GuarantorCustomerID INT NOT NULL,
    BorrowerCustomerID INT NOT NULL,

    PRIMARY KEY
    (
        LoanID,
        GuarantorCustomerID,
        BorrowerCustomerID
    ),

    FOREIGN KEY (LoanID)
        REFERENCES dbo.Loans(LoanID),

    FOREIGN KEY (GuarantorCustomerID)
        REFERENCES dbo.Customers(CustomerID),

    FOREIGN KEY (BorrowerCustomerID)
        REFERENCES dbo.Customers(CustomerID),

    CHECK (GuarantorCustomerID <> BorrowerCustomerID)
);

-- Find loans overdue by more than three instalments.

SELECT
    L.LoanID,
    L.CustomerID,
    L.LoanAmount,
    COUNT(*) AS OverdueInstallments,
    SUM(I.DueAmount - COALESCE(P.TotalPaid, 0))
        AS TotalOutstanding
FROM dbo.Loans L
JOIN dbo.LoanInstallments I
    ON L.LoanID = I.LoanID
OUTER APPLY
(
    SELECT SUM(R.AmountPaid) AS TotalPaid
    FROM dbo.LoanRepayments R
    WHERE R.InstallmentID = I.InstallmentID
) P
WHERE I.DueDate < CAST(GETDATE() AS DATE)
  AND COALESCE(P.TotalPaid, 0) < I.DueAmount
GROUP BY
    L.LoanID,
    L.CustomerID,
    L.LoanAmount
HAVING COUNT(*) > 3;

-- Find customers having loans in multiple branches.

SELECT
    C.CustomerID,
    C.CustomerName,
    COUNT(DISTINCT L.BranchID) AS BranchCount
FROM dbo.Customers C
JOIN dbo.Loans L
    ON C.CustomerID = L.CustomerID
GROUP BY
    C.CustomerID,
    C.CustomerName
HAVING COUNT(DISTINCT L.BranchID) > 1;

-- Find guarantors who are also borrowers.

SELECT DISTINCT
    G.GuarantorCustomerID,
    GC.CustomerName AS GuarantorName,
    G.BorrowerCustomerID,
    BC.CustomerName AS BorrowerName
FROM dbo.LoanGuarantors G
JOIN dbo.Loans L
    ON G.GuarantorCustomerID = L.CustomerID
JOIN dbo.Customers GC
    ON G.GuarantorCustomerID = GC.CustomerID
JOIN dbo.Customers BC
    ON G.BorrowerCustomerID = BC.CustomerID
WHERE G.GuarantorCustomerID <> G.BorrowerCustomerID;

-- Find branches that have no loans

SELECT
    B.BranchID,
    B.BranchName
FROM dbo.Branches B
WHERE NOT EXISTS
(
    SELECT 1
    FROM dbo.Loans L
    WHERE L.BranchID = B.BranchID
);

-- Find customers whose total loan exposure exceeds their branch's average customer loan exposure.
-- Correlated Subquery

WITH CustomerExposure AS
(
    SELECT
        CustomerID,
        BranchID,
        SUM(LoanAmount) AS TotalExposure
    FROM dbo.Loans
    GROUP BY CustomerID, BranchID
)
SELECT
    CE.CustomerID,
    C.CustomerName,
    CE.BranchID,
    CE.TotalExposure
FROM CustomerExposure CE
JOIN dbo.Customers C
    ON CE.CustomerID = C.CustomerID
WHERE CE.TotalExposure >
(
    SELECT AVG(BranchExposure.TotalExposure)
    FROM
    (
        SELECT
            CustomerID,
            SUM(LoanAmount) AS TotalExposure
        FROM dbo.Loans
        WHERE BranchID = CE.BranchID
        GROUP BY CustomerID
    ) AS BranchExposure
);

-- Find customers without repayments in the last 90 days.

SELECT DISTINCT
    C.CustomerID,
    C.CustomerName
FROM dbo.Customers C
JOIN dbo.Loans L
    ON C.CustomerID = L.CustomerID
WHERE NOT EXISTS
(
    SELECT 1
    FROM dbo.LoanRepayments R
    WHERE R.LoanID = L.LoanID
      AND R.PaymentDate >= DATEADD(DAY, -90, GETDATE())
);

-- Running repayment total using SUM() OVER

SELECT
    LoanID,
    RepaymentID,
    PaymentDate,
    AmountPaid,

    SUM(AmountPaid) OVER
    (
        PARTITION BY LoanID
        ORDER BY PaymentDate, RepaymentID
        ROWS BETWEEN UNBOUNDED PRECEDING
        AND CURRENT ROW
    ) AS RunningRepaymentTotal,

    LAG(PaymentDate) OVER
    (
        PARTITION BY LoanID
        ORDER BY PaymentDate, RepaymentID
    ) AS PreviousPaymentDate,

    DATEDIFF
    (
        DAY,
        LAG(PaymentDate) OVER
        (
            PARTITION BY LoanID
            ORDER BY PaymentDate, RepaymentID
        ),
        PaymentDate
    ) AS GapFromPreviousPayment,

    LEAD(PaymentDate) OVER
    (
        PARTITION BY LoanID
        ORDER BY PaymentDate, RepaymentID
    ) AS NextPaymentDate

FROM dbo.LoanRepayments;

-- Display each customer's first loan date next to every loan using FIRST_VALUE.

SELECT
    LoanID,
    CustomerID,
    BranchID,
    LoanAmount,
    LoanDate,

    FIRST_VALUE(LoanDate) OVER
    (
        PARTITION BY CustomerID
        ORDER BY LoanDate, LoanID
        ROWS BETWEEN UNBOUNDED PRECEDING
        AND UNBOUNDED FOLLOWING
    ) AS FirstLoanDate

FROM dbo.Loans;

-- Moving average of the current and previous two repayments using AVG() OVER.

SELECT
    LoanID,
    RepaymentID,
    PaymentDate,
    AmountPaid,

    AVG(AmountPaid) OVER
    (
        PARTITION BY LoanID
        ORDER BY PaymentDate, RepaymentID
        ROWS BETWEEN 2 PRECEDING
        AND CURRENT ROW
    ) AS MovingAverageLast3Repayments

FROM dbo.LoanRepayments;

-- Recursive CTE: Guarantor chain - Maximum recursion depth = 5

;WITH GuarantorChain AS
(
    -- Anchor member: Initial borrower and guarantor
    SELECT
        G.BorrowerCustomerID AS OriginalBorrower,
        G.GuarantorCustomerID AS CurrentGuarantor,
        G.LoanID,
        1 AS ChainLevel
    FROM dbo.LoanGuarantors G

    UNION ALL

    -- Recursive member: Find who guarantees the current guarantor.
    SELECT
        GC.OriginalBorrower,
        G.GuarantorCustomerID,
        G.LoanID,
        GC.ChainLevel + 1
    FROM GuarantorChain GC
    JOIN dbo.LoanGuarantors G
        ON G.BorrowerCustomerID = GC.CurrentGuarantor
    WHERE GC.ChainLevel < 5
      AND G.GuarantorCustomerID <> GC.OriginalBorrower
)
SELECT
    GC.OriginalBorrower,
    C1.CustomerName AS OriginalBorrowerName,
    GC.CurrentGuarantor,
    C2.CustomerName AS GuarantorName,
    GC.LoanID,
    GC.ChainLevel
FROM GuarantorChain GC
JOIN dbo.Customers C1
    ON GC.OriginalBorrower = C1.CustomerID
JOIN dbo.Customers C2
    ON GC.CurrentGuarantor = C2.CustomerID
ORDER BY
    GC.OriginalBorrower,
    GC.ChainLevel
OPTION (MAXRECURSION 5);
