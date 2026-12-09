# E-commerce Profitability Analysis

**"We're selling a lot. Are we actually making money on it?"**

A business analysis of an online retailer's sales, built in SQL (BigQuery). It looks at three places where e-commerce profit can quietly leak: **how deep the business discounts**, **what it sells**, and **who it sells to**.

> Learning project on a synthetic Kaggle dataset, documented step by step (see the [learning log](docs/learning_log.md)). The focus is the business reasoning: defining the metrics, checking the data, and connecting findings to decisions.

---

## Business questions and key findings

| Question | Key finding | Recommendation |
|---|---|---|
| **Q1. At what discount level does extra sales volume stop making up for the lower margin?** | No discount earns as much profit per purchase as full price. Above **40%**, profit per purchase is ~90% lower; above **50%**, every purchase loses money. | Keep discounts below 40%. |
| **Q2. Which categories and brands generate high revenue but little profit?** | The four largest categories bring in **57% of revenue but 49% of profit**, because of **high product cost, not discounts**. 13 brands clearly underperform their own category. | Negotiate supplier costs in the big four first, then review the flagged brands. |
| **Q3. Have loyal customers become dependent on discounts?** | No more than anyone else: every loyalty tier behaves the same. But **99% of all sales are discounted**, and deep discounts cluster in November–December sales. | Treat it as a business-wide pricing issue: test reducing always-on discounts, cap sale discounts at 40%, reward loyal customers with non-price benefits. |

**Read more:** [Project overview](docs/project_overview.md) (all findings and how they connect) · [Q1 analysis](docs/q1_discount_analysis.md) · [Q2 analysis](docs/q2_revenue_vs_profit_analysis.md) · [Q3 analysis](docs/q3_loyalty_discount_analysis.md)

---

## Dashboard

**[Open the interactive dashboard (Looker Studio)](https://datastudio.google.com/reporting/f4f61bf1-706e-4469-97fe-6ebd9c2d65ab)**: one page per question.

| Q1: Discounts vs profit | Q2: Categories and brands | Q3: Loyalty and discounts |
|---|---|---|
| ![Q1 dashboard page](outputs/dashboard/q1_discounts.png) | ![Q2 dashboard page](outputs/dashboard/q2_categories_brands.png) | ![Q3 dashboard page](outputs/dashboard/q3_loyalty.png) |

The dashboard reads from small summary tables ([`outputs/dashboard_data/`](outputs/dashboard_data/), created by [`sql/dashboard_01_data_exports.sql`](sql/dashboard_01_data_exports.sql)), loaded into Google Sheets, so it keeps working even when the BigQuery sandbox tables expire.

---

## Approach

**Business question → metric → data → method → finding → interpretation → limitation → action**

- **Profit metric:** contribution margin = gross sales − discount − product cost − shipping. The dataset's own `profit` column was not used, because it counts tax as profit.
- **Data checks before analysis:** row counts after upload, join checks (no lost or duplicated rows), and testing columns before trusting them. Several provided columns turned out to be unreliable (see [data issues](docs/project_overview.md#data-issues-found-and-how-they-were-handled)).
- **Completed orders only:** cancelled, returned and pending orders are excluded.
- **Fair comparisons:** discount bands are compared with full price, brands with their own category, and loyalty tiers with each other.
- **Every threshold is defined and justified** (e.g. "heavy discount" = 40%+, "high-tier" = 7+ orders), and tested for sensitivity where it matters.
- **Limitations stated openly:** synthetic data, contribution margin ≠ net profit, and association rather than cause and effect.

## Tools

- **BigQuery (SQL):** data loading, checks and all analysis (joins, CASE WHEN, CTEs, window functions)
- **Google Sheets:** first data exploration and spot checks
- **Looker Studio:** dashboard (one page per question), built on summary tables stored in Google Sheets
- **Git / GitHub:** version control, built in public

---

## Repository structure

```
├── README.md
├── docs/
│   ├── project_overview.md               ← summary of all three questions
│   ├── q1_discount_analysis.md           ← Q1: method, results, limitations
│   ├── q2_revenue_vs_profit_analysis.md  ← Q2
│   ├── q3_loyalty_discount_analysis.md   ← Q3
│   ├── analysis_checklist.md             ← reusable checklist built during the project
│   └── learning_log.md                   ← what I did, learned and got wrong in each phase
├── outputs/
│   ├── dashboard/                        ← screenshots of the three dashboard pages
│   └── dashboard_data/                   ← summary CSV files used by the dashboard
└── sql/
    ├── setup_01_row_count_checks.sql     ← upload checks
    ├── q1_01 … q1_05                     ← Q1: discount bands and profitability
    ├── q2_01 … q2_03                     ← Q2: categories and brands
    ├── q3_01 … q3_03                     ← Q3: loyalty tiers and discount behaviour
    └── dashboard_01_data_exports.sql     ← summary tables for the dashboard
```

Each SQL file starts with its **purpose, method and outcome**, and ends with its **results** as comments, so it can be read on GitHub without running it.

---

## Data

Synthetic dataset from Kaggle: [E-commerce Sales and Customer Analytics](https://www.kaggle.com/datasets/datascikhan/e-commerce-sales-and-customer-analytics) (2021–2025, ~138,000 orders, ~398,000 order lines, 1,175 products, 25,000 customers).
The raw data is not included in this repository. Download it from the link above.

**To reproduce:** upload the four CSV files to BigQuery as tables named `order_items`, `sales_customer_analytics` (the 150k orders file), `product_catalog` and `customer_master`, then run the SQL files in order. Replace `analytics-reboot.ecommerce` with your own project and dataset name.
