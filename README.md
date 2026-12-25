# Loan Default Risk Segmentation and Manual Review Strategy

**SQL (PostgreSQL) + Power BI** | An end-to-end credit risk analytics project

> How can a lending company identify customer segments with a higher risk of loan default, and decide which loan applications should be prioritised for manual review before approval?

![Overview page](images/overview.png)

---

## 1. Business problem

A lender cannot manually review every loan application. The credit team needs to know:

1. **Which customer segment has the highest probability of default?**
2. **Which applications should be sent for manual review before approval?**

This project answers both questions using SQL for analysis and a rule-based risk score, and Power BI for an interactive dashboard that a credit team could use.

## 2. Key findings

| Question | Answer |
|---|---|
| Overall portfolio | 37,342 loans, 535.6M total amount, **11.0%** default rate |
| Riskiest segment | Borrowers with **DTI above 50%** default at about **27%**, roughly **2.5x** the portfolio average. At DTI below 20% the rate is about 8%. |
| Other high-risk groups | Grade G (38.5%), grade F (20.8%), income below 30K (19.6%), unemployed on benefits (20.5%), revolving utilisation above 80% (about 25%), small business loans (16.1%) |
| Income vs DTI | Within a given DTI band, income changes the default rate very little. **DTI is the strongest single driver**, not income. |
| Manual review rule | Send loans with **risk score >= 6** for manual review. This covers **11.7%** of applications, has a **27.4%** default rate inside the flagged group, and catches **29.3%** of all defaults (**2.5x lift**). |

### Backtest of the review rule

| Threshold (score >=) | Applications flagged | Default rate in flagged | Defaults caught |
|---|---|---|---|
| 4 | 23.1% | 21.4% | 45.1% |
| 5 | 16.7% | 24.5% | 37.3% |
| **6** | **11.7%** | **27.4%** | **29.3%** |
| 7 | 8.0% | 31.4% | 22.9% |
| 8 | 5.2% | 34.7% | 16.5% |
| 9 | 2.2% | 37.8% | 7.4% |

The right threshold depends on the credit team's capacity: a lower threshold catches more defaults but creates more review work.

### Stability check across cohorts

| Origination month | Default rate (flagged, score >= 6) | Default rate (rest) |
|---|---|---|
| 2023-01 | 26.7% | 8.4% |
| 2023-03 | 28.7% | 9.6% |

The rule separates risky from safe loans in both cohorts, which suggests it is reasonably stable.

> **Recommendation:** Compute the risk score for every new application. If the score is 6 or higher, route it to the credit team for manual review before approval. Manual review does not mean rejection.

## 3. Tools and skills

- **PostgreSQL**: data cleaning, validation, aggregation, views, `CASE WHEN`, `FILTER`, `generate_series`, `CROSS JOIN`, window functions
- **Power BI**: data modelling, DAX measures, conditional formatting, cross-filtering slicers, themes
- **Analytics**: KPI design, segment analysis, rule-based risk scoring, backtesting, lift and capture-rate analysis

## 4. Dataset

'' contains **37,342 loans** from two origination cohorts (2023-01 and 2023-03).

| Group | Columns |
|---|---|
| Loan | `loan_id`, `origination_month`, `amount`, `term_months`, `purpose`, `grade`, `interest_rate` |
| Borrower | `annual_income`, `employment_type`, `employment_years`, `housing`, `age_band` |
| Credit behaviour | `dti`, `credit_history_years`, `revolving_utilisation`, `inquiries_6m`, `past_delinquencies_2y`, `open_accounts` |
| Outcome | `default_ever`, `default_12m`, `months_to_default`, `loss_given_default` |

The dataset has no location field, so geographic analysis was not possible.

## 5. Approach

1. **Data exploration and validation** in SQL: column checks, nulls, duplicates, value ranges
2. **KPI analysis**: portfolio size, exposure, default rate
3. **Segment analysis**: default rate by grade, purpose, income band, DTI band, utilisation band, employment, housing and age band (small groups excluded with `HAVING COUNT(*) >= 100`)
4. **Combined segments**: DTI band x income band to isolate the real risk driver
5. **Risk score**: a transparent points system, with more points for factors that showed higher default rates
6. **Backtest**: for each threshold, workload (% flagged), precision (default rate in flagged) and recall (defaults caught)
7. **Dashboard**: three Power BI pages that answer the two business questions

### Risk score (0 to 13 points)

| Factor | Points |
|---|---|
| Grade F or G / D or E | 3 / 1 |
| DTI above 0.5 / 0.4 / 0.3 | 3 / 2 / 1 |
| Revolving utilisation above 0.8 / 0.6 | 2 / 1 |
| Past delinquencies 2 or more / 1 | 2 / 1 |
| Employment: unemployed on benefits | 2 |
| Annual income up to 30K / 50K | 2 / 1 |
| 4 or more credit inquiries in 6 months | 1 |

The score uses only information known at application time. Default outcome columns are **not** used in the score, to avoid leakage.

## 6. Dashboard

| Page | Purpose |
|---|---|
| **Overview** | Portfolio size, total amount, average risk score, default rate, loans by grade, purpose, risk tier, month, employment type and loan amount by grade |
| **Segments** | Default rate by DTI band, income band, utilisation, purpose and employment, plus a DTI x income heatmap (answers question 1) |
| **Review** | Flagged loans, default rate in flagged group, defaults caught, lift, default rate by risk score and a manual review queue sorted by risk (answers question 2) |

| Overview | Segments | Review |
|---|---|---|
| ![Overview](images/overview.png) | ![Segments](images/segments.png) | ![Review](images/review.png) |

### Main DAX measures

```dax
Total Loans = COUNTROWS('public loans_bi')
Total Amount = SUM('public loans_bi'[amount])
Defaults = SUM('public loans_bi'[default_ever])
Default Rate % = DIVIDE([Defaults], [Total Loans])
Avg Risk Score = AVERAGE('public loans_bi'[risk_score])
Flagged Loans = CALCULATE([Total Loans], 'public loans_bi'[risk_score] >= 6)
Flagged % of Apps = DIVIDE([Flagged Loans], [Total Loans])
Default Rate in Flagged = DIVIDE(CALCULATE([Defaults], 'public loans_bi'[risk_score] >= 6), [Flagged Loans])
Defaults Captured % = DIVIDE(CALCULATE([Defaults], 'public loans_bi'[risk_score] >= 6), [Defaults])
Lift = DIVIDE([Default Rate in Flagged], [Default Rate %])
## 7. Repository structure

```
loan-default-risk-analysis/
├── README.md
├── data/
│   └── loans_sample.csv
├── sql/
│   └── loan_default_analysis.sql
├── powerbi/
│   └── loan_default_dashboard.pbix
└── images/
    ├── overview.png
    ├── segments.png
    └── review.png
```

## 8. How to reproduce

1. Create a PostgreSQL database and a `loans` table matching the CSV columns (the `CREATE TABLE` statement is at the top of `sql/loan_default_analysis.sql`).
2. Import `data/loans_sample.csv` into the `loans` table (header row on).
3. Run the SQL file. It creates the `loans_scored` view (risk score) and the `loans_bi` view (bands and risk tiers) used by Power BI.
4. Open `powerbi/loan_default_dashboard.pbix` and update the data source (**Transform data > Data source settings**) to your PostgreSQL server and database, then refresh.

### Recommendations for the credit team

1. **Send applications with a risk score of 6 or more to manual review.** This covers 11.7% of applications, the default rate inside the flagged group is 27.4% (against 11.0% overall), and it catches 29.3% of all defaults, a 2.5x lift over reviewing at random.

2. **Choose the threshold by review capacity.** Score 5 or more reviews 16.7% of applications and catches 37.3% of defaults. Score 8 or more reviews only 5.2% and catches 16.5%, with a 34.7% default rate in the flagged group.

3. **Treat DTI above 50% as a priority trigger.** These borrowers default at about 27%, against about 8% for DTI below 20%. This is the strongest single signal in the data. Consider extra checks for this group, such as income verification or a lower approved amount.

4. **Do not judge risk by income alone.** Within the same DTI band, income changed the default rate very little. Look at DTI, utilisation and past delinquencies together.

5. **Use the score for review, not for automatic rejection.** About 73% of flagged loans (3,183 of 4,370) did not default. Rejecting every flagged loan would lower the default rate from 11.0% to about 8.8%, but it would also turn away thousands of good customers. The credit team should approve the good ones and decline only the genuinely risky ones.

6. **Validate before relying on it.** Test the score on new, out-of-time data, run a small pilot, track default rates by cohort every month, and recalibrate the weights when performance drifts.

## 9. Limitations

- The data is a **sample** of two origination months, so cohorts differ in seasoning. `default_ever` can look higher for older cohorts.
- The risk score weights were chosen from the same data they were tested on (in-sample backtest). Before real use it should be validated on out-of-time data and in a pilot.
- Only approved loans are in the data. Rejected applications are missing, so selection bias is possible.
- Grade may already be the lender's own risk rating, which partly explains the score's performance.
- A score of 6 or more means a loan is **more likely** to default, not that it will. Flagging 11.7% of loans also flags many customers who would have repaid, so the right action is manual review, not automatic rejection.
- No location field was available.

## 10. Possible next steps

- Out-of-time validation and a logistic regression benchmark
- Cost-based threshold selection using loss given default and review cost
- A scoring function for new applications and an automated review queue
- Add geography and more cohorts

## 11. Author

**Ritu**
Aspiring Data Analyst

LinkedIn: www.linkedin.com/in/ritu-malviya-1b37a0338 | GitHub: https://github.com/ritumalviya440-sys
