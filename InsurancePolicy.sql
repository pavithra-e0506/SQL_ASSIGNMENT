-- use db of Day6 Assignment - Insurance Reporting
USE InsuranceReportingDB;

-- Audit table for policy renewals
CREATE TABLE PolicyRenewalAudit (
    AuditID INT IDENTITY(1,1) PRIMARY KEY,
    PolicyID INT NOT NULL,
    OldPremium DECIMAL(12,2),
    NewPremium DECIMAL(12,2),
    OldEndDate DATE,
    NewEndDate DATE,
    RenewalDate DATETIME2 DEFAULT SYSDATETIME(),
    
    CONSTRAINT FK_RenewalAudit_Policy 
    FOREIGN KEY (PolicyID) 
    REFERENCES Policy(PolicyID)
);

-- Audit table for policy status changes
CREATE TABLE PolicyStatusAudit
(
    AuditID INT IDENTITY(1,1) PRIMARY KEY,
    PolicyID INT NOT NULL,
    OldStatus VARCHAR(20),
    NewStatus VARCHAR(20),
    Reason VARCHAR(200),
    ChangedAt DATETIME2 DEFAULT SYSDATETIME(),

    CONSTRAINT FK_StatusAudit_Policy
    FOREIGN KEY (PolicyID)
    REFERENCES Policy(PolicyID)
);

-- View for policies due for renewal
CREATE OR ALTER VIEW vw_PolicyDue
AS
SELECT
    p.PolicyID,
    p.PolicyNumber,
    pr.ProductName,
    a.AgentName,
    p.Premium,
    p.EndDate AS RenewalDueDate,
    DATEDIFF(DAY, CAST(GETDATE() AS DATE), p.EndDate) AS DaysUntilRenewal
FROM Policy p
INNER JOIN Product pr ON p.ProductID = pr.ProductID
INNER JOIN Agent a ON p.AgentID = a.AgentID
WHERE p.PolicyStatus = 'Active'
    AND p.EndDate >= CAST(GETDATE() AS DATE)
    AND p.EndDate <= DATEADD(DAY, 30, CAST(GETDATE() AS DATE));

SELECT * FROM vw_PolicyDue;

--  Scalar function for no-claim discount
CREATE OR ALTER FUNCTION fn_PremiumWithNoClaimDiscount
(
    @PolicyID INT,
    @Premium DECIMAL(12,2)
)
RETURNS DECIMAL(12,2)
AS
BEGIN
    DECLARE @FinalPremium DECIMAL(12,2);

    IF NOT EXISTS (
        SELECT 1
        FROM Claim
        WHERE PolicyID = @PolicyID
    )
        SET @FinalPremium = @Premium * 0.90;
    ELSE
        SET @FinalPremium = @Premium;

    RETURN @FinalPremium;
END;

-- Inline table-valued function for agent renewal quotes
CREATE OR ALTER FUNCTION fn_AgentRenewalQuotes
(
    @AgentID INT
)
RETURNS TABLE
AS
RETURN
(
    SELECT
        p.PolicyID,
        p.PolicyNumber,
        p.AgentID,
        a.AgentName,
        pr.ProductName,
        p.Premium AS CurrentPremium,
        fn_PremiumWithNoClaimDiscount(p.PolicyID, p.Premium) AS RenewalPremium,
        p.EndDate AS RenewalDueDate
    FROM Policy p
    INNER JOIN Agent a ON p.AgentID = a.AgentID
    INNER JOIN Product pr ON p.ProductID = pr.ProductID
    WHERE p.AgentID = @AgentID
        AND p.PolicyStatus = 'Active'
        AND p.EndDate >= CAST(GETDATE() AS DATE)
        AND p.EndDate <= DATEADD(DAY, 30, CAST(GETDATE() AS DATE))
);

SELECT * FROM fn_AgentRenewalQuotes(1);

-- Stored procedure for policy renewal
CREATE OR ALTER PROCEDURE usp_RenewPolicy
    @PolicyID INT
AS
BEGIN
    SET NOCOUNT ON;
    SET XACT_ABORT ON;

    DECLARE
        @OldPremium DECIMAL(12,2),
        @NewPremium DECIMAL(12,2),
        @OldEndDate DATE,
        @NewStartDate DATE,
        @NewEndDate DATE,
        @PolicyStatus VARCHAR(20);

    BEGIN TRY
        BEGIN TRANSACTION;

        SELECT
            @OldPremium = Premium,
            @OldEndDate = EndDate,
            @PolicyStatus = PolicyStatus
        FROM Policy WITH (UPDLOCK, HOLDLOCK)
        WHERE PolicyID = @PolicyID;

        IF @OldEndDate IS NULL
            THROW 50001, 'Policy does not exist.', 1;

        IF @PolicyStatus <> 'Active'
            THROW 50002, 'Only active policies can be renewed.', 1;

        IF EXISTS (
            SELECT 1
            FROM Claim
            WHERE PolicyID = @PolicyID
                AND ClaimStatus = 'Pending'
        )
            THROW 50003, 'Pending claim exists. Renewal rejected.', 1;

        SET @NewPremium =
            fn_PremiumWithNoClaimDiscount(@PolicyID, @OldPremium);

        SET @NewStartDate = DATEADD(DAY, 1, @OldEndDate);
        SET @NewEndDate = DATEADD(YEAR, 1, @OldEndDate);

        UPDATE Policy
        SET
            Premium = @NewPremium,
            StartDate = @NewStartDate,
            EndDate = @NewEndDate
        WHERE PolicyID = @PolicyID;

        INSERT INTO PolicyRenewalAudit
        (
            PolicyID,
            OldPremium,
            NewPremium,
            OldEndDate,
            NewEndDate
        )
        VALUES
        (
            @PolicyID,
            @OldPremium,
            @NewPremium,
            @OldEndDate,
            @NewEndDate
        );

        COMMIT TRANSACTION;

        SELECT
            'Policy renewed successfully' AS Message,
            @PolicyID AS PolicyID,
            @NewPremium AS NewPremium,
            @NewStartDate AS NewStartDate,
            @NewEndDate AS NewEndDate;

    END TRY
    BEGIN CATCH
        IF @@TRANCOUNT > 0
            ROLLBACK TRANSACTION;

        THROW;
    END CATCH;
END;

-- Secure dynamic SQL for policy search
CREATE OR ALTER PROCEDURE usp_SearchPolicies
(
    @PolicyNumber VARCHAR(50) = NULL,
    @PolicyStatus VARCHAR(20) = NULL,
    @AgentID INT = NULL
)
AS
BEGIN
    SET NOCOUNT ON;

    DECLARE @SQL NVARCHAR(MAX);

    SET @SQL = N'
        SELECT
            PolicyID,
            PolicyNumber,
            AgentID,
            ProductID,
            Premium,
            StartDate,
            EndDate,
            PolicyStatus
        FROM Policy
        WHERE 1 = 1';

    IF @PolicyNumber IS NOT NULL
        SET @SQL += N' AND PolicyNumber = @PolicyNumber';

    IF @PolicyStatus IS NOT NULL
        SET @SQL += N' AND PolicyStatus = @PolicyStatus';

    IF @AgentID IS NOT NULL
        SET @SQL += N' AND AgentID = @AgentID';

    EXEC sp_executesql
        @SQL,
        N'@PolicyNumber VARCHAR(50),
          @PolicyStatus VARCHAR(20),
          @AgentID INT',
        @PolicyNumber = @PolicyNumber,
        @PolicyStatus = @PolicyStatus,
        @AgentID = @AgentID;
END;

--  Cursor to expire lapsed policies
DECLARE
    @PolicyID INT,
    @OldStatus VARCHAR(20),
    @NewStatus VARCHAR(20);

DECLARE PolicyCursor CURSOR LOCAL FAST_FORWARD FOR
SELECT PolicyID, PolicyStatus
FROM Policy
WHERE EndDate < CAST(GETDATE() AS DATE)
    AND PolicyStatus = 'Active';

OPEN PolicyCursor;

FETCH NEXT FROM PolicyCursor INTO @PolicyID, @OldStatus;

WHILE @@FETCH_STATUS = 0
BEGIN
    SET @NewStatus = 'Expired';

    UPDATE Policy
    SET PolicyStatus = @NewStatus
    WHERE PolicyID = @PolicyID;

    INSERT INTO PolicyStatusAudit
    (
        PolicyID,
        OldStatus,
        NewStatus,
        Reason
    )
    VALUES
    (
        @PolicyID,
        @OldStatus,
        @NewStatus,
        'Policy premium lapsed'
    );

    FETCH NEXT FROM PolicyCursor INTO @PolicyID, @OldStatus;
END;

CLOSE PolicyCursor;
DEALLOCATE PolicyCursor;

-- Set-based alternative using OUTPUT
UPDATE Policy
SET PolicyStatus = 'Expired'
OUTPUT
    inserted.PolicyID,
    deleted.PolicyStatus,
    inserted.PolicyStatus,
    'Policy premium lapsed',
    SYSDATETIME()
INTO PolicyStatusAudit
(
    PolicyID,
    OldStatus,
    NewStatus,
    Reason,
    ChangedAt
)
WHERE EndDate < CAST(GETDATE() AS DATE)
    AND PolicyStatus = 'Active';

-- Final verification
SELECT * FROM vw_PolicyDue;

SELECT * FROM PolicyRenewalAudit;

SELECT * FROM PolicyStatusAudit;

SELECT * FROM Policy;

SELECT
    PolicyID,
    PolicyNumber,
    Premium,
    fn_PremiumWithNoClaimDiscount(PolicyID, Premium) AS DiscountedPremium
FROM Policy;

SELECT * FROM fn_AgentRenewalQuotes(1);

EXEC usp_SearchPolicies @PolicyStatus = 'Active';

-- Execute only with a suitable active policy
-- EXEC usp_RenewPolicy @PolicyID = 1;