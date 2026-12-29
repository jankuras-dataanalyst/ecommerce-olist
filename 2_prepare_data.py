# STEP 2: run the SQL files and save every result as a CSV file for Power BI.
# DuckDB runs SQL directly on CSV files, so no database server is needed.

import duckdb
import pandas as pd

# The order is important: the next tables are made from the earlier ones
tables = ["orders", "order_items", "customers", "seller_groups", "cohort_retention"]

for table in tables:
    with open(f"sql/{table}.sql", encoding="utf-8") as file:
        query = file.read()
    result = duckdb.sql(query).df()  # run the SQL, the result is a pandas table
    result.to_csv(f"data/clean/{table}.csv", index=False)
    print(table, "-", len(result), "rows")

# Check: a wrong JOIN can repeat rows, so the tables are compared with each other
orders = pd.read_csv("data/clean/orders.csv")
items = pd.read_csv("data/clean/order_items.csv")
customers = pd.read_csv("data/clean/customers.csv")

assert orders["order_id"].is_unique, "Some orders are repeated"
assert customers["customer_id"].is_unique, "Some customers are repeated"
assert customers["orders_count"].sum() == len(orders), "The number of orders is different in two tables"
assert abs(orders["items_value"].sum() - items["price"].sum()) < 1, "The value of the products is different in two tables"
print("All checks passed")
