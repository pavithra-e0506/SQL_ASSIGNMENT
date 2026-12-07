CREATE DATABASE AirlineBookingDB;
USE AirlineBookingDB;

CREATE TABLE Flights
(
    FlightID INT PRIMARY KEY,
    FlightNumber VARCHAR(10) NOT NULL,
    Source VARCHAR(50),
    Destination VARCHAR(50)
);

CREATE TABLE FlightSeats
(
    SeatID INT IDENTITY(1,1) PRIMARY KEY,
    FlightID INT NOT NULL,
    FlightDate DATE NOT NULL,
    SeatNumber VARCHAR(5) NOT NULL,
    IsBooked BIT NOT NULL DEFAULT 0,

    CONSTRAINT FK_FlightSeats_Flights
        FOREIGN KEY (FlightID)
        REFERENCES Flights(FlightID),

    CONSTRAINT UQ_FlightSeats
        UNIQUE (FlightID, FlightDate, SeatNumber)
);

CREATE TABLE Bookings
(
    BookingID INT IDENTITY(1,1) PRIMARY KEY,
    SeatID INT NOT NULL,
    CustomerID INT NOT NULL,
    BookingDate DATETIME2 DEFAULT SYSDATETIME(),

    CONSTRAINT FK_Bookings_FlightSeats
        FOREIGN KEY (SeatID)
        REFERENCES FlightSeats(SeatID),

    CONSTRAINT UQ_Bookings_SeatID
        UNIQUE (SeatID)
);

INSERT INTO Flights
VALUES
(101, 'AI202', 'Chennai', 'Delhi'),
(102, 'AI305', 'Mumbai', 'Bangalore');

INSERT INTO FlightSeats
    (FlightID, FlightDate, SeatNumber)
VALUES
(101, '2026-12-01', 'A1'),
(101, '2026-12-01', 'A2'),
(101, '2026-12-01', 'A3'),
(101, '2026-12-01', 'A4'),
(102, '2026-12-01', 'B1'),
(102, '2026-12-01', 'B2');

-- 2.1 Booking transaction

CREATE PROCEDURE BookAirlineSeat
    @FlightID INT,
    @FlightDate DATE,
    @SeatNumber VARCHAR(5),
    @CustomerID INT
AS
BEGIN
    SET NOCOUNT ON;
    SET XACT_ABORT ON;

    BEGIN TRY

        BEGIN TRANSACTION;

        DECLARE @SeatID INT;
        DECLARE @IsBooked BIT;

        -- Acquire an update lock on the selected seat
        SELECT
            @SeatID = SeatID,
            @IsBooked = IsBooked
        FROM FlightSeats WITH (UPDLOCK, HOLDLOCK)
        WHERE FlightID = @FlightID
          AND FlightDate = @FlightDate
          AND SeatNumber = @SeatNumber;

        -- Check whether the seat exists
        IF @SeatID IS NULL
            THROW 50001, 'Seat does not exist.', 1;

        -- Check whether the seat is already booked
        IF @IsBooked = 1
            THROW 50002, 'Seat is already booked.', 1;

        -- Insert booking record
        INSERT INTO Bookings
            (SeatID, CustomerID)
        VALUES
            (@SeatID, @CustomerID);

        -- Update seat availability
        UPDATE FlightSeats
        SET IsBooked = 1
        WHERE SeatID = @SeatID;
        COMMIT TRANSACTION;

        PRINT 'Seat booked successfully.';
    END TRY

    BEGIN CATCH
        IF XACT_STATE() <> 0
            ROLLBACK TRANSACTION;
        PRINT ERROR_MESSAGE();

        THROW;
    END CATCH
END;

-- Execute the procedure

EXEC BookAirlineSeat
    @FlightID = 101,
    @FlightDate = '2026-12-01',
    @SeatNumber = 'A1',
    @CustomerID = 1001;

EXEC BookAirlineSeat
    @FlightID = 101,
    @FlightDate = '2026-12-01',
    @SeatNumber = 'A1',
    @CustomerID = 1002;

INSERT INTO FlightSeats
    (FlightID, FlightDate, SeatNumber)
VALUES
    (101, '2026-12-01', 'A5');

-- READ COMMITTED - Session 1:

SET TRANSACTION ISOLATION LEVEL READ COMMITTED;

BEGIN TRANSACTION;

SELECT SeatID, IsBooked
FROM FlightSeats
WHERE FlightID = 101
  AND FlightDate = '2026-12-01'
  AND SeatNumber = 'A5';

WAITFOR DELAY '00:00:10';

UPDATE FlightSeats
SET IsBooked = 1
WHERE FlightID = 101
  AND FlightDate = '2026-12-01'
  AND SeatNumber = 'A5';

COMMIT TRANSACTION;

-- Session 2

SET TRANSACTION ISOLATION LEVEL READ COMMITTED;

BEGIN TRANSACTION;

SELECT SeatID, IsBooked
FROM FlightSeats
WHERE FlightID = 101
  AND FlightDate = '2026-12-01'
  AND SeatNumber = 'A5';

COMMIT TRANSACTION;

-- Test 2 – SNAPSHOT

ALTER DATABASE AirlineBookingDB
SET ALLOW_SNAPSHOT_ISOLATION ON;

-- Session 1

SET TRANSACTION ISOLATION LEVEL SNAPSHOT;

BEGIN TRANSACTION;

SELECT *
FROM FlightSeats
WHERE FlightID = 101
  AND FlightDate = '2026-12-01'
  AND SeatNumber = 'A5';

WAITFOR DELAY '00:00:10';

UPDATE FlightSeats
SET IsBooked = 1
WHERE FlightID = 101
  AND FlightDate = '2026-12-01'
  AND SeatNumber = 'A5';

COMMIT TRANSACTION;

-- Session 2

SET TRANSACTION ISOLATION LEVEL SNAPSHOT;

BEGIN TRANSACTION;

SELECT *
FROM FlightSeats
WHERE FlightID = 101
  AND FlightDate = '2026-12-01'
  AND SeatNumber = 'A5';

WAITFOR DELAY '00:00:15';

UPDATE FlightSeats
SET IsBooked = 1
WHERE FlightID = 101
  AND FlightDate = '2026-12-01'
  AND SeatNumber = 'A5';

COMMIT TRANSACTION;

-- SERIALIZABLE

UPDATE FlightSeats
SET IsBooked = 0
WHERE FlightID = 101
  AND FlightDate = '2026-12-01'
  AND SeatNumber = 'A5';

-- Session 1
SET TRANSACTION ISOLATION LEVEL SERIALIZABLE;

BEGIN TRANSACTION;

SELECT *
FROM FlightSeats
WHERE FlightID = 101
  AND FlightDate = '2026-12-01'
  AND SeatNumber = 'A5';

WAITFOR DELAY '00:00:10';

UPDATE FlightSeats
SET IsBooked = 1
WHERE FlightID = 101
  AND FlightDate = '2026-12-01'
  AND SeatNumber = 'A5';

COMMIT TRANSACTION;

-- Session 2
SET TRANSACTION ISOLATION LEVEL SERIALIZABLE;

BEGIN TRANSACTION;

SELECT *
FROM FlightSeats
WHERE FlightID = 101
  AND FlightDate = '2026-12-01'
  AND SeatNumber = 'A5';

UPDATE FlightSeats
SET IsBooked = 1
WHERE FlightID = 101
  AND FlightDate = '2026-12-01'
  AND SeatNumber = 'A5';

COMMIT TRANSACTION;

-- Available seats query
SELECT
    SeatID,
    FlightID,
    FlightDate,
    SeatNumber
FROM FlightSeats
WHERE FlightID = 101
  AND FlightDate = '2026-12-01'
  AND IsBooked = 0;

--Clustered Index
EXEC sp_helpindex 'FlightSeats';

-- create a composite covering index
CREATE NONCLUSTERED INDEX IX_FlightSeats_Availability
ON FlightSeats
(
    FlightID,
    FlightDate,
    IsBooked
)
INCLUDE
(
    SeatNumber
);

-- 5.Effect of indexes on write performance

DROP TABLE IF EXISTS BookingWriteTest;

CREATE TABLE BookingWriteTest
(
    BookingID INT IDENTITY(1,1) PRIMARY KEY,
    FlightID INT NOT NULL,
    CustomerID INT NOT NULL,
    BookingDate DATETIME2 NOT NULL,
    SeatNumber VARCHAR(5) NOT NULL
);

-- Insert 100,000 records without the secondary index

DECLARE @StartTime DATETIME2;
DECLARE @EndTime DATETIME2;

SET @StartTime = SYSDATETIME();

;WITH Numbers AS
(
    SELECT TOP (100000)
        ROW_NUMBER() OVER (ORDER BY (SELECT NULL)) AS N
    FROM sys.all_objects a
    CROSS JOIN sys.all_objects b
)
INSERT INTO BookingWriteTest
(
    FlightID,
    CustomerID,
    BookingDate,
    SeatNumber
)
SELECT
    100 + (N % 50),
    1000 + N,
    DATEADD(DAY, N % 365, '2026-01-01'),
    CONCAT('S', N % 100)
FROM Numbers;

SET @EndTime = SYSDATETIME();

SELECT
    'Without Secondary Index' AS TestName,
    DATEDIFF(MILLISECOND, @StartTime, @EndTime)
        AS ExecutionTimeMs;

-- create a non-clustered index
CREATE NONCLUSTERED INDEX IX_BookingWriteTest_Flight
ON BookingWriteTest
(
    FlightID,
    BookingDate
);

TRUNCATE TABLE BookingWriteTest;

DECLARE @StartTime2 DATETIME2;
DECLARE @EndTime2 DATETIME2;

SET @StartTime2 = SYSDATETIME();

;WITH Numbers AS
(
    SELECT TOP (100000)
        ROW_NUMBER() OVER (ORDER BY (SELECT NULL)) AS N
    FROM sys.all_objects a
    CROSS JOIN sys.all_objects b
)
INSERT INTO BookingWriteTest
(
    FlightID,
    CustomerID,
    BookingDate,
    SeatNumber
)
SELECT
    100 + (N % 50),
    1000 + N,
    DATEADD(DAY, N % 365, '2026-01-01'),
    CONCAT('S', N % 100)
FROM Numbers;

SET @EndTime2 = SYSDATETIME();

SELECT
    'With Secondary Index' AS TestName,
    DATEDIFF(MILLISECOND, @StartTime2, @EndTime2)
        AS ExecutionTimeMs;

-- Implement retry logic using T-SQL
DECLARE @Attempt INT = 1;
DECLARE @MaxAttempts INT = 3;
DECLARE @Success BIT = 0;

WHILE @Attempt <= @MaxAttempts
BEGIN
    BEGIN TRY

        EXEC BookAirlineSeat
            @FlightID = 101,
            @FlightDate = '2026-12-01',
            @SeatNumber = 'A2',
            @CustomerID = 1005;

        SET @Success = 1;
        BREAK;

    END TRY

    BEGIN CATCH

        IF ERROR_NUMBER() = 1205
        BEGIN

            PRINT 'Deadlock detected. Retrying...';

            IF @Attempt = @MaxAttempts
                THROW;

            WAITFOR DELAY '00:00:02';

            SET @Attempt = @Attempt + 1;

        END
        ELSE
        BEGIN
            THROW;
        END

    END CATCH
END;

IF @Success = 1
    PRINT 'Booking completed successfully.';

--SAVEPOINT demonstration
BEGIN TRY

    BEGIN TRANSACTION;

    INSERT INTO Flights
    VALUES (103, 'AI450', 'Delhi', 'Chennai');

    SAVE TRANSACTION FlightSavepoint;

    INSERT INTO FlightSeats
        (FlightID, FlightDate, SeatNumber)
    VALUES
        (103, '2026-12-05', 'C1');

    -- Roll back only the seat insertion
    ROLLBACK TRANSACTION FlightSavepoint;

    COMMIT TRANSACTION;

    PRINT 'Flight saved successfully.';

END TRY

BEGIN CATCH

    IF XACT_STATE() = 1
        ROLLBACK TRANSACTION;

    ELSE IF XACT_STATE() = -1
        ROLLBACK TRANSACTION;

    THROW;

END CATCH;

--Check available seats
SELECT
    FlightID,
    FlightDate,
    SeatNumber
FROM FlightSeats
WHERE IsBooked = 0;

--Check confirmed bookings

SELECT
    B.BookingID,
    B.CustomerID,
    F.FlightNumber,
    FS.FlightDate,
    FS.SeatNumber,
    B.BookingDate
FROM Bookings B
INNER JOIN FlightSeats FS
    ON B.SeatID = FS.SeatID
INNER JOIN Flights F
    ON FS.FlightID = F.FlightID;

--Check index information

EXEC sp_helpindex 'FlightSeats';
EXEC sp_helpindex 'Bookings';

-- Check index usage statistics

SELECT
    OBJECT_NAME(S.object_id) AS TableName,
    I.name AS IndexName,
    S.user_seeks,
    S.user_scans,
    S.user_lookups,
    S.user_updates
FROM sys.dm_db_index_usage_stats S
INNER JOIN sys.indexes I
    ON S.object_id = I.object_id
    AND S.index_id = I.index_id
WHERE S.database_id = DB_ID('AirlineBookingDB');