# E-commerce Sales Analysis (Olist)

SQL analysis and a Power BI dashboard of **97,905 orders** from Olist, a Brazilian online marketplace (January 2017 – August 2018).

**Tools:** SQL (DuckDB), Python (only to run the SQL files and save the results), Power BI (DAX, Power Query)

![Overview](images/powerbi_overview.png)

## Questions and answers

| Question | Answer |
|---|---|
| How big is the business? | **15.7 million BRL** of revenue from 97,905 orders and 94,703 customers; the average order is **160 BRL** |
| When do people buy? | Sales grew quickly during 2017. **Black Friday (November 2017)** was the best month: 7,421 orders and **+53% revenue** compared with October |
| Which products bring the money? | **18 of 74 categories make 80% of revenue** (Pareto). The top three are health & beauty (9.3%), watches & gifts (8.9%) and bed, bath & table (7.7%) |
| Do a few sellers make most of the sales? | Yes. **The top 10% of sellers make 67% of revenue** and the top 20% make 83% |
| Does late delivery hurt the review? | Very much. Orders delivered on time get **4.29 / 5** on average. Orders 8+ days late get **1.70 / 5**, and 79% of their reviews have 1 or 2 stars |
| Where is delivery worst? | Most sellers are in São Paulo: delivery there takes **8.7 days** on average, compared with 20–30 days in the far north (for example Roraima 29.9 days). Rio de Janeiro has **12% late orders**, while São Paulo has 4.5% |
| Do customers come back? | Almost never. **Only 3.0% of customers ordered more than once**, and they bring 5.7% of revenue. In any month after the first order, less than 1% of a cohort orders again |

## Data

[Brazilian E-Commerce Public Dataset by Olist](https://www.kaggle.com/datasets/olistbr/brazilian-ecommerce) on Kaggle (licence CC BY-NC-SA 4.0).
It has 9 CSV files that are joined by ids: orders, order items, payments, reviews, customers, products, sellers,
geolocation and a table that translates the category names from Portuguese to English.
The project uses 8 of them (geolocation is not needed).

## How it works

```
Kaggle zip ──> build_data.py ──> DuckDB ──> sql/model/*.sql    ──> data/model/*.csv    ──> Power BI
                                        └─> sql/analysis/*.sql ──> data/analysis/*.csv
```

1. **`build_data.py`** downloads the data, loads the 8 CSV files into DuckDB (an SQL database that runs inside Python)
   and runs the SQL files in name order. It also checks the result: there are no duplicate orders or customers, and the totals of
   the orders table and the items table are equal.
2. **`sql/model/`** cleans the data and builds 3 tables for Power BI:
   - `01_orders.sql` creates one row per order with its value, payment, delivery time, delay and review.
     It uses CTEs, `ROW_NUMBER()` and `CASE`;
   - `02_order_items.sql` creates one row per product sold, with the category in English and the seller's state;
   - `03_customers.sql` creates one row per real customer, with their first order month (cohort), number of orders and total spent.
3. **`sql/analysis/`** has the analysis queries. Each result is saved as a CSV file:

| Query | What it shows | SQL used |
|---|---|---|
| `01_monthly_sales.sql` | orders, revenue and average order value per month, change vs the previous month, running total | `LAG`, `SUM() OVER` |
| `02_category_pareto.sql` | revenue share and cumulative share of every category | `RANK`, cumulative window sum |
| `03_delivery_vs_reviews.sql` | average review and % of bad reviews by delivery delay | `CASE`, `SUM(COUNT(*)) OVER ()` |
| `04_state_performance.sql` | orders, freight share, delivery time and late % by state | aggregation, window share |
| `05_cohort_retention.sql` | % of each monthly cohort that ordered again 1, 2, 3 ... months later | CTEs, `DATE_DIFF`, self-join |
| `06_repeat_customers.sql` | share of repeat customers, days to the second order | `LEAD`, subqueries, `MEDIAN` |
| `07_seller_concentration.sql` | revenue of the top 10%, 20% ... of sellers | `NTILE(10)` |

4. **`powerbi/`** holds the Power BI report (PBIP format, so it can be versioned in Git). Power BI reads the CSV files in `data/`
   straight from GitHub. It has 4 pages, 22 DAX measures and a star schema: Orders, Order Items, Customers and a Date table.

### Data cleaning decisions

- **Only January 2017 – August 2018.** The months before and after have almost no orders (16 in September 2018, and 15 of them were canceled),
  which would make the monthly trend look like a collapse.
- **Canceled and unavailable orders are not sales**, so they are left out. In total 1,536 of 99,441 orders were removed by the rules.
- **The real customer is `customer_unique_id`.** The column `customer_id` gets a new value with every order (99,441 ids for
  96,096 people). Using it would show 0% repeat customers.
- **Some orders have two reviews** (99,224 reviews for 98,673 orders). Only the newest one is kept, so those orders are not counted twice.
- **Categories:** 610 products have no category, so they are called "unknown". Two categories are missing from the translation file,
  so they are translated by hand in SQL.
- **Payments vs items:** for 242 orders the payments differ from items + freight by more than 1 BRL, because of vouchers and
  instalment interest. Revenue is calculated from items + freight.
- **"Late"** means delivered after the date promised to the customer when they bought.

## Dashboard

| | |
|---|---|
| ![](images/powerbi_products.png) | ![](images/powerbi_delivery.png) |
| ![](images/powerbi_customers.png) | |

## Run it yourself

```bash
python -m venv .venv
.venv\Scripts\activate          # Windows  (Linux/macOS: source .venv/bin/activate)
pip install -r requirements.txt
python build_data.py            # downloads about 45 MB, runs the SQL, writes data/model and data/analysis
```

Then open `powerbi/E-commerce Sales Dashboard.pbip` in Power BI Desktop and press Refresh.

## Files

```
build_data.py              download + run the SQL + checks
sql/model/                 cleaning: the 3 tables for Power BI
sql/analysis/              7 analysis queries
data/model/                orders.csv, order_items.csv, customers.csv
data/analysis/             the results of the analysis queries
powerbi/                   the Power BI report (PBIP)
images/                    screenshots of the report
```

## License

Code (Python, SQL and the Power BI project): [MIT License](LICENSE), © 2026 Jan Kuraś. The MIT License does not cover the data.

Data in `data/` is derived from the [Brazilian E-Commerce Public Dataset by Olist](https://www.kaggle.com/datasets/olistbr/brazilian-ecommerce), licensed under [CC BY-NC-SA 4.0](https://creativecommons.org/licenses/by-nc-sa/4.0/). The derived tables in `data/model` and `data/analysis` are shared under the same licence: non-commercial use only, with attribution to Olist, and on the same terms.

This is portfolio work, not financial or investment advice. It is not connected with or endorsed by Olist or Kaggle.
