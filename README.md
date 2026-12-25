# Car Sales SQL Analysis

SQL analysis of a multi-dealership car retailer in Indonesia, built in **PostgreSQL**. It answers 13 business questions for leadership, sales management and marketing, using a 9-table relational database with **2,912 sales** over almost four years.

**Tools:** PostgreSQL 16 · DBeaver · SQL (JOINs, CTEs, window functions, `FILTER`)
**Data:** synthetic practice data, 22 Jan 2023 – 31 Oct 2026 (see [Data notes](#data-notes-and-limitations))

---

## Key findings

1. **2026 (Jan–Oct): 635 cars, IDR 196.2 bn revenue, IDR 28.3 bn gross profit (14.4% margin).** The margin has risen every year, from 10.9% in 2023.
2. **Revenue is flat, not growing.** It is down 1.9% against the same months of 2025, because cars sold fell 5.9% (675 to 635) while the average price rose.
3. **The decline is concentrated.** Daihatsu (−5.5 bn) and Mitsubishi (−3.4 bn) lost the most. Hyundai, BYD and Nissan grew. Inside Daihatsu, the cheap Sigra and Ayla models fell the most.
4. **Nobody dominates.** The top dealership holds 9.8% of revenue and the top salesperson 3.6%. Surabaya Jaya Auto ranks 2nd over all years but last in 2026.
5. **Customers do come back:** 53.2% of buyers bought more than once, but 578 of 2,200 registered customers never bought.

## Dataset: how much data is analyzed

| Table | Rows | What it holds |
|---|---:|---|
| `sales` | 2,912 | One row per car sold (price, discount, channel, payment method) |
| `vehicles` | 3,300 | One row per physical car (VIN, cost, list price, status) |
| `customers` | 2,200 | Individuals (1,954) and companies (246) |
| `service_records` | 3,699 | After-sales visits |
| `financing` | 2,191 | Loan contracts |
| `employees` | 58 | Salespeople and managers |
| `car_models` | 31 | Model catalogue |
| `dealerships` | 12 | Outlets across Indonesia |
| `brands` | 10 | Toyota, Suzuki, Mitsubishi, Hyundai, Honda, Daihatsu, BYD, Nissan, Wuling, Mazda |

**Analysis scope**

| Chapter | Period | Sales analyzed |
|---|---|---:|
| I Company performance | 2026, Jan–Oct (1.2 compares Jan–Oct of each year) | 635 (1.2: 2,518) |
| II Dealerships and sales team | 2026, Jan–Oct | 635 |
| III Customers | All years (repeat buying needs the full history) | 2,912 |
| IV Why 2026 fell | Jan–Oct 2025 vs Jan–Oct 2026 | 1,310 |

## Data model

```mermaid
erDiagram
    dealerships ||--o{ employees : employs
    dealerships ||--o{ vehicles : stocks
    employees ||--o{ employees : manages
    employees ||--o{ sales : sells
    customers ||--o{ sales : buys
    brands ||--o{ car_models : makes
    car_models ||--o{ vehicles : "is model of"
    vehicles ||--o| sales : "sold as"
    sales ||--o| financing : "financed by"
    sales ||--o{ service_records : "serviced in"
```

**Definitions:** revenue = `SUM(sale_price)` (already after discount). Gross profit = `sale_price − cost_price` (before salaries, service and financing costs).

---

## Business questions and results

Each question has its own query in [`sql/02_analysis_queries.sql`](sql/02_analysis_queries.sql), with a QUESTION / SCOPE / FINDING / CAUSE / ACTION note.

### Chapter I: Company performance (General Manager)

| # | Business question | Data analyzed | Answer |
|---|---|---|---|
| 1.1 | How many cars did we sell, and what were revenue and gross profit? | 635 sales | 635 cars, IDR 196.2 bn revenue, IDR 28.3 bn profit, 14.4% margin |
| 1.2 | How did revenue change each year (same months)? | 2,518 sales | Flat since 2023, −1.9% in 2026 (table below) |
| 1.3 | Which 5 brands earn the most revenue? | 635 sales | Toyota, Suzuki, Hyundai, Mitsubishi, Honda: 69% of revenue |
| 1.3b | Which brand has the best margin? | 635 sales | Mazda 15.8% (only 12 cars), BYD 15.7%. Daihatsu is lowest at 11.6% |
| 1.4 | Which months sell the most cars? | 635 sales | May 77, March 75, October 73. September is weakest at 45 |

**1.2 Revenue, Jan–Oct of each year**

| Year | Cars | Revenue (IDR bn) | Change |
|---|---:|---:|---:|
| 2023 | 580 | 171.3 | n/a |
| 2024 | 628 | 188.7 | +10.2% |
| 2025 | 675 | 199.9 | +5.9% |
| 2026 | 635 | 196.2 | −1.9% |

> **Read with care:** early 2023 was a ramp-up (3 cars in January, 18 in February), so the 2023 baseline is too low. Comparing February to October only, growth is +0.9%, +2.9% and −1.1%. The business has been roughly flat since 2023.

**1.3 Top 5 brands, 2026**

| Brand | Cars | Revenue (IDR bn) | Margin |
|---|---:|---:|---:|
| Toyota | 142 | 48.2 | 14.8% |
| Suzuki | 93 | 26.0 | 13.8% |
| Hyundai | 75 | 23.3 | 15.0% |
| Mitsubishi | 61 | 20.2 | 14.4% |
| Honda | 63 | 18.1 | 14.4% |

Revenue rank follows volume, because margins differ by only about one point. September 2026 (45 cars) is unusually low, against about 66 in September of 2024 and 2025.

### Chapter II: Dealerships and sales team (Sales Manager)

| # | Business question | Data analyzed | Answer |
|---|---|---|---|
| 2.1 | Which dealerships earn the most, and does one dominate? | 635 sales, 12 dealerships | No. Top is Bekasi Sentosa Auto at 9.8%, lowest is Surabaya Jaya Auto at 6.9% |
| 2.2 | Who are the top 10 salespeople? | 635 sales, 46 salespeople | Arif Pratama (7.07 bn), Eko Lubis (6.97 bn), Andi Rahayu (6.74 bn). Top 10 hold 31.8% |
| 2.3 | Which channel sells the most, and who gives the biggest discounts? | 635 sales | Showroom sells most. Discounts barely differ (table below) |

**2.3 Sales channels, 2026**

| Channel | Cars | Revenue (IDR bn) | Share | Discount (% of list) |
|---|---:|---:|---:|---:|
| Showroom | 376 | 114.9 | 58.6% | 3.59% |
| Exhibition | 148 | 46.6 | 23.7% | 3.77% |
| Online | 111 | 34.7 | 17.7% | 3.44% |

The discount gap between channels is only 0.33 points, so no channel is leaking margin. Salespeople sold 13.8 cars on average, and the top 10 sold 18–24 each.

### Chapter III: Customers (Marketing)

| # | Business question | Data analyzed | Answer |
|---|---|---|---|
| 3.1 | How many customers are individuals vs companies? | 2,200 customers | 1,954 individuals (88.8%), 246 companies (11.2%) |
| 3.2 | What share of buyers bought more than once? | 1,622 buyers | 863 = **53.2%** |
| 3.3 | How much does each type spend per car? | 2,912 sales | Individuals IDR 301.3M, companies IDR 286.8M |

Of the 2,200 registered customers, 1,622 bought and **578 never did**. These are leads who registered but did not convert.

### Chapter IV: Why did 2026 revenue fall? (General Manager)

| # | Business question | Data analyzed | Answer |
|---|---|---|---|
| 4.1 | Which brands drove the decline? | 1,310 sales | Daihatsu, Mitsubishi and Toyota fell. Hyundai, BYD and Nissan grew |
| 4.2 | Which Daihatsu models fell? | 196 sales | Sigra and Ayla |

**4.1 Jan–Oct 2025 vs 2026**

| Brand | Cars 2025 → 2026 | Revenue change (IDR bn) |
|---|---|---:|
| Daihatsu | 117 → 79 | −5.5 |
| Mitsubishi | 70 → 61 | −3.4 |
| Toyota | 156 → 142 | −2.5 |
| Nissan | 28 → 32 | +2.6 |
| BYD | 29 → 33 | +2.9 |
| Hyundai | 63 → 75 | +3.3 |
| **Total** | **675 → 635** | **−3.7** |

**4.2 Daihatsu by model:** Sigra 61 → 36 cars, Ayla 30 → 19, Terios 26 → 24. Sigra and Ayla explain about IDR 5.1 bn of the 5.5 bn Daihatsu decline.

---

## Recommendations

1. **Review Daihatsu's entry-level Sigra and Ayla** (stock, price against rivals) before reordering. This is the single biggest source of the decline.
2. **Investigate Surabaya Jaya Auto and September 2026.** Both fell sharply against their own history.
3. **Back the growing, higher-margin brands** (Hyundai, BYD) and grow the online channel, the smallest at 17.7%.
4. **Contact the 578 registered customers who never bought,** and keep nurturing repeat buyers, who are over half of all buyers.
5. **Do not pay bonuses on revenue rank alone.** Add targets and tenure first.

> The data shows *where* sales fell, not *why*. Each recommendation is something to investigate, not a proven cause.

## Not yet analyzed (next steps)

`financing` and `service_records` are loaded but not analyzed. Planned: stock age of unsold cars, financing and interest rates by fuel type, and after-sales service.

## Repository structure

```
Car-sales-postgreSQL-analytics/
├── README.md
├── data/                           -- 9 CSV files
└── sql/
    ├── 01_schema_and_load.sql      -- creates the tables (with keys) and loads the CSVs
    └── 02_analysis_queries.sql     -- all queries with business notes
```

## How to run

From the repository root:

```bash
createdb carsales
psql -d carsales -f sql/01_schema_and_load.sql     # expect 2,912 sales, 2,200 customers, 3,300 vehicles
psql -d carsales -f sql/02_analysis_queries.sql
```

**In DBeaver:** create a database named `carsales`, run the `CREATE TABLE` part of `01_schema_and_load.sql`, then import each CSV (right-click the table → Import Data), parents first: brands, dealerships, car_models, employees, customers, vehicles, sales, financing, service_records.

The primary and foreign keys mean loading a table twice fails instead of silently doubling the data.

## Data notes and limitations

- The data is **synthetic**, so results illustrate the method and are not real business facts.
- **2026 covers Jan–Oct only,** so year comparisons use Jan–Oct for every year.
- **Early 2023 is a ramp-up** (3 cars in January, 18 in February), which inflates the apparent 2024 growth.
- **246 corporate customers have no gender or birth date,** which is expected for companies.
- **Some employee names repeat** (for example two "Dian Wijaya"), so queries group by `employee_id`.
- Gross profit ignores salaries, service and financing costs.

## Author

**Muhammad Axel Mulya** · Information Systems student, Universitas Pamulang
[LinkedIn](https://www.linkedin.com/in/muhammadaxelmulya/) · [GitHub](https://github.com/Axel1411)
