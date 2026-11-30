# Olist Brazilian E-Commerce — SQL Analysis (SQL Server)

A SQL analysis of the Olist Brazilian e-commerce dataset (99,441 orders, 2016–2018)
in SQL Server, connecting delivery, revenue and customer behaviour across 8 tables.

> **Headline finding:** late delivery nearly halves the review score.
> On-time orders average **4.29 stars**; late orders crash to **2.57**. With only
> **3% of customers returning**, delivery speed is the clearest lever on both
> satisfaction and repeat custom.

---

## The data

- **Source:** Olist Brazilian E-Commerce Public Dataset (Kaggle) — real, anonymised.
- **Size:** 99,441 orders across 8 relational tables, 2016–2018.
- **Setup:** loaded into SQL Server (SSMS Import Flat File). Handled null dates,
  a numeric overflow on product weight, and a reviews file with free-text/line-break
  issues (loaded a cleaned version keeping score and dates).

## Tools & SQL techniques

SQL Server · T-SQL · SSMS. The queries use:
multi-table **JOINs** (up to 3 tables), **GROUP BY** aggregation, **CASE** expressions
(On time vs Late, One-time vs Repeat), **DATEDIFF** date math, a **subquery** for the
retention analysis, and **CAST / FORMAT** for clean output.

## Key findings

| # | Question | Finding |
|---|---|---|
| 1 | How big / growing? | R$ 16.0M revenue; peak Nov 2017 (Black Friday) R$ 1.19M |
| 2 | Delivery reliable? | Avg **12.5 days** to deliver; **8.1%** arrive late |
| 3 | Does late delivery hurt reviews? | On-time **4.29★** vs late **2.57★** |
| 4 | What sells? | Top revenue: health & beauty, watches, bed/bath |
| 5 | How do people pay? | 74% credit card, 19% boleto |
| 6 | Do customers return? | Only **3%** place a second order |
| 7 | Where is delivery slowest? | São Paulo **8.7 days** vs remote north **26–29 days** |

## Recommendations

- **Fix delivery to protect reviews and retention** — it moves both.
- **Target the slow regions** — the problem is concentrated in the remote north.
- **Set a realistic delivery promise** — 8.1% of orders miss the estimate.
- **Build a repeat-purchase programme** — only 3% come back today.

## Files

- `olist_analysis.sql` — all queries, commented.
- `Olist_SQL_Analysis_Report.docx` — full write-up.
