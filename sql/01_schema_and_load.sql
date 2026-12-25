-- ====================================================================
-- 01_schema_and_load.sql : Car Sales Analytics (PostgreSQL 16)
-- Creates the 9 tables with keys and constraints, then loads the CSVs
-- from the "Car sales datasets" folder.
--
-- HOW TO RUN (from the repository root, so the "Car sales datasets" path resolves):
--   createdb carsales
--   psql -d carsales -f sql/01_schema_and_load.sql
--
-- Safe to re-run: it drops and rebuilds the tables first, and the
-- PRIMARY KEYs make a duplicate load fail instead of silently
-- doubling the data.
--
-- In DBeaver: run the CREATE TABLE part (up to the LOAD marker), then
-- import each CSV with right-click table > Import Data, in the order
-- listed in the LOAD section.
-- ====================================================================

-- Dropped in reverse dependency order so a re-run starts clean.
DROP VIEW  IF EXISTS v_purchase_events, v_sales_detail, v_params;
DROP TABLE IF EXISTS service_records, financing, sales, vehicles,
                     customers, employees, car_models, brands, dealerships CASCADE;

-- ---------- Reference tables ----------
CREATE TABLE brands (
    brand_id          INT         PRIMARY KEY,
    brand_name        VARCHAR(50) NOT NULL UNIQUE,
    country_of_origin VARCHAR(50) NOT NULL
);

CREATE TABLE dealerships (
    dealership_id   INT          PRIMARY KEY,
    dealership_name VARCHAR(100) NOT NULL UNIQUE,
    city            VARCHAR(50)  NOT NULL,
    province        VARCHAR(50)  NOT NULL,
    opened_date     DATE         NOT NULL
);

CREATE TABLE car_models (
    model_id   INT          PRIMARY KEY,
    brand_id   INT          NOT NULL REFERENCES brands (brand_id),
    model_name VARCHAR(100) NOT NULL,
    segment    VARCHAR(20)  NOT NULL
               CHECK (segment IN ('EV', 'Hatchback', 'MPV', 'Pickup', 'SUV', 'Sedan')),
    fuel_type  VARCHAR(20)  NOT NULL
               CHECK (fuel_type IN ('Diesel', 'Electric', 'Hybrid', 'Petrol')),
    base_price BIGINT       NOT NULL CHECK (base_price > 0)
);

CREATE TABLE employees (
    employee_id          INT          PRIMARY KEY,
    full_name            VARCHAR(100) NOT NULL,
    dealership_id        INT          NOT NULL REFERENCES dealerships (dealership_id),
    role                 VARCHAR(30)  NOT NULL
                         CHECK (role IN ('Sales Executive', 'Sales Manager', 'Senior Sales')),
    hire_date            DATE         NOT NULL,
    monthly_target_units INT          NOT NULL CHECK (monthly_target_units >= 0),
    manager_id           INT          REFERENCES employees (employee_id)  -- NULL for managers
);

CREATE TABLE customers (
    customer_id     INT          PRIMARY KEY,
    full_name       VARCHAR(150) NOT NULL,
    gender          CHAR(1)      CHECK (gender IN ('F', 'M')),          -- NULL for corporate customers
    birth_date      DATE,                                               -- NULL for corporate customers
    city            VARCHAR(50)  NOT NULL,
    email           VARCHAR(150) UNIQUE,
    phone           VARCHAR(20),                                        -- text: keeps the leading 0
    registered_date DATE         NOT NULL,
    customer_type   VARCHAR(20)  NOT NULL CHECK (customer_type IN ('Corporate', 'Individual'))
);

-- ---------- Transaction tables ----------
CREATE TABLE vehicles (
    vehicle_id    INT         PRIMARY KEY,
    vin           VARCHAR(20) NOT NULL UNIQUE,
    model_id      INT         NOT NULL REFERENCES car_models (model_id),
    dealership_id INT         NOT NULL REFERENCES dealerships (dealership_id),
    model_year    INT         NOT NULL,
    color         VARCHAR(20) NOT NULL,
    cost_price    BIGINT      NOT NULL CHECK (cost_price > 0),
    list_price    BIGINT      NOT NULL CHECK (list_price > 0),
    arrival_date  DATE        NOT NULL,
    status        VARCHAR(20) NOT NULL CHECK (status IN ('In Stock', 'Reserved', 'Sold'))
);

CREATE TABLE sales (
    sale_id         INT         PRIMARY KEY,
    vehicle_id      INT         NOT NULL UNIQUE REFERENCES vehicles (vehicle_id),  -- one car, one sale
    customer_id     INT         NOT NULL REFERENCES customers (customer_id),
    employee_id     INT         NOT NULL REFERENCES employees (employee_id),
    sale_date       DATE        NOT NULL,
    sale_price      BIGINT      NOT NULL CHECK (sale_price > 0),
    discount_amount BIGINT      NOT NULL CHECK (discount_amount >= 0),
    payment_method  VARCHAR(20) NOT NULL CHECK (payment_method IN ('Cash', 'Credit', 'Lease')),
    sales_channel   VARCHAR(20) NOT NULL CHECK (sales_channel IN ('Exhibition', 'Online', 'Showroom'))
);

CREATE TABLE financing (
    financing_id      INT          PRIMARY KEY,
    sale_id           INT          NOT NULL UNIQUE REFERENCES sales (sale_id),
    lender            VARCHAR(50)  NOT NULL,
    down_payment      BIGINT       NOT NULL CHECK (down_payment >= 0),
    loan_amount       BIGINT       NOT NULL CHECK (loan_amount > 0),
    tenor_months      INT          NOT NULL CHECK (tenor_months > 0),
    interest_rate_pct NUMERIC(5,2) NOT NULL CHECK (interest_rate_pct >= 0),
    approval_status   VARCHAR(20)  NOT NULL CHECK (approval_status IN ('Approved', 'Pending'))
);

CREATE TABLE service_records (
    service_id   INT         PRIMARY KEY,
    sale_id      INT         NOT NULL REFERENCES sales (sale_id),
    service_date DATE        NOT NULL,
    service_type VARCHAR(20) NOT NULL CHECK (service_type IN ('Recall', 'Repair', 'Routine', 'Warranty')),
    cost         BIGINT      NOT NULL CHECK (cost >= 0),
    odometer_km  INT         NOT NULL CHECK (odometer_km >= 0)
);

-- ====================================================================
-- LOAD (order matters: parent tables before child tables)
-- \copy runs on your computer, so the paths are relative to where you
-- start psql. Run from the repository root.
-- ====================================================================
\copy brands          FROM 'Car sales datasets/brands.csv'          WITH (FORMAT csv, HEADER true)
\copy dealerships     FROM 'Car sales datasets/dealerships.csv'     WITH (FORMAT csv, HEADER true)
\copy car_models      FROM 'Car sales datasets/car_models.csv'      WITH (FORMAT csv, HEADER true)
\copy employees       FROM 'Car sales datasets/employees.csv'       WITH (FORMAT csv, HEADER true)
\copy customers       FROM 'Car sales datasets/customers.csv'       WITH (FORMAT csv, HEADER true)
\copy vehicles        FROM 'Car sales datasets/vehicles.csv'        WITH (FORMAT csv, HEADER true)
\copy sales           FROM 'Car sales datasets/sales.csv'           WITH (FORMAT csv, HEADER true)
\copy financing       FROM 'Car sales datasets/financing.csv'       WITH (FORMAT csv, HEADER true)
\copy service_records FROM 'Car sales datasets/service_records.csv' WITH (FORMAT csv, HEADER true)

-- ---------- Check: row counts after loading ----------
SELECT 'brands' AS tbl, COUNT(*) AS rows FROM brands
UNION ALL SELECT 'dealerships',     COUNT(*) FROM dealerships
UNION ALL SELECT 'car_models',      COUNT(*) FROM car_models
UNION ALL SELECT 'employees',       COUNT(*) FROM employees
UNION ALL SELECT 'customers',       COUNT(*) FROM customers
UNION ALL SELECT 'vehicles',        COUNT(*) FROM vehicles
UNION ALL SELECT 'sales',           COUNT(*) FROM sales
UNION ALL SELECT 'financing',       COUNT(*) FROM financing
UNION ALL SELECT 'service_records', COUNT(*) FROM service_records;
