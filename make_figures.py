"""Draw the README charts from the CSVs in results/ (run after exporting the queries)."""
import csv
import matplotlib
matplotlib.use("Agg")
import matplotlib.pyplot as plt

with open("results/05_delivery_vs_reviews.csv") as f:
    rows = list(csv.DictReader(f))
labels = [r["delivery"].split(". ", 1)[1] for r in rows]
low = [float(r["low_score_pct"]) for r in rows]

fig, ax = plt.subplots(figsize=(7, 3.6))
bars = ax.bar(labels, low, color=["#4c8c6a"] + ["#c0504d"] * 4)
ax.bar_label(bars, labels=[f"{v:.0f}%" for v in low], padding=3)
ax.set_ylabel("Orders with a 1-2 star review")
ax.set_ylim(0, 100)
ax.set_title("Late delivery and bad reviews (Olist, 96K delivered orders)")
ax.spines[["top", "right"]].set_visible(False)
plt.xticks(fontsize=9)
plt.tight_layout()
plt.savefig("figures/delivery_vs_reviews.png", dpi=150)
print("saved figures/delivery_vs_reviews.png")
