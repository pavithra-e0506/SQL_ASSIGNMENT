# Bank Branch Accounts Management System

## 1. Business Scenario

A bank operates multiple branches and manages customer accounts across these branches. Each customer may have one or more accounts, and an account may be jointly owned by multiple customers.

The bank maintains information about customers, their addresses, account types, branch details, and relationship managers. It also needs to store KYC information in JSON format and maintain an archive of account changes for auditing purposes.

The existing bank sheet contains repeated customer and branch details, making data maintenance difficult. It may also contain multiple account numbers and balances in a single cell.

To solve these problems, the bank wants to convert the unstructured sheet into a properly normalized relational database using SQL Server.

The system must also support account operations, transaction history through the `OUTPUT` clause, and reports based on account opening dates and balances.

## 2. Assignment Tasks

1. Normalize the given bank sheet from UNF to 1NF, 2NF, 3NF, and BCNF.
2. Identify candidate keys, composite keys, and functional dependencies.
3. Design an ER diagram for the final database structure.
4. Create tables using suitable SQL Server data types and constraints.
5. Store KYC details using JSON and validate them with `ISJSON`.
6. Demonstrate `DROP`, `TRUNCATE`, `DELETE`, identity behaviour, and rollback.
7. Demonstrate `INSERT`, `UPDATE`, and `DELETE` operations using the `OUTPUT` clause to store affected records in an archive table.
8. Retrieve accounts opened in the previous quarter with balances above a specified threshold using SQL filtering conditions.

## 3. Normalization

Normalization is the process of organizing data into multiple related tables to reduce duplication and improve data consistency.

### 3.1 Unnormalized Form (UNF)

The original bank sheet may contain multiple values in a single column.

**Example:**

| CustomerID | CustomerName | AccountNumbers | AccountTypes | Balances | BranchName |
|---|---|---|---|---|---|
| 101 | Arun Kumar | 10001, 10002 | Savings, Current | 25000, 50000 | Coimbatore Main |
| 102 | Priya | 10003, 10004 | Savings, Salary | 15000, 30000 | Chennai Main |

**Problems:**
- Multiple account numbers are stored in one cell.
- Account types and balances are not atomic.
- Customer and branch details are repeated.
- Updating or deleting individual account information becomes difficult.

### 3.2 First Normal Form (1NF)

A table is in 1NF when:
- Each cell contains only one value.
- Each row represents a single record.
- There are no repeating groups or multiple values in a column.

**Example:**

| CustomerID | CustomerName | AccountNumber | AccountType | Balance | BranchName |
|---|---|---|---|---:|---|
| 101 | Arun Kumar | 10001 | Savings | 25000 | Coimbatore Main |
| 101 | Arun Kumar | 10002 | Current | 50000 | Coimbatore Main |
| 102 | Priya | 10003 | Savings | 15000 | Chennai Main |
| 102 | Priya | 10004 | Salary | 30000 | Chennai Main |

Now, each account is represented by a separate row.

### 3.3 Second Normal Form (2NF)

A table is in 2NF when:
- It is already in 1NF.
- Every non-key attribute depends on the whole candidate key.
- There are no partial dependencies.

**Example of a composite-key relation:**

Consider a joint-account-holder sheet:

| CustomerID | AccountNumber | CustomerName | OwnershipType |
|---|---|---|---|
| 101 | 10001 | Arun Kumar | Primary |
| 102 | 10001 | Priya | Joint |
| 101 | 10002 | Arun Kumar | Primary |

Candidate key: `(CustomerID, AccountNumber)`

Functional dependency:

`CustomerID → CustomerName`

Here, CustomerName depends only on CustomerID, which is part of the composite key. This is a partial dependency.

**Decomposition:**

- Customers(CustomerID, CustomerName)
- AccountHolders(CustomerID, AccountNumber, OwnershipType)

This removes the partial dependency.

**Note:** In the final Accounts table, AccountNumber is independently unique. The composite key example above applies to the separate joint-account-holder relation.

### 3.4 Third Normal Form (3NF)

A table is in 3NF when:
- It is already in 2NF.
- It has no transitive dependencies.
- Non-key attributes depend directly on the primary key.

**Example:**

`AccountNumber → BranchID → BranchName`

Here, BranchName depends on BranchID rather than directly on AccountNumber.

Similarly:

`AccountNumber → ManagerID → ManagerName`

**Decomposition:**

- Accounts(AccountID, AccountNumber, BranchID, ManagerID)
- Branches(BranchID, BranchName, ...)
- RelationshipManagers(ManagerID, ManagerName, ...)

This removes transitive dependencies and avoids repeating branch and manager details for every account.

### 3.5 Boyce-Codd Normal Form (BCNF)

A table is in BCNF when every determinant in a non-trivial functional dependency is a candidate key or superkey.

**Illustrative example:**

Assume a bank has a business rule that each relationship manager handles only one account type.

Functional dependency:

`ManagerID → AccountType`

Suppose the relation is:

`BranchManager(BranchID, ManagerID, AccountType)`

Candidate key: `(BranchID, ManagerID)`

Since ManagerID alone determines AccountType but is not a superkey of this relation, the relation violates BCNF.

**Decomposition:**

- ManagerAccountType(ManagerID, AccountType)
- BranchManager(BranchID, ManagerID)

This removes the BCNF violation.

**Note:** This is an illustrative business rule used to explain BCNF. It is not a universal rule for every bank.

## 4. Final Database Structure to Be Created

After normalization, the database will contain eight tables.

| Table | Purpose |
|---|---|
| Customers | Stores customer personal and KYC details |
| CustomerAddresses | Stores customer address information |
| Branches | Stores bank branch details |
| RelationshipManagers | Stores relationship manager details |
| AccountTypes | Stores account categories |
| Accounts | Stores individual bank account details |
| AccountHolders | Connects customers with accounts, including joint holders |
| AccountArchive | Stores account changes for auditing |

### 4.1 Customers

Stores the personal information of bank customers.

| Column | Data Type | Key / Constraint |
|---|---|---|
| CustomerID | INT IDENTITY | Primary Key |
| CustomerNumber | VARCHAR(20) | UNIQUE |
| CustomerName | NVARCHAR(100) | NOT NULL |
| PhoneNumber | VARCHAR(15) | UNIQUE |
| Email | VARCHAR(120) | NULL |
| KYCDetails | JSON | ISJSON validation |

**Sample data:**

| CustomerID | CustomerNumber | CustomerName | PhoneNumber | Email |
|---:|---|---|---|---|
| 1 | CUST001 | Arun Kumar | 9876543210 | arun@email.com |
| 2 | CUST002 | Priya | 9876543211 | priya@email.com |
| 3 | CUST003 | Karthik | 9876543212 | karthik@email.com |

**Keys:**
- Primary key: CustomerID
- Candidate keys: CustomerID, CustomerNumber, PhoneNumber

### 4.2 CustomerAddresses

Stores multiple address types for customers.

| Column | Data Type | Key / Constraint |
|---|---|---|
| AddressID | INT IDENTITY | Primary Key |
| CustomerID | INT | Foreign Key |
| AddressType | VARCHAR(20) | CHECK |
| AddressLine | NVARCHAR(200) | NOT NULL |
| City | NVARCHAR(60) | NOT NULL |
| State | NVARCHAR(60) | NOT NULL |
| Pincode | VARCHAR(10) | NOT NULL |

**Sample data:**

| AddressID | CustomerID | AddressType | City | State |
|---:|---:|---|---|---|
| 1 | 1 | Home | Coimbatore | Tamil Nadu |
| 2 | 2 | Home | Chennai | Tamil Nadu |
| 3 | 3 | Office | Madurai | Tamil Nadu |

**Keys:**
- Primary key: AddressID
- Foreign key: CustomerID references Customers(CustomerID)
- Candidate key: AddressID
- Composite unique key: (CustomerID, AddressType)

### 4.3 Branches

Stores bank branch information.

| Column | Data Type | Key / Constraint |
|---|---|---|
| BranchID | INT IDENTITY | Primary Key |
| BranchCode | VARCHAR(15) | UNIQUE |
| BranchName | NVARCHAR(100) | NOT NULL |
| Address | NVARCHAR(200) | NOT NULL |
| City | NVARCHAR(60) | NOT NULL |
| State | NVARCHAR(60) | NOT NULL |

**Sample data:**

| BranchID | BranchCode | BranchName | City |
|---:|---|---|---|
| 1 | BR001 | Coimbatore Main | Coimbatore |
| 2 | BR002 | Chennai Main | Chennai |
| 3 | BR003 | Madurai Main | Madurai |

**Keys:**
- Primary key: BranchID
- Candidate keys: BranchID, BranchCode

### 4.4 RelationshipManagers

Stores the details of employees managing customer accounts.

| Column | Data Type | Key / Constraint |
|---|---|---|
| ManagerID | INT IDENTITY | Primary Key |
| EmployeeCode | VARCHAR(20) | UNIQUE |
| ManagerName | NVARCHAR(100) | NOT NULL |
| PhoneNumber | VARCHAR(15) | NOT NULL |
| Email | VARCHAR(120) | NULL |

**Sample data:**

| ManagerID | EmployeeCode | ManagerName |
|---:|---|---|
| 1 | EMP001 | Rajesh |
| 2 | EMP002 | Divya |
| 3 | EMP003 | Kumar |

**Keys:**
- Primary key: ManagerID
- Candidate keys: ManagerID, EmployeeCode

### 4.5 AccountTypes

Stores the different types of bank accounts.

| Column | Data Type | Key / Constraint |
|---|---|---|
| AccountTypeID | INT IDENTITY | Primary Key |
| TypeName | VARCHAR(40) | UNIQUE |
| Description | NVARCHAR(200) | NULL |

**Sample data:**

| AccountTypeID | TypeName | Description |
|---:|---|---|
| 1 | Savings | Personal savings account |
| 2 | Current | Business transaction account |
| 3 | Salary | Salary-linked account |

**Keys:**
- Primary key: AccountTypeID
- Candidate keys: AccountTypeID, TypeName

### 4.6 Accounts

Stores individual bank account information.

| Column | Data Type | Key / Constraint |
|---|---|---|
| AccountID | INT IDENTITY | Primary Key |
| AccountNumber | VARCHAR(20) | UNIQUE |
| AccountTypeID | INT | Foreign Key |
| BranchID | INT | Foreign Key |
| ManagerID | INT | Nullable Foreign Key |
| OpenedDate | DATE | NOT NULL |
| CurrentBalance | DECIMAL(18,2) | DEFAULT 0, CHECK |
| AccountStatus | VARCHAR(20) | DEFAULT, CHECK |

**Sample data:**

| AccountID | AccountNumber | AccountTypeID | BranchID | ManagerID | OpenedDate | CurrentBalance | AccountStatus |
|---:|---|---:|---:|---:|---|---:|---|
| 1 | 10001 | 1 | 1 | 1 | 2026-01-15 | 25000.00 | Active |
| 2 | 10002 | 2 | 1 | 2 | 2026-02-10 | 50000.00 | Active |
| 3 | 10003 | 1 | 2 | 2 | 2026-03-05 | 15000.00 | Dormant |

**Keys:**
- Primary key: AccountID
- Candidate keys: AccountID, AccountNumber
- Foreign keys: AccountTypeID, BranchID, ManagerID

### 4.7 AccountHolders

Connects customers and accounts. This table supports joint accounts where multiple customers can hold the same account.

| Column | Data Type | Key / Constraint |
|---|---|---|
| CustomerID | INT | Composite Primary Key, Foreign Key |
| AccountID | INT | Composite Primary Key, Foreign Key |
| OwnershipType | VARCHAR(20) | CHECK |

**Sample data:**

| CustomerID | AccountID | OwnershipType |
|---:|---:|---|
| 1 | 1 | Primary |
| 2 | 1 | Joint |
| 1 | 2 | Primary |
| 2 | 3 | Primary |

**Keys:**
- Composite primary key: (CustomerID, AccountID)
- Foreign keys: CustomerID references Customers and AccountID references Accounts
- Candidate key: (CustomerID, AccountID)

### 4.8 AccountArchive

Stores account changes for auditing and historical tracking.

| Column | Data Type | Key / Constraint |
|---|---|---|
| ArchiveID | BIGINT IDENTITY | Primary Key |
| AccountID | INT | Nullable |
| AccountNumber | VARCHAR(20) | NOT NULL |
| ActionType | VARCHAR(10) | CHECK |
| OldBalance | DECIMAL(18,2) | NULL |
| NewBalance | DECIMAL(18,2) | NULL |
| ActionDate | DATETIME2(0) | DEFAULT |

**Sample data:**

| ArchiveID | AccountID | AccountNumber | ActionType | OldBalance | NewBalance |
|---:|---:|---|---|---:|---:|
| 1 | 1 | 10001 | INSERT | NULL | 25000.00 |
| 2 | 1 | 10001 | UPDATE | 25000.00 | 30000.00 |
| 3 | 2 | 10002 | DELETE | 50000.00 | NULL |

**Keys:**
- Primary key: ArchiveID
- Candidate key: ArchiveID
- No foreign key to Accounts, so historical archive records can remain even after an account is deleted.

### 4.9 Key Summary

| Key Type | Table | Key |
|---|---|---|
| Primary key | Customers | CustomerID |
| Primary key | Branches | BranchID |
| Primary key | RelationshipManagers | ManagerID |
| Primary key | AccountTypes | AccountTypeID |
| Primary key | Accounts | AccountID |
| Primary key | CustomerAddresses | AddressID |
| Composite primary key | AccountHolders | CustomerID + AccountID |
| Primary key | AccountArchive | ArchiveID |
| Candidate key | Customers | CustomerID, CustomerNumber, PhoneNumber |
| Candidate key | Accounts | AccountID, AccountNumber |
| Composite unique key | CustomerAddresses | CustomerID + AddressType |

A **candidate key** is a minimal column or set of columns that uniquely identifies a row. A **composite key** consists of two or more columns used together to identify a row.

## 5. Relationships Between Tables

| Parent Table | Child Table | Relationship |
|---|---|---|
| Customers | CustomerAddresses | One-to-Many |
| Customers | AccountHolders | One-to-Many |
| Accounts | AccountHolders | One-to-Many |
| AccountTypes | Accounts | One-to-Many |
| Branches | Accounts | One-to-Many |
| RelationshipManagers | Accounts | One-to-Many |
| Accounts | AccountArchive | No Foreign Key |

The Customers and Accounts tables have a many-to-many relationship through AccountHolders.


## 6. Data Types Used and Reasons

| Data Type | Used For | Reason |
|---|---|---|
| INT | IDs | Suitable for normal numeric identifiers |
| BIGINT | ArchiveID | Supports a larger number of archive records |
| VARCHAR | Phone, email, codes | Suitable for non-Unicode codes and contact values |
| NVARCHAR | Names and addresses | Supports Unicode and regional-language characters |
| DATE | OpenedDate | Stores only the date without time |
| DECIMAL(18,2) | Account balances | Stores exact monetary values with two decimal places |
| JSON | KYCDetails | Stores structured KYC information |
| DATETIME2(0) | ActionDate | Stores date and time with suitable precision |
| IDENTITY | Auto-generated IDs | Automatically generates sequential numeric IDs |

**Why DECIMAL instead of FLOAT?**

DECIMAL stores exact decimal values, which is important for financial calculations. FLOAT may introduce rounding differences.

**Why JSON for KYC?**

KYC information may contain structured details such as document type, document number, and verification status. JSON allows these related values to be stored together.

Example:

```json
{
  "documentType": "Aadhaar",
  "documentNumber": "XXXX-XXXX-1234",
  "verificationStatus": "Verified"
}
```

The `ISJSON` constraint validates that the stored value contains valid JSON. The JSON `OBJECT` constraint ensures the value is a JSON object.

## 7. Constraints and Cascading Rules

| Constraint | Purpose |
|---|---|
| PRIMARY KEY | Uniquely identifies each row |
| FOREIGN KEY | Maintains relationships between tables |
| UNIQUE | Prevents duplicate values |
| NOT NULL | Ensures mandatory values are provided |
| CHECK | Validates values against conditions |
| DEFAULT | Provides a value when none is supplied |
| IDENTITY | Automatically generates IDs |

**Cascading rules used:**

- CustomerAddresses → Customers: `ON DELETE CASCADE`
- AccountHolders → Accounts: `ON DELETE CASCADE`
- Accounts → RelationshipManagers: `ON DELETE SET NULL`

These rules maintain referential integrity when related records are deleted.

## 8. SQL Operations: DROP, TRUNCATE and DELETE

| Command | Description |
|---|---|
| DELETE | Removes selected or all rows from a table |
| TRUNCATE | Removes all rows while retaining the table structure |
| DROP | Removes the entire table structure and its data |

**Identity behaviour:**
- DELETE generally does not reset the identity counter.
- TRUNCATE resets the identity counter to its seed.
- DROP removes the table itself.

The operations script demonstrates these differences using separate test tables.

**Rollback demonstration:**

A transaction can be rolled back before it is committed.

```sql
BEGIN TRANSACTION;

DELETE FROM TestTable;

ROLLBACK TRANSACTION;
```

The deleted rows are restored because the transaction was rolled back.

## 9. OUTPUT Clause and Account Archive

The `OUTPUT` clause captures values affected by INSERT, UPDATE, and DELETE operations.

- INSERT uses `inserted` to capture new values.
- UPDATE uses `deleted` for old values and `inserted` for new values.
- DELETE uses `deleted` to capture removed values.

These captured values are inserted into AccountArchive for auditing.

Example:

```sql
DECLARE @Changes TABLE
(
    AccountID INT,
    AccountNumber VARCHAR(20),
    NewBalance DECIMAL(18,2)
);

UPDATE Accounts
SET CurrentBalance = 30000.00
OUTPUT
    inserted.AccountID,
    inserted.AccountNumber,
    inserted.CurrentBalance
INTO @Changes
WHERE AccountNumber = '10001';

SELECT * FROM @Changes;
```

The complete `operations.sql` script demonstrates INSERT, UPDATE, and DELETE with archive capture.

## 10. Previous Quarter Account Report

**Business requirement:**

The bank wants to retrieve accounts opened during the previous calendar quarter with a balance above a specified threshold.

The query demonstrates:

| SQL Clause / Operator | Purpose |
|---|---|
| WHERE | Filters records |
| AND | Combines conditions |
| OR | Allows alternative conditions |
| IN | Checks multiple possible values |
| BETWEEN | Checks a date range |
| LIKE | Searches matching text patterns |
| AS | Provides column aliases |

The query uses dynamic quarter boundaries so that it automatically identifies the previous quarter.

Example:

```sql
DECLARE @CurrentQuarterStart DATE =
    DATEADD(QUARTER, DATEDIFF(QUARTER, 0, GETDATE()), 0);

DECLARE @PreviousQuarterStart DATE =
    DATEADD(QUARTER, -1, @CurrentQuarterStart);

DECLARE @MinimumBalance DECIMAL(18,2) = 10000.00;

SELECT
    A.AccountNumber AS Account_No,
    C.CustomerName AS Customer_Name,
    AT.TypeName AS Account_Type,
    B.BranchName AS Branch_Name,
    A.OpenedDate AS Account_Opened_Date,
    A.CurrentBalance AS Balance
FROM Accounts A
INNER JOIN AccountHolders AH
    ON A.AccountID = AH.AccountID
INNER JOIN Customers C
    ON AH.CustomerID = C.CustomerID
INNER JOIN AccountTypes AT
    ON A.AccountTypeID = AT.AccountTypeID
INNER JOIN Branches B
    ON A.BranchID = B.BranchID
WHERE
    A.OpenedDate BETWEEN @PreviousQuarterStart
                     AND DATEADD(DAY, -1, @CurrentQuarterStart)
    AND A.CurrentBalance > @MinimumBalance
    AND A.AccountStatus IN ('Active', 'Dormant')
    AND (AT.TypeName LIKE '%Savings%'
         OR B.BranchName LIKE '%Main%')
ORDER BY A.CurrentBalance DESC;
```

**Note:** This query returns one row per matching account-holder combination. A joint account can therefore appear more than once. To return only one row per account, filter for the primary holder or use an appropriate aggregation.


## 11. Conclusion

The Bank Branch Accounts Management System converts a denormalized bank sheet into a structured relational database.

Normalization reduces duplicate data and improves consistency. Primary keys, candidate keys, composite keys, foreign keys, and constraints maintain data integrity. Suitable SQL Server data types ensure that customer details, balances, dates, and KYC information are stored appropriately.

The project also demonstrates essential SQL Server operations, including table management, transactions, the OUTPUT clause, audit archiving, and analytical queries.