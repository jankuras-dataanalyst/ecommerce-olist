# Olist: sales, delivery and customers of a Brazilian online marketplace

What sells best, does late delivery hurt the reviews, and do customers come back?
This project joins and cleans the raw files of Olist with SQL and shows the answers in a Power BI report.

**[Open the Power BI report](https://app.powerbi.com/view?r=eyJrIjoiZDI1MDQ4MjYtYTdjNi00NDQ5LWJlMDQtMTc1ODcyNzEzMTE0IiwidCI6IjA1YzZhY2MwLWY5MzktNDg0OC1hMzA5LTgyZjkyOWQ0MzQyMSJ9)** ·
**[Project page](https://jankuras-dataanalyst.github.io/portfolio/projects/ecommerce-olist.html)**

**Tools:** SQL (DuckDB), Power BI, Python (pandas, matplotlib, seaborn)

![First page of the Power BI report](images/powerbi_overview.png)

## What the data shows

97,905 orders from January 2017 to August 2018, worth 15.7 million BRL (Brazilian reals).
All queries and charts are in [3_analysis.ipynb](3_analysis.ipynb).

- **Late delivery ruins the review:** orders delivered on time get 4.29 stars on average, orders that came more than a week late get 1.70. Late orders are 6.6% of all reviewed orders, but they have 29.6% of all bad reviews.
- **Delivery is slow far from São Paulo,** where most of the sellers are: 8.7 days in São Paulo, 26–30 days in the far north. In Rio de Janeiro 12.1% of the orders come late, in São Paulo 4.5%.
- **Customers almost never come back:** only 3.0% of them ordered more than once.
- **A few sellers and categories make most of the revenue:** the top 10% of the sellers make 67.4% of it, and 18 of the 74 categories make 80%.
- **The best month was November 2017,** the month of Black Friday: 53% more revenue than in October.

## How it works

| Step | File | What it does |
|---|---|---|
| 1 | [1_download_data.py](1_download_data.py) | downloads the data from Kaggle and unpacks the CSV files into `data/raw` |
| 2 | [2_prepare_data.py](2_prepare_data.py) | runs the five SQL files, saves every result as a CSV file in `data/clean` and checks the totals |
| 3 | [3_analysis.ipynb](3_analysis.ipynb) | answers seven business questions with SQL queries and simple charts |
| 4 | [E-commerce Sales Dashboard.pbix](E-commerce%20Sales%20Dashboard.pbix) | the Power BI report, it reads the tables from `data/clean` on GitHub |

There is no database server. DuckDB is a Python library that runs SQL directly on CSV files.
The data is historical, so it does not need updates.

## The SQL files

Every file makes one table in `data/clean` with the same name.

| File | One row is | What the SQL does |
|---|---|---|
| [orders.sql](sql/orders.sql) | one order | adds up the products of each order, picks the main payment and the newest review (`ROW_NUMBER`), calculates the delay |
| [order_items.sql](sql/order_items.sql) | one product sold | joins the products, the sellers and the English names of the categories |
| [customers.sql](sql/customers.sql) | one customer | month of the first order, number of orders, money spent (`GROUP BY`) |
| [seller_groups.sql](sql/seller_groups.sql) | 10% of the sellers | divides the sellers into ten equal groups, from the biggest to the smallest (`NTILE`) |
| [cohort_retention.sql](sql/cohort_retention.sql) | one group of customers in one month | counts how many of them ordered again 1–12 months after the first order |

## What I had to watch out for

- **A JOIN can repeat rows.** One order can have several products and several payments. Joined directly, every product meets every payment and the revenue is 4.6% too high. So I add up the products first and keep one payment type per order.
- **The customer id changes with every order.** The real person is `customer_unique_id`. With `customer_id` it would look as if nobody ever came back.
- **Some orders have two reviews.** I keep only the newest one.
- **727 orders have no review.** They are neither good nor bad, so I leave them out when I calculate the % of bad reviews.
- **Some orders are not sales.** I left out the canceled and unavailable orders, and the months before January 2017 and after August 2018, which have almost no orders. 1,536 of 99,441 orders were removed.
- **"Late" means after the date promised to the customer.** Revenue is the price of the products plus the delivery.

## Other pages of the report

![Products and sellers](images/powerbi_products.png)

![Delivery and reviews](images/powerbi_delivery.png)

![Customers](images/powerbi_customers.png)

## Run it on your computer

```
pip install -r requirements.txt
python 1_download_data.py
python 2_prepare_data.py
```

Then open `3_analysis.ipynb` in VS Code or Jupyter.

## Author and licence

Jan Kuraś, Data Analyst. The code is available under the [MIT licence](LICENSE).

The data comes from the [Brazilian E-Commerce Public Dataset by Olist](https://www.kaggle.com/datasets/olistbr/brazilian-ecommerce) on Kaggle
and has its own licence, [CC BY-NC-SA 4.0](https://creativecommons.org/licenses/by-nc-sa/4.0/). The tables in `data/clean` are made from it, so the same licence applies to them:
non-commercial use only, with attribution to Olist and on the same terms.
This is a portfolio project. It is not connected with Olist or Kaggle.
