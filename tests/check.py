"""Check the static report without any external dependencies."""
import json
from pathlib import Path

html = (Path(__file__).resolve().parents[1] / "index.html").read_text(encoding="utf8")
data = json.JSONDecoder().raw_decode(html.split("const data=", 1)[1])[0]
assert data["|"]["all"] == dict(orders=96478, buyers=93358, units=110197,
                                revenue=1322149811, freight=219827564)
assert sum(data["|"]["pay"].values()) == 1542246177
assert data["2017|SP"]["all"]["revenue"] == 213625896
for year in [""] + data["year"]:
    for state in [""] + data["state"]:
        row = data[year + "|" + state]
        for group in ("cats", "states"):
            assert sum(row[group].values()) == row["all"]["revenue"]
        for metric in ("orders", "units", "revenue", "freight"):
            assert sum(m[metric] for m in row["months"].values()) == row["all"][metric]
print("All dashboard selections reconcile.")
