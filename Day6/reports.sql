CREATE DATABASE InsuranceReportingDB;
USE InsuranceReportingDB;

CREATE TABLE Customer
(
    CustomerID INT PRIMARY KEY,
    CustomerName VARCHAR(100) NOT NULL,
    DateOfBirth DATE NOT NULL,
    Email VARCHAR(100) UNIQUE,
    Phone VARCHAR(15)
);

CREATE TABLE Product
(
    ProductID INT PRIMARY KEY,
    ProductName VARCHAR(50) NOT NULL UNIQUE
);

CREATE TABLE Agent
(
    AgentID INT PRIMARY KEY,
    AgentName VARCHAR(100) NOT NULL
);

CREATE TABLE Policy
(
    PolicyID INT PRIMARY KEY,
    PolicyNumber VARCHAR(20) NOT NULL UNIQUE,
    CustomerID INT NOT NULL,
    ProductID INT NOT NULL,
    AgentID INT NOT NULL,
    Premium DECIMAL(12,2) NOT NULL
        CHECK (Premium > 0),
    StartDate DATE NOT NULL,
    EndDate DATE NOT NULL,
    PolicyStatus VARCHAR(20) NOT NULL
        CHECK (PolicyStatus IN ('Active','Expired','Cancelled')),
    Riders NVARCHAR(MAX)
        CHECK (Riders IS NULL OR ISJSON(Riders) = 1),

    FOREIGN KEY (CustomerID) REFERENCES Customer(CustomerID),
    FOREIGN KEY (ProductID) REFERENCES Product(ProductID),
    FOREIGN KEY (AgentID) REFERENCES Agent(AgentID),
    CHECK (EndDate > StartDate)
);

CREATE TABLE Claim
(
    ClaimID INT PRIMARY KEY,
    PolicyID INT NOT NULL,
    ClaimAmount DECIMAL(12,2) NOT NULL
        CHECK (ClaimAmount >= 0),
    ClaimDate DATE NOT NULL,
    ClaimStatus VARCHAR(20) NOT NULL,

    FOREIGN KEY (PolicyID) REFERENCES Policy(PolicyID)
);


INSERT INTO Customer VALUES
(1,'Arun Kumar','1985-05-10','arun@gmail.com','9876543210'),
(2,'Priya Sharma','1995-08-20','priya@gmail.com','9876543211'),
(3,'Karthik Raj','2005-12-01','karthik@gmail.com','9876543212'),
(4,'Meena Devi','1960-03-15','meena@gmail.com','9876543213'),
(5,'Ravi Kumar','1978-11-20','ravi@gmail.com','9876543214'),
(6,'Divya S','1990-01-01','divya@gmail.com','9876543215');

INSERT INTO Product VALUES
(1,'Health Insurance'),
(2,'Life Insurance'),
(3,'Motor Insurance'),
(4,'Travel Insurance');

INSERT INTO Agent VALUES
(1,'Asha'),
(2,'Bala'),
(3,'Charan'),
(4,'Deepa');

INSERT INTO Policy VALUES

(1001,'POL-2026-001',1,1,1,12000,
 '2026-01-01','2026-12-01','Active',
 N'{"riders":["critical illness","hospital cash"]}'),

(1002,'POL-2026-002',1,2,2,18000,
 '2025-11-01','2027-11-01','Active',
 N'{"riders":["accidental death"]}'),

(1003,'POL-2026-003',2,1,1,15000,
 '2026-03-01','2026-11-25','Active',
 N'{"riders":["critical illness"]}'),

(1004,'POL-2026-004',3,3,3,8000,
 '2026-04-01','2027-04-01','Active',
 N'{"riders":["roadside assistance"]}'),

(1005,'POL-2026-005',4,2,2,25000,
 '2026-06-01','2026-12-10','Active',
 N'{"riders":["critical illness"]}'),

(1006,'POL-2026-006',5,1,1,10000,
 '2026-07-01','2027-07-01','Active',
 N'{"riders":[]}'),

(1007,'POL-2026-007',6,3,3,9000,
 '2026-10-01','2026-11-30','Active',
 N'{"riders":["zero depreciation"]}'),

(1008,'POL-2026-008',2,2,1,20000,
 '2026-11-01','2027-11-01','Active',
 N'{"riders":["critical illness"]}'),

(1009,'POL-2026-009',5,1,2,14000,
 '2026-11-05','2027-11-05','Active',
 N'{"riders":["hospital cash"]}');

INSERT INTO Claim VALUES
(1,1001,3000,'2026-02-15','Approved'),
(2,1003,5000,'2026-05-20','Pending'),
(3,1004,2000,'2026-06-10','Approved'),
(4,1005,10000,'2026-08-15','Settled'),
(5,1008,4000,'2026-11-10','Approved');

-- REFERENCE DATE
DECLARE @AsOfDate DATE = '2026-11-18';

-- QUERY 1: POLICIES EXPIRING IN THE NEXT 30 DAYS

SELECT
    PolicyNumber,
    EndDate,
    DATEDIFF(DAY, @AsOfDate, EndDate) AS DaysRemaining
FROM Policy
WHERE PolicyStatus = 'Active'
  AND EndDate > @AsOfDate
  AND EndDate <= DATEADD(DAY, 30, @AsOfDate)
ORDER BY EndDate;

-- QUERY 2: PREMIUM PER PRODUCT

SELECT
    pr.ProductName,
    COUNT(p.PolicyID) AS TotalPolicies,
    SUM(p.Premium) AS TotalPremium,
    AVG(p.Premium) AS AveragePremium
FROM Product pr
INNER JOIN Policy p
    ON pr.ProductID = p.ProductID
GROUP BY pr.ProductName
ORDER BY TotalPremium DESC;

-- QUERY 3: CUSTOMERS WITH MORE THAN ONE ACTIVE POLICY

SELECT
    c.CustomerID,
    c.CustomerName,
    COUNT(p.PolicyID) AS ActivePolicyCount
FROM Customer c
INNER JOIN Policy p
    ON c.CustomerID = p.CustomerID
WHERE p.PolicyStatus = 'Active'
GROUP BY c.CustomerID, c.CustomerName
HAVING COUNT(p.PolicyID) > 1
ORDER BY ActivePolicyCount DESC;

-- QUERY 4: CLAIM RATIO PER PRODUCT
-- Claim Ratio = Total Claim Amount / Total Premium * 100

WITH PremiumSummary AS
(
    SELECT
        ProductID,
        SUM(Premium) AS TotalPremium
    FROM Policy
    GROUP BY ProductID
),
ClaimSummary AS
(
    SELECT
        p.ProductID,
        SUM(c.ClaimAmount) AS TotalClaims
    FROM Policy p
    INNER JOIN Claim c
        ON p.PolicyID = c.PolicyID
    GROUP BY p.ProductID
)
SELECT
    pr.ProductName,
    ps.TotalPremium,
    ISNULL(cs.TotalClaims, 0) AS TotalClaims,
    CAST(
        ISNULL(cs.TotalClaims, 0) * 100.0 /
        NULLIF(ps.TotalPremium, 0)
        AS DECIMAL(10,2)
    ) AS ClaimRatioPercentage
FROM Product pr
INNER JOIN PremiumSummary ps
    ON pr.ProductID = ps.ProductID
LEFT JOIN ClaimSummary cs
    ON pr.ProductID = cs.ProductID
ORDER BY ClaimRatioPercentage DESC;

-- QUERY 5: POLICIES WITHOUT CLAIMS

SELECT
    p.PolicyNumber,
    p.Premium,
    c.CustomerName
FROM Policy p
INNER JOIN Customer c
    ON p.CustomerID = c.CustomerID
LEFT JOIN Claim cl
    ON p.PolicyID = cl.PolicyID
WHERE cl.ClaimID IS NULL
ORDER BY p.PolicyID;

-- QUERY 6: AVERAGE PREMIUM BY AGE BAND
WITH CustomerAge AS
(
    SELECT
        p.PolicyID,
        p.Premium,
        CASE
            WHEN DATEADD(YEAR,
                DATEDIFF(YEAR, c.DateOfBirth, @AsOfDate),
                c.DateOfBirth) > @AsOfDate
            THEN DATEDIFF(YEAR, c.DateOfBirth, @AsOfDate) - 1
            ELSE DATEDIFF(YEAR, c.DateOfBirth, @AsOfDate)
        END AS CustomerAge
    FROM Customer c
    INNER JOIN Policy p
        ON c.CustomerID = p.CustomerID
)
SELECT
    CASE
        WHEN CustomerAge BETWEEN 18 AND 30 THEN '18-30'
        WHEN CustomerAge BETWEEN 31 AND 45 THEN '31-45'
        WHEN CustomerAge BETWEEN 46 AND 60 THEN '46-60'
        ELSE 'Above 60'
    END AS AgeBand,
    COUNT(*) AS TotalPolicies,
    AVG(Premium) AS AveragePremium
FROM CustomerAge
GROUP BY
    CASE
        WHEN CustomerAge BETWEEN 18 AND 30 THEN '18-30'
        WHEN CustomerAge BETWEEN 31 AND 45 THEN '31-45'
        WHEN CustomerAge BETWEEN 46 AND 60 THEN '46-60'
        ELSE 'Above 60'
    END
ORDER BY MIN(CustomerAge);

-- QUERY 7: MONTHLY NEW POLICIES

SELECT
    YEAR(StartDate) AS PolicyYear,
    MONTH(StartDate) AS PolicyMonth,
    COUNT(*) AS NewPolicies,
    SUM(Premium) AS TotalPremium
FROM Policy
GROUP BY YEAR(StartDate), MONTH(StartDate)
ORDER BY PolicyYear, PolicyMonth;

-- QUERY 8: TOP 5 AGENTS BY PREMIUM

SELECT TOP 5
    a.AgentID,
    a.AgentName,
    COUNT(p.PolicyID) AS PoliciesSold,
    SUM(p.Premium) AS TotalPremium
FROM Agent a
INNER JOIN Policy p
    ON a.AgentID = p.AgentID
GROUP BY a.AgentID, a.AgentName
ORDER BY TotalPremium DESC, a.AgentName;

-- Date and String functions
-- A. DATEADD and DATEDIFF

SELECT
    PolicyNumber,
    StartDate,
    EndDate,
    DATEADD(DAY, 30, StartDate) AS ThirtyDaysAfterStart,
    DATEDIFF(DAY, @AsOfDate, EndDate) AS DaysUntilExpiry
FROM Policy;

-- B. CASE: AGE BAND

SELECT
    CustomerName,
    DateOfBirth,
    DATEDIFF(YEAR, DateOfBirth, @AsOfDate)
      - CASE
          WHEN DATEADD(YEAR,
              DATEDIFF(YEAR, DateOfBirth, @AsOfDate),
              DateOfBirth) > @AsOfDate
          THEN 1 ELSE 0
        END AS Age,
    CASE
        WHEN
        (
            DATEDIFF(YEAR, DateOfBirth, @AsOfDate)
            - CASE
                WHEN DATEADD(YEAR,
                    DATEDIFF(YEAR, DateOfBirth, @AsOfDate),
                    DateOfBirth) > @AsOfDate
                THEN 1 ELSE 0
              END
        ) <= 30 THEN '18-30'
        WHEN
        (
            DATEDIFF(YEAR, DateOfBirth, @AsOfDate)
            - CASE
                WHEN DATEADD(YEAR,
                    DATEDIFF(YEAR, DateOfBirth, @AsOfDate),
                    DateOfBirth) > @AsOfDate
                THEN 1 ELSE 0
              END
        ) <= 45 THEN '31-45'
        WHEN
        (
            DATEDIFF(YEAR, DateOfBirth, @AsOfDate)
            - CASE
                WHEN DATEADD(YEAR,
                    DATEDIFF(YEAR, DateOfBirth, @AsOfDate),
                    DateOfBirth) > @AsOfDate
                THEN 1 ELSE 0
              END
        ) <= 60 THEN '46-60'
        ELSE 'Above 60'
    END AS AgeBand
FROM Customer;

-- C. STRING FUNCTIONS: MASK POLICY NUMBERS

SELECT
    PolicyNumber,
    CONCAT(
        '****-',
        RIGHT(PolicyNumber, 4)
    ) AS MaskedPolicyNumber,
    UPPER(PolicyNumber) AS UpperPolicyNumber,
    LEN(PolicyNumber) AS PolicyNumberLength
FROM Policy;

-- JSON functions
-- A. JSON_VALUE: Extract the first rider

SELECT
    PolicyNumber,
    JSON_VALUE(Riders, '$.riders[0]') AS FirstRider
FROM Policy;

-- B. OPENJSON: Find critical illness riders

SELECT DISTINCT
    p.PolicyNumber,
    p.Premium,
    j.value AS RiderName
FROM Policy p
CROSS APPLY OPENJSON(p.Riders, '$.riders') j
WHERE j.value = 'critical illness';

-- C. JSON_VALUE: Check whether the first rider is critical illness

SELECT
    PolicyNumber,
    JSON_VALUE(Riders, '$.riders[0]') AS FirstRider
FROM Policy
WHERE JSON_VALUE(Riders, '$.riders[0]') = 'critical illness';

-- REGEXP AND DATA VALIDATION
-- Check policy number format using REGEXP_LIKE

SELECT
    PolicyNumber,
    CASE
        WHEN REGEXP_LIKE(
            PolicyNumber,
            '^POL-[0-9]{4}-[0-9]{3}$'
        )
        THEN 'Valid Format'
        ELSE 'Invalid Format'
    END AS ValidationResult
FROM Policy;

--GROUP BY AND HAVING

-- WHERE filters individual records before grouping.
-- HAVING filters grouped results after aggregation.

SELECT
    CustomerID,
    COUNT(*) AS ActivePolicies,
    SUM(Premium) AS TotalPremium
FROM Policy
WHERE PolicyStatus = 'Active'
GROUP BY CustomerID
HAVING COUNT(*) > 1;

-- DIFFERENT TYPES OF JOINS

-- A. INNER JOIN
-- Returns only matching customers and policies.

SELECT
    c.CustomerName,
    p.PolicyNumber,
    p.Premium
FROM Customer c
INNER JOIN Policy p
    ON c.CustomerID = p.CustomerID;

-- B. LEFT JOIN
-- Returns all policies, including policies without claims.

SELECT
    p.PolicyNumber,
    cl.ClaimID,
    cl.ClaimAmount
FROM Policy p
LEFT JOIN Claim cl
    ON p.PolicyID = cl.PolicyID;

-- C. RIGHT JOIN
-- Returns all products, including products without policies.

SELECT
    pr.ProductName,
    p.PolicyNumber
FROM Policy p
RIGHT JOIN Product pr
    ON p.ProductID = pr.ProductID;

-- D. FULL OUTER JOIN
-- Returns all agents and all policies,
-- including unmatched agents or policies.

SELECT
    a.AgentName,
    p.PolicyNumber
FROM Agent a
FULL OUTER JOIN Policy p
    ON a.AgentID = p.AgentID;

-- E. CROSS JOIN
-- Generates every possible product and status combination.

SELECT
    pr.ProductName,
    s.PolicyStatus
FROM Product pr
CROSS JOIN
(
    SELECT 'Active' AS PolicyStatus
    UNION ALL
    SELECT 'Expired'
) s
ORDER BY pr.ProductName, s.PolicyStatus;