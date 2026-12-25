# Olist Brazilian E-Commerce — SQL Analysis (SQL Server)

A T-SQL analysis of the Olist dataset — 99,441 orders across 8 tables, 2016–2018 —
asking whether late delivery actually costs this marketplace anything.

> **Headline finding:** late delivery wrecks the review but barely touches retention.
> Late orders average **2.27 stars** against **4.29** on time, yet customers whose
> first order was late come back **2.54%** of the time against **3.13%** for on-time.
> Repeat buying is low for everyone. Delivery is a satisfaction problem, not a
> retention lever — and it is concentrated: **Rio is late 31.2%** of the time in the
> November–March peak against **6.6%** outside it.

---

## How "late" is defined

Late means the delivery **date** is after the promised date. Not the timestamp — a
parcel delivered at 9pm on the promised day is on time, because the customer was
promised a day, not an hour.

This matters enough to state up front: measuring on the timestamp instead inflates
the late rate by roughly a fifth. **6,534 of 96,470** delivered orders are late on
the date definition.

## The data

- **Source:** Olist Brazilian E-Commerce Public Dataset (Kaggle) — real, anonymised.
- **Size:** 99,441 orders, 8 relational tables, Sep 2016 – Oct 2018.
- **Loaded into SQL Server** via the SSMS Import Flat File wizard.

Three things needed handling before any analysis:

| Problem | Fix |
|---|---|
| The reviews file has free text with embedded line breaks, which breaks the flat-file import | Loaded a cleaned version keeping score and dates |
| Product weight overflowed the inferred numeric type | Widened the column on import |
| The translation table imported as `column1` / `column2` with the header kept as a data row | `00_setup_olist.sql` renames both columns and deletes the stray row |

A few orders carry two review rows, so the repeat-rate query takes one score per
order (`MAX`) rather than joining reviews straight onto orders — otherwise those
orders get counted twice.

## SQL techniques used

Multi-table **JOINs**, **CTEs**, **window functions** (`ROW_NUMBER` to find each
customer's first order), **CASE** banding, **DATEDIFF** date math, `COUNT(DISTINCT …)`
where a join fans rows out, and `COALESCE` for the category translation fallback.

## Key findings

| # | Question | Finding |
|---|---|---|
| 1 | How big, and growing? | R$ 16.0M revenue; peak Nov 2017 (Black Friday) R$ 1.19M |
| 2 | Is delivery reliable? | Avg 12.5 days to deliver; **6.77%** of delivered orders late |
| 3 | Does late delivery hurt reviews? | On time **4.29★**, late **2.27★**. By band: 13.5 days early 4.29 → 1–3 days late 3.29 → 4+ days late **1.86** |
| 4 | Does it hurt retention? | Barely. Late first order → **2.54%** return; on time → **3.13%** |
| 5 | Do bad reviews predict churn? | No. 1-star first order returns **2.98%**, 5-star **3.24%** |
| 6 | Where is delivery slowest? | Roraima **29.3 days** (41 orders), Amapá **27.2** (67) — tiny volumes |
| 7 | Where are the *late* orders? | Alagoas **21.4%**, Maranhão **17.4%** — different states from the slowest |
| 8 | Is lateness seasonal? | Yes, and regional. Rio **31.2%** in peak vs **6.6%** outside; São Paulo 7.9% vs 3.6% |

Point 6 against point 7 is the one worth noticing: the states with the *longest*
delivery are not the states with the *most late* delivery. Roraima takes 29 days and
is mostly on time, because the estimate already allows for it. Alagoas is late far
more often on a much shorter trip. The promise, not the distance, is what is broken.

## Recommendations

- **Fix Rio's peak, not "delivery" in general.** One state in one season carries
  enough volume to move the national number.
- **Re-set the promise in Alagoas and Maranhão** rather than trying to ship faster —
  those states miss an estimate that is already short.
- **Don't expect delivery fixes to lift repeat purchase.** They won't; the data says
  retention is low across the board and is a separate problem.
- **Protect the 4+ days late tail.** That band averages 1.86 stars and does the most
  damage to the public rating.

## Files

| File | What it is |
|---|---|
| `00_setup_olist.sql` | Run once first — fixes the translation table's columns and header row |
| `olist_analysis.sql` | 17 queries, commented, each with its result recorded underneath |
| `Olist_SQL_Analysis_Report.docx` | Full write-up with method, findings and caveats |

Every figure in this README comes from a query in `olist_analysis.sql` and was
re-checked against the source CSVs.
