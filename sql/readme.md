# SQL folder

| File | What it does |
|---|---|
| `01_schema_and_load.sql` | Creates the 9 tables (with primary keys, foreign keys and checks) and loads the CSVs from `Car sales datasets/` |
| `02_analysis_queries.sql` | 13 business questions with findings, causes and actions |

## Run with psql

From the **repository root** (the paths in the script are relative to it):

```bash
createdb carsales
psql -d carsales -f sql/01_schema_and_load.sql
psql -d carsales -f sql/02_analysis_queries.sql
```

## Run in DBeaver

1. Create a new database named `carsales` and connect to it.
2. Open `01_schema_and_load.sql`, select everything **above** the `LOAD` section, and run it with **Alt + X**.
3. Right-click each table → **Import Data** → CSV, and pick the matching file from `Car sales datasets/`. Import in this order: brands, dealerships, car_models, employees, customers, vehicles, sales, financing, service_records.
4. Open `02_analysis_queries.sql` and run each query with **Ctrl + Enter**.

## Check the load

| Table | Rows |
|---|---:|
| brands | 10 |
| dealerships | 12 |
| car_models | 31 |
| employees | 58 |
| customers | 2,200 |
| vehicles | 3,300 |
| sales | 2,912 |
| financing | 2,191 |
| service_records | 3,699 |

## Notes

- The script drops and rebuilds the tables, so it is safe to run again.
- Primary keys make a second load fail instead of silently doubling the data.
- Gender and birth date are empty for corporate customers on purpose.
