# Insurance Policy Reporting
##  Functions, Aggregation, Grouping and Joins


### 1. Business Scenario

An insurance company's policy-administration team requires reports to monitor policy details, customer information, premium collections, claim amounts and agent performance.

The system helps the team:

- Identify policies approaching their expiry dates.
- Analyze premium collections across insurance products.
- Identify customers with multiple active policies.
- Calculate claim ratios for different products.
- Find policies without claims.
- Analyze average premiums across customer age groups.
- Monitor monthly policy registrations.
- Identify top-performing insurance agents.

### 2. Assignment Requirements

The assignment covers the following tasks:

**Task 1 – Reporting Queries**

Develop eight SQL queries to generate:

1. Policies expiring in the next 30 days.
2. Premium collected per insurance product.
3. Customers with more than one active policy.
4. Claim ratio per product.
5. Policies without claims.
6. Average premium by customer age band.
7. Monthly new policies.
8. Top five agents based on premium.

**Task 2 – Date and String Functions**

Use the following functions:

- `DATEADD()` – Add intervals to dates.
- `DATEDIFF()` – Calculate date differences.
- `CASE` – Categorize customers into age bands.
- `CONCAT()` – Combine strings.
- `RIGHT()` – Extract characters from the right.
- `UPPER()` – Convert text to uppercase.
- `LEN()` – Calculate string length.

**Task 3 – JSON Operations**

- Store policy riders using the native SQL Server `JSON` data type.
- Use `JSON_VALUE()` to extract individual JSON values.
- Use `OPENJSON()` to expand JSON arrays.
- Identify policies containing a Critical Illness rider.

**Task 4 – Regular Expressions**

Use `REGEXP_LIKE()` to validate insurance policy number formats.

**Task 5 – Grouping and Filtering**

- Demonstrate `GROUP BY` and `HAVING`.
- Explain the difference between `WHERE` and `HAVING`.

**Task 6 – SQL Joins**

Demonstrate all five join types:

- INNER JOIN
- LEFT JOIN
- RIGHT JOIN
- FULL OUTER JOIN
- CROSS JOIN


### 3. Database Design

The database is named `InsuranceReportingDB`.

It contains five tables.

| Table | Description |
|---|---|
| Customer | Stores customer information and date of birth. |
| Product | Stores available insurance products. |
| Agent | Stores insurance agent details. |
| Policy | Stores policy numbers, premiums, dates, status and JSON riders. |
| Claim | Stores claims associated with insurance policies. |

#### 3.1 Entity Relationships

- One customer can own multiple insurance policies.
- One insurance product can be associated with multiple policies.
- One agent can manage multiple policies.
- One policy can have multiple claims.

#### 3.2 Database Relationship Diagram

```text
CUSTOMER
   |
   | 1 : Many
   |
 POLICY -------- PRODUCT
   |
   | Many : 1
   |
 AGENT

 POLICY
   |
   | 1 : Many
   |
 CLAIM
```

#### 3.3 Important Data Integrity Constraints

The database uses:

- PRIMARY KEY to uniquely identify records.
- FOREIGN KEY to maintain relationships between tables.
- NOT NULL to enforce mandatory fields.
- UNIQUE to prevent duplicate email addresses, policy numbers and product names.
- CHECK to validate premium amounts, policy status and date ranges.
- JSON data type to ensure valid JSON documents in the Riders column.

### 4. Implementation Details

#### 4.1 Database Creation

Create the database `InsuranceReportingDB` and configure the SQL Server 2025 compatibility level.

#### 4.2 Table Creation

Create the five relational tables with appropriate primary keys, foreign keys and validation constraints.

#### 4.3 Sample Data Insertion

Insert sample records representing:

- Six customers.
- Four insurance products.
- Four insurance agents.
- Nine insurance policies.
- Five insurance claims.

The sample data includes customers with multiple policies, products without policies, agents without assigned policies and policies without claims.

#### 4.4 Reporting and Analysis

Execute the eight reporting queries to generate business insights.

#### 4.5 JSON Processing

Store insurance riders in JSON format and retrieve rider information using SQL Server JSON functions.

#### 4.6 Data Validation

Use regular expressions to validate policy number formats and demonstrate data integrity constraints.

### 5. SQL Concepts Demonstrated

| Concept | SQL Functions / Statements |
|---|---|
| Date Functions | DATEADD, DATEDIFF, YEAR, MONTH |
| Conditional Logic | CASE |
| String Functions | CONCAT, RIGHT, UPPER, LEN |
| JSON Functions | JSON_VALUE, OPENJSON, ISJSON |
| Regular Expressions | REGEXP_LIKE |
| Aggregate Functions | COUNT, SUM, AVG |
| Grouping | GROUP BY |
| Group Filtering | HAVING |
| Row Filtering | WHERE |
| Sorting | ORDER BY |
| Result Limiting | TOP |
| Null Handling | ISNULL, NULLIF |
| Joins | INNER, LEFT, RIGHT, FULL OUTER, CROSS |
| Common Table Expressions | WITH |

### 6. Project Folder Structure

```text
Insurance-Policy-Reporting/
│
├── reports.sql
│
├── Expected_Results.md
│
└── README.md
```

**File descriptions:**

- `reports.sql` – Contains database creation, table definitions, sample data, reporting queries, JSON operations, regular expression validation and join demonstrations.
- `Expected_Results.md` – Contains expected query outputs and explanations of the SQL concepts used.
- `README.md` – Provides project overview, assignment requirements, database design and execution instructions.


### 7. Expected Outcome

After completing this assignment, the database should be capable of generating reports that help an insurance policy-administration team analyze:

- Upcoming policy expirations.
- Product-wise premium collections.
- Customer policy distribution.
- Product-wise claim ratios.
- Policies without claims.
- Age-based premium distribution.
- Monthly policy registration trends.
- Agent-wise premium performance.

The implementation demonstrates how SQL Server 2025 can be used to transform relational and JSON data into meaningful business reports using advanced SQL querying techniques.

---