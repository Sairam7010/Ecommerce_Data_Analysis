# Olist E-commerce Data Analysis

**Sairam R** · Python · Pandas · PostgreSQL · JavaScript

Explore revenue, orders, customer demand and payment mix across Brazil. The interactive dashboard covers delivered purchases from September 2016 through August 2018. Download the project and open **index.html** in a browser. No server, database connection or installation is needed to explore the dashboard.

![Olist sales dashboard with six KPIs, revenue trend, top categories, customer states and payment mix](docs/dashboard.png)

## What drove sales?

- **November 2017** led the period with R$ 987,765.37 in merchandise revenue, up 52.37% from October.
- **São Paulo** contributed 38.33% of sales. São Paulo, Rio de Janeiro and Minas Gerais together contributed 63.38%.
- **Health & Beauty** led category revenue at R$ 1,233,131.72. Bed Bath Table sold more units, illustrating why volume and sales rankings differ.
- Among reviewed orders with delivery dates, **82.77%** of early orders and **26.74%** of late orders scored at least four out of five on average. This association warrants investigating delivery delays alongside product and seller quality.

## Reconciliation

| Delivered order metric | Full period |
|---|---:|
| Merchandise revenue | R$ 13,221,498.11 |
| Orders | 96,478 |
| Unique buyers | 93,358 |
| Units sold | 110,197 |
| Average order value | R$ 137.04 |
| Freight | R$ 2,198,275.64 |

Select **Year** and **State** to update all six cards and four charts. Try 2017 and SP to reproduce R$ 2,136,258.96 in revenue. Hover over the line for monthly details, or export the selection with **Monthly CSV**. The first and last years have partial coverage.

Prices and freight are summed in cents. Order and buyer counts use distinct order IDs and unique customer IDs within the selected period. Buyers can appear in multiple months. Payment mix uses transaction amounts, including split payments. Transactions are aggregated separately from order items to avoid inflating either total.

## Reproduce the analysis

1. Download the [Brazilian E-Commerce Public Dataset by Olist](https://www.kaggle.com/datasets/olistbr/brazilian-ecommerce) and extract its nine original CSVs directly into a local folder named `dataset` at the repository root.
2. From the project root, run these PowerShell commands with Python 3.12.

```powershell
py -m venv .venv
.\.venv\Scripts\python.exe -m pip install -r requirements.txt
.\.venv\Scripts\python.exe build.py
Start-Process .\index.html
```

The build checks the supplied snapshot against the headline totals. Only aggregates are embedded in the HTML. Run `python tests/check.py` to check the published dashboard without the raw files.

### Optional PostgreSQL analysis

Open [the cleaning notebook](python/01_data_cleaning.ipynb) in Jupyter with the working directory set to the python folder. For database export, install SQLAlchemy, psycopg2-binary and ipykernel in the same environment. The final cell defaults to local-only processing. Enable EXPORT_POSTGRES only for a new olist_analysis schema in an existing database. It prompts for the password and never replaces existing tables.

Run [business queries](sql/business_analysis.sql) and [advanced analysis](sql/advanced.sql) in pgAdmin. Both scripts use olist_analysis first and public as a fallback. The separate payment summary in the first script covers all statuses. The advanced analysis and dashboard use delivered orders.

## Data credit

Source data by Olist, [CC BY-NC-SA 4.0](https://creativecommons.org/licenses/by-nc-sa/4.0/). The derived data is filtered, translated and aggregated for this educational project and shared under the same terms. Raw datasets and database credentials are excluded.
