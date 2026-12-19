"""Build the dashboard using only grouped data in the published HTML."""
import json
from pathlib import Path

import pandas as pd

ROOT = Path(__file__).resolve().parent


def read(name):
    return pd.read_csv(ROOT / "dataset" / (name + ".csv"))


def metrics(rows):
    return dict(orders=rows.order_id.nunique(), buyers=rows.customer_unique_id.nunique(),
                units=len(rows), revenue=int(rows.price.sum()), freight=int(rows.freight_value.sum()))


def build():
    orders = read("olist_orders_dataset").query("order_status == 'delivered'")
    orders = orders.merge(read("olist_customers_dataset"), on="customer_id", validate="1:1")
    orders["month"] = orders.order_purchase_timestamp.str[:7]
    orders["year"] = orders.month.str[:4]
    products = read("olist_products_dataset").merge(
        read("product_category_name_translation"), on="product_category_name",
        how="left", validate="m:1")
    items = read("olist_order_items_dataset")
    assert not items.duplicated(["order_id", "order_item_id"]).any()
    sales = orders.merge(items, on="order_id", validate="1:m").merge(
        products, on="product_id", how="left", validate="m:1")
    sales["category"] = (sales.product_category_name_english.fillna(sales.product_category_name)
                         .fillna("unknown").str.replace("_", " ").str.title())
    for field in ["price", "freight_value"]:
        sales[field] = (sales[field] * 100).round().astype(int)

    payments = orders.merge(read("olist_order_payments_dataset"), on="order_id", validate="1:m")
    payments["method"] = payments.payment_type.str.replace("_", " ").str.title()
    payments["cents"] = (payments.payment_value * 100).round().astype(int)
    assert metrics(sales) == dict(orders=96478, buyers=93358, units=110197,
                                  revenue=1322149811, freight=219827564)
    assert payments.cents.sum() == 1542246177

    data = {"year": sorted(sales.year.unique()), "state": sorted(sales.customer_state.unique())}
    for year in [""] + data["year"]:
        sy = sales[sales.year == year] if year else sales
        py = payments[payments.year == year] if year else payments
        for state in [""] + data["state"]:
            s = sy[sy.customer_state == state] if state else sy
            p = py[py.customer_state == state] if state else py
            data[year + "|" + state] = dict(
                all=metrics(s), cats=s.groupby("category").price.sum().to_dict(),
                states=s.groupby("customer_state").price.sum().to_dict(),
                pay=p.groupby("method").cents.sum().to_dict(),
                months={k: metrics(g) for k, g in s.groupby("month")})
    template = (ROOT / "src/template.html").read_text(encoding="utf8")
    payload = json.dumps(data, separators=(",", ":")).replace("<", r"\u003c")
    (ROOT / "index.html").write_text(template.replace("__DATA__", payload), encoding="utf8")
    print("Verified delivered orders, buyers, units, revenue, freight and payments.")


if __name__ == "__main__":
    build()
