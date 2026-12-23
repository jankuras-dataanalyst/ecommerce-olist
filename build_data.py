"""
E-commerce sales analysis (Olist) - build the data with SQL.

Source: "Brazilian E-Commerce Public Dataset by Olist" on Kaggle (CC BY-NC-SA 4.0).
About 100,000 orders placed in the Olist marketplace in Brazil between 2016 and 2018,
spread over 9 CSV files (orders, items, payments, reviews, customers, products, sellers ...).

This script:
  1. downloads the dataset (a zip with the CSV files) if it is not in data/raw/ yet,
  2. loads 8 of these files into DuckDB (an SQL database that runs inside Python; geolocation is not needed),
  3. runs the SQL files in sql/model/ - they clean the data and build the tables for Power BI,
  4. checks the result (no duplicates, totals add up),
  5. saves the model tables to data/model/ and runs the SQL files in sql/analysis/,
     saving each result to data/analysis/.

Run it with:   python build_data.py
"""

import io
import sys
import zipfile
from pathlib import Path

import duckdb
import requests

DATASET_URL = "https://www.kaggle.com/api/v1/datasets/download/olistbr/brazilian-ecommerce"

FOLDER = Path(__file__).parent
RAW_FOLDER = FOLDER / "data" / "raw"
MODEL_FOLDER = FOLDER / "data" / "model"
ANALYSIS_FOLDER = FOLDER / "data" / "analysis"
SQL_FOLDER = FOLDER / "sql"

# Name of the table in DuckDB -> name of the CSV file
RAW_FILES = {
    "raw_orders": "olist_orders_dataset.csv",
    "raw_order_items": "olist_order_items_dataset.csv",
    "raw_order_payments": "olist_order_payments_dataset.csv",
    "raw_order_reviews": "olist_order_reviews_dataset.csv",
    "raw_customers": "olist_customers_dataset.csv",
    "raw_products": "olist_products_dataset.csv",
    "raw_sellers": "olist_sellers_dataset.csv",
    "raw_category_translation": "product_category_name_translation.csv",
}

# Tables built by sql/model/ that Power BI reads
MODEL_TABLES = ["orders", "order_items", "customers"]


def download_data():
    """Download the zip from Kaggle and unpack the CSV files into data/raw/."""
    RAW_FOLDER.mkdir(parents=True, exist_ok=True)
    missing = []
    for file_name in RAW_FILES.values():
        if not (RAW_FOLDER / file_name).exists():
            missing.append(file_name)
    if not missing:
        print("Raw files already downloaded")
        return

    print("Downloading the dataset from Kaggle ...")
    response = requests.get(DATASET_URL, timeout=300)
    response.raise_for_status()
    archive = zipfile.ZipFile(io.BytesIO(response.content))
    for file_name in RAW_FILES.values():
        archive.extract(file_name, RAW_FOLDER)
    print("  saved", len(RAW_FILES), "files in", RAW_FOLDER)


def load_raw_tables(con):
    """Load every CSV file into its own DuckDB table."""
    for table_name, file_name in RAW_FILES.items():
        path = (RAW_FOLDER / file_name).as_posix()
        con.execute(f"CREATE OR REPLACE TABLE {table_name} AS SELECT * FROM read_csv_auto('{path}')")
        row_count = con.execute(f"SELECT COUNT(*) FROM {table_name}").fetchone()[0]
        print(f"  {table_name:<26} {row_count:>8} rows")


def build_model_tables(con):
    """Run the SQL files in sql/model/ in name order. Each one creates a table."""
    for sql_file in sorted((SQL_FOLDER / "model").glob("*.sql")):
        con.execute(sql_file.read_text(encoding="utf-8"))
        print("  ran", sql_file.name)


def run_analysis_queries(con):
    """Run the SQL files in sql/analysis/ and save each result as a CSV file with the same name."""
    for sql_file in sorted((SQL_FOLDER / "analysis").glob("*.sql")):
        df = con.execute(sql_file.read_text(encoding="utf-8")).df()
        save_csv(df, ANALYSIS_FOLDER / (sql_file.stem + ".csv"))
        print("  ran", sql_file.name, "-", len(df), "rows")


def check_data(con):
    """Simple checks of the model tables. Stops the script if something is wrong."""
    problems = []

    duplicates = con.execute("SELECT COUNT(*) - COUNT(DISTINCT order_id) FROM orders").fetchone()[0]
    if duplicates > 0:
        problems.append(f"{duplicates} duplicate orders")

    duplicates = con.execute("SELECT COUNT(*) - COUNT(DISTINCT customer_id) FROM customers").fetchone()[0]
    if duplicates > 0:
        problems.append(f"{duplicates} duplicate customers")

    # the value of all items must be the same in the orders table and in the order_items table
    totals = con.execute("""
        SELECT
            (SELECT ROUND(SUM(items_value), 2) FROM orders)    AS orders_total,
            (SELECT ROUND(SUM(price), 2)       FROM order_items) AS items_total
    """).fetchone()
    if abs(totals[0] - totals[1]) > 1:
        problems.append(f"item totals do not match: {totals[0]} vs {totals[1]}")

    # every order of the customers table must exist
    customer_orders = con.execute("SELECT SUM(orders_count) FROM customers").fetchone()[0]
    order_count = con.execute("SELECT COUNT(*) FROM orders").fetchone()[0]
    if customer_orders != order_count:
        problems.append(f"customers have {customer_orders} orders, but there are {order_count} orders")

    # information only: orders where the payments do not add up to the items + freight
    different_payment = con.execute("""
        SELECT COUNT(*) FROM orders WHERE ABS(payment_value - order_value) > 1
    """).fetchone()[0]
    print(f"  orders paid more or less than items + freight (vouchers, interest): {different_payment}")

    if problems:
        print("DATA PROBLEMS:")
        for problem in problems:
            print("  -", problem)
        sys.exit(1)
    print("  all checks passed")


def save_csv(df, path):
    path.parent.mkdir(parents=True, exist_ok=True)
    df.to_csv(path, index=False, encoding="utf-8", lineterminator="\n")


def main():
    download_data()

    con = duckdb.connect()  # an in-memory database: nothing is saved between runs

    print("Loading raw files")
    load_raw_tables(con)

    print("Building the model tables (sql/model/)")
    build_model_tables(con)

    print("Checking the data")
    check_data(con)

    print("Saving model tables (data/model/)")
    for table_name in MODEL_TABLES:
        df = con.execute(f"SELECT * FROM {table_name}").df()
        save_csv(df, MODEL_FOLDER / f"{table_name}.csv")
        print(f"  {table_name}.csv - {len(df)} rows")

    print("Running the analysis queries (sql/analysis/)")
    run_analysis_queries(con)

    print("Done")


if __name__ == "__main__":
    main()
