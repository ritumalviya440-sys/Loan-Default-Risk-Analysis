-- Loan Default Risk Analysis
-- Author: Ritu
-- Run order: 1) create table, 2) import CSV, 3) run queries below

SELECT pg_get_viewdef('loans_data', true);
DROP TABLE loans CASCADE;
DROP TABLE IF EXISTS loans;

CREATE TABLE loans (
    loan_id                 VARCHAR(20) PRIMARY KEY,
    origination_month       VARCHAR(7),
    amount                  NUMERIC(12,2),
    term_months             INTEGER,
    purpose                 VARCHAR(50),
    grade                   CHAR(1),
    interest_rate           NUMERIC(6,2),
    annual_income           NUMERIC(15,2),
    employment_type         VARCHAR(30),
    employment_years        NUMERIC(5,1),
    housing                 VARCHAR(20),
    age_band                VARCHAR(10),
    dti                     NUMERIC(6,3),
    credit_history_years    NUMERIC(5,1),
    revolving_utilisation   NUMERIC(6,3),
    inquiries_6m            INTEGER,
    past_delinquencies_2y   INTEGER,
    open_accounts           INTEGER,
    default_ever            INTEGER,
    months_to_default       NUMERIC(5,1),
    loss_given_default      NUMERIC(6,4),
    default_12m             INTEGER
);
select * from loans;

--total loan records
select count(*) from loans;

-- unique loan records
select count(DISTINCT id) from loans;

-- total amount of loan disbursed
select sum(amount) from loans;


--in which month more loans are issued
select origination_month , count(loan_id) 
from loans
group by origination_month ;

-- which age group borrow more loans 
select age_band as age_group, count(loan_id)as no_of_loans
from loans
group by age_band 
order by no_of_loans desc;

-- minimum amount of loan 
select min(amount) from loans;--1000

-- maximum amount of loans 
select max(amount) from loans;--60000

-- Q1: Overall Loan Portfolio Overview
-- Purpose: Measure the size and value of the company's loan portfolio.

SELECT
    COUNT(*) AS total_loans,
    SUM(amount) AS total_amount_lent,
    ROUND(AVG(amount)::NUMERIC, 2) AS average_loan_amount,
    MIN(amount) AS minimum_loan_amount,
    MAX(amount) AS maximum_loan_amount
FROM loans;

-- Q2: Default vs Non-Default Loan Comparison
-- Purpose: Compare the number and value of defaulted
-- and non-defaulted loans.

SELECT
    default_ever,
    COUNT(*) AS total_loans,
    SUM(amount) AS total_loan_amount,
    ROUND(AVG(amount)::NUMERIC, 2) AS average_loan_amount
FROM loans
GROUP BY default_ever
ORDER BY default_ever;

-- Q3: Overall Historical Default Rate
-- Purpose: Calculate the percentage of loans that have defaulted.

SELECT
    COUNT(*) AS total_loans,

    SUM(CASE
        WHEN default_ever = 1 THEN 1
        ELSE 0
    END) AS defaulted_loans,

    ROUND(
        (
            100.0 * SUM(CASE
                WHEN default_ever = 1 THEN 1
                ELSE 0
            END) / COUNT(*)
        )::NUMERIC,
        2
    ) AS default_rate_pct
FROM loans;

-- Q4: Defaulted Loan Amount Analysis
-- Purpose: Measure the loan amount associated with
-- borrowers who have defaulted.

SELECT
    SUM(amount) AS total_defaulted_loan_amount,
    ROUND(AVG(amount)::NUMERIC, 2) AS average_defaulted_loan_amount,
    MIN(amount) AS minimum_defaulted_loan,
    MAX(amount) AS maximum_defaulted_loan
FROM loans
WHERE default_ever = 1;

-- Q5: Defaulted Amount Percentage
-- Purpose: Measure what percentage of the total loan amount
-- is associated with defaulted loans.

SELECT
    SUM(amount) AS total_lending_amount,

    SUM(CASE
        WHEN default_ever = 1 THEN amount
        ELSE 0
    END) AS defaulted_loan_amount,
    ROUND(
        (
            100.0 * SUM(CASE
                WHEN default_ever = 1 THEN amount
                ELSE 0
            END) / NULLIF(SUM(amount), 0)
        )::NUMERIC,
        2
    ) AS defaulted_amount_pct
FROM loans;

-- Q6: Interest Rate Overview
-- Purpose: Understand the interest rate range
-- and average interest rate across all loans.

SELECT
    ROUND(AVG(interest_rate)::NUMERIC, 2) AS avg_int_rate,
    MIN(interest_rate) AS min_int_rate,
    MAX(interest_rate) AS max_int_rate
FROM loans;

-- Q7: Early Default Rate (Within 12 Months)
-- Purpose: Measure the percentage of loans that defaulted
-- within the first 12 months.

SELECT
    COUNT(*) AS total_loans,

    SUM(CASE
        WHEN default_12m = 1 THEN 1
        ELSE 0
    END) AS early_defaults,
    ROUND(
        (
            100.0 * SUM(CASE
                WHEN default_12m = 1 THEN 1
                ELSE 0
            END) / COUNT(*)
        )::NUMERIC,
        2
    ) AS early_default_rate_pct
FROM loans;

-- Q1: Default rate by income bracket
-- Business question: Which income groups have the highest default rate?

SELECT
    CASE
        WHEN annual_income < 30000 THEN 'below 30k'
        WHEN annual_income < 50000 THEN '30k-50k'
        WHEN annual_income < 80000 THEN '50k-80'
		WHEN annual_income < 100000 THEN '80k-100k'
     ELSE '100k+'
    END AS income_groups,

    COUNT(*) AS total_loans,

    SUM(CASE
        WHEN default_ever = 1 THEN 1
        ELSE 0
    END) AS defaulted_loans,

    ROUND(
        (100.0 * SUM(CASE
            WHEN default_ever = 1 THEN 1
            ELSE 0
        END) / COUNT(*))::NUMERIC,
        2
    ) AS default_rate_pct

FROM loans
GROUP BY income_groups
ORDER BY default_rate_pct DESC;

select *

-- Q2: Default rate by DTI bracket
-- Business question: Do borrowers with higher DTI have a higher default rate?

SELECT
    CASE
        WHEN dti < 0.1 THEN 'Below 10'
        WHEN dti < 0.2 THEN '10 - 20'
        WHEN dti < 0.3 THEN '20 - 30'
        WHEN dti < 0.4 THEN '30 - 40'
        ELSE '40+'
    END AS dti_bracket,

    COUNT(*) AS total_loans,

    SUM(CASE
        WHEN default_ever = 1 THEN 1
        ELSE 0
    END) AS defaulted_loans,

    ROUND(
        (100.0 * SUM(CASE
            WHEN default_ever = 1 THEN 1
            ELSE 0
        END) / COUNT(*))::NUMERIC,
        2
    ) AS default_rate_pct

FROM loans
GROUP BY dti_bracket
ORDER BY default_rate_pct DESC;

-- Q3: Default rate by employment experience
-- Business question: How does employment length relate to loan defaults?
select 
	CASE
	WHEN employment_years < 1 THEN 'less than 1 years'
	WHEN employment_years < 3 THEN '1 to 3 years'
	WHEN employment_years < 5 THEN '3 to 5 years'
	When employment_years < 8 THEN '5 to 8 years'
	ELSE '8+ years'
	END AS employment_bracket,
    count(*) as total_loans,
	
	SUM(CASE
	WHEN default_ever = 1 THEN 1
	ELSE 0 END) AS defalt_loans, 
	
	 ROUND(
        (100.0 * SUM(CASE
            WHEN default_ever = 1 THEN 1
            ELSE 0
        END) / COUNT(*))::NUMERIC,
        2
    ) AS default_rate_pct
FROM loans
GROUP BY employment_bracket
ORDER BY default_rate_pct DESC;

-- Q4: Default rate by credit history length
-- Business question: Does shorter credit history relate to higher default risk?

SELECT
    CASE
        WHEN credit_history_years < 2 THEN '0 - 2 years'
        WHEN credit_history_years < 5 THEN '2 - 5 years'
        WHEN credit_history_years < 10 THEN '5 - 10 years'
        ELSE '10+ years'
    END AS credit_history_bracket,

    COUNT(*) AS total_loans,

    SUM(CASE
        WHEN default_ever = 1 THEN 1
        ELSE 0
    END) AS defaulted_loans,

    ROUND(
        (100.0 * SUM(CASE
            WHEN default_ever = 1 THEN 1
            ELSE 0
        END) / COUNT(*))::NUMERIC,
        2
    ) AS default_rate_pct

FROM loans
GROUP BY credit_history_bracket
ORDER BY default_rate_pct DESC;
	
select * from loans 
-- Q5: Default rate by loan purpose
-- Business question: Which loan purposes have higher default rates?

SELECT
    purpose,
    COUNT(*) AS total_loans,

    SUM(CASE
        WHEN default_ever = 1 THEN 1
        ELSE 0
    END) AS defaulted_loans,

    ROUND(
        (100.0 * SUM(CASE
            WHEN default_ever = 1 THEN 1
            ELSE 0
        END) / COUNT(*))::NUMERIC,
        2
    ) AS default_rate_pct

FROM loans
GROUP BY purpose
ORDER BY default_rate_pct DESC;

-- Q6: Default rate by loan term
-- Business question: Do longer-term loans have higher default rates?

SELECT
    term_months,
    COUNT(*) AS total_loans,

    SUM(CASE
        WHEN default_ever = 1 THEN 1
        ELSE 0
    END) AS defaulted_loans,

    ROUND(
        (100.0 * SUM(CASE
            WHEN default_ever = 1 THEN 1
            ELSE 0
        END) / COUNT(*))::NUMERIC,
        2
    ) AS default_rate_pct

FROM loans
GROUP BY term_months
ORDER BY term_months;

-- Q7: Default rate by loan amount bracket
-- Business question: Which loan sizes are associated with higher defaults?

SELECT
    CASE
        WHEN amount < 5000 THEN 'Below 5K'
        WHEN amount < 15000 THEN '5K - 15K'
        WHEN amount < 30000 THEN '15K - 30K'
        WHEN amount < 45000 THEN '30K - 45K'
        ELSE '45K+'
    END AS loan_amount_bracket,

    COUNT(*) AS total_loans,

    SUM(CASE
        WHEN default_ever = 1 THEN 1
        ELSE 0
    END) AS defaulted_loans,

    ROUND(
        (100.0 * SUM(CASE
            WHEN default_ever = 1 THEN 1
            ELSE 0
        END) / COUNT(*))::NUMERIC,
        2
    ) AS default_rate_pct

FROM loans
GROUP BY loan_amount_bracket
ORDER BY default_rate_pct DESC;

-- Q8: Default rate by interest rate bracket
-- Business question: How does default rate vary with interest rates?

SELECT
    CASE
        WHEN interest_rate < 10 THEN 'Below 10%'
        WHEN interest_rate < 15 THEN '10% - 15%'
        WHEN interest_rate < 20 THEN '15% - 20%'
        ELSE '20%+'
    END AS interest_rate_bracket,

    COUNT(*) AS total_loans,

    SUM(CASE
        WHEN default_ever = 1 THEN 1
        ELSE 0
    END) AS defaulted_loans,

    ROUND(
        (100.0 * SUM(CASE
            WHEN default_ever = 1 THEN 1
            ELSE 0
        END) / COUNT(*))::NUMERIC,
        2
    ) AS default_rate_pct

FROM loans
GROUP BY interest_rate_bracket
ORDER BY default_rate_pct DESC;

-- Q9: Default rate by loan grade
-- Business question: Which grades have higher observed default rates?

SELECT
	grade,
    COUNT(*) AS total_loans,

    SUM(CASE
        WHEN default_ever = 1 THEN 1
        ELSE 0
    END) AS defaulted_loans,

    ROUND(
        (100.0 * SUM(CASE
            WHEN default_ever = 1 THEN 1
            ELSE 0
        END) / COUNT(*))::NUMERIC,
        2
    ) AS default_rate_pct
FROM loans
GROUP BY grade
ORDER BY default_rate_pct DESC;


-- Q10: Default rate by past delinquencies
-- Business question: Do borrowers with previous late payments
-- have higher default rates?

SELECT
    past_delinquencies_2y,
    COUNT(*) AS total_loans,

    SUM(CASE
        WHEN default_ever = 1 THEN 1
        ELSE 0
    END) AS defaulted_loans,

    ROUND(
        (100.0 * SUM(CASE
            WHEN default_ever = 1 THEN 1
            ELSE 0
        END) / COUNT(*))::NUMERIC,
        2
    ) AS default_rate_pct

FROM loans
GROUP BY past_delinquencies_2y
ORDER BY past_delinquencies_2y;

-- Q11: Default rate by recent credit inquiries
-- Business question: Are more recent credit inquiries associated
-- with higher default rates?

SELECT
    inquiries_6m,
    COUNT(*) AS total_loans,

    SUM(CASE
        WHEN default_ever = 1 THEN 1
        ELSE 0
    END) AS defaulted_loans,

    ROUND(
        (100.0 * SUM(CASE
            WHEN default_ever = 1 THEN 1
            ELSE 0
        END) / COUNT(*))::NUMERIC,
        2
    ) AS default_rate_pct

FROM loans
GROUP BY inquiries_6m
ORDER BY inquiries_6m;

-- Q12: Credit history and income combined analysis
-- Business question: Within income groups, how does credit
-- history length relate to default rate?

SELECT
    CASE
        WHEN annual_income < 30000 THEN 'Below 30K'
        WHEN annual_income < 50000 THEN '30K - 50K'
        WHEN annual_income < 75000 THEN '50K - 75K'
        WHEN annual_income < 100000 THEN '75K - 100K'
        ELSE '100K+'
    END AS income_bracket,

    CASE
        WHEN credit_history_years < 2 THEN '0 - 2 years'
        WHEN credit_history_years < 5 THEN '2 - 5 years'
        WHEN credit_history_years < 10 THEN '5 - 10 years'
        ELSE '10+ years'
    END AS credit_history_bracket,

    COUNT(*) AS total_loans,

    SUM(CASE
        WHEN default_ever = 1 THEN 1
        ELSE 0
    END) AS defaulted_loans,

    ROUND(
        (100.0 * SUM(CASE
            WHEN default_ever = 1 THEN 1
            ELSE 0
        END) / COUNT(*))::NUMERIC,
        2
    ) AS default_rate_pct

FROM loans
GROUP BY income_bracket, credit_history_bracket
ORDER BY income_bracket, default_rate_pct DESC;

-- Q13: Early vs later defaults
-- Business question: How many loans defaulted within the first
-- 12 months and how many defaulted after 12 months?

SELECT
    CASE
        WHEN default_ever = 0 THEN 'No default'
        WHEN default_12m = 1 THEN 'Default within 12 months'
        WHEN default_ever = 1 AND default_12m = 0 THEN 'Default after 12 months'
        ELSE 'Unknown'
    END AS default_timing_category,

    COUNT(*) AS total_loans,

    SUM(amount) AS total_loan_amount

FROM loans
GROUP BY default_timing_category
ORDER BY total_loans DESC;

-- Q14: Average time to default
-- Business question: On average, after how many months
-- do borrowers default?

SELECT
    COUNT(*) AS defaulted_loans_with_timing,
    ROUND(AVG(months_to_default)::NUMERIC, 2) AS average_months_to_default,
    MIN(months_to_default) AS minimum_months_to_default,
    MAX(months_to_default) AS maximum_months_to_default

FROM loans
WHERE default_ever = 1
  AND months_to_default IS NOT NULL;

-- Q15: Loss Given Default by loan grade
-- Business question: Which grades show higher average LGD?

SELECT
    grade,
    COUNT(*) AS defaulted_loans,

    ROUND(AVG(loss_given_default)::NUMERIC, 2) AS average_lgd,
    MIN(loss_given_default) AS minimum_lgd,
    MAX(loss_given_default) AS maximum_lgd

FROM loans
WHERE default_ever = 1
  AND loss_given_default IS NOT NULL
GROUP BY grade
ORDER BY average_lgd DESC;

-- Q16: Monthly loan origination trend
-- Business question: How does the number and value of loans
-- change month by month?

SELECT
    origination_month,
    COUNT(*) AS total_loans,
    SUM(amount) AS total_amount_lent,
    ROUND(AVG(amount)::NUMERIC, 2) AS average_loan_amount

FROM loans
GROUP BY origination_month
ORDER BY origination_month;

-- Q17: Default rate by origination month
-- Business question: Which origination cohorts have higher
-- observed default rates?

SELECT
    origination_month,
    COUNT(*) AS total_loans,

    SUM(CASE
        WHEN default_ever = 1 THEN 1
        ELSE 0
    END) AS defaulted_loans,

    ROUND(
        (100.0 * SUM(CASE
            WHEN default_ever = 1 THEN 1
            ELSE 0
        END) / COUNT(*))::NUMERIC,
        2
    ) AS default_rate_pct

FROM loans
GROUP BY origination_month
ORDER BY default_rate_pct DESC;

-- Q18: Loan amount contribution by purpose
-- Business question: Which loan purposes account for the
-- largest share of the total loan portfolio?
SELECT
    purpose,
    COUNT(*) AS total_loans,
    SUM(amount) AS total_loan_amount,

    ROUND(
        (100.0 * SUM(amount) / NULLIF(SUM(SUM(amount)) OVER (), 0))::NUMERIC,
        2
    ) AS amount_share_pct
FROM loans
GROUP BY purpose
ORDER BY total_loan_amount DESC;

sele

-- Q19: Multiple risk indicators analysis
-- Business question: How do borrowers with multiple risk indicators
-- compare in terms of historical default rates?

WITH borrower_risk AS (
    SELECT
        loan_id,
        default_ever,

        (
            CASE WHEN dti >= 0.3 THEN 1 ELSE 0 END
          + CASE WHEN past_delinquencies_2y >= 2 THEN 1 ELSE 0 END
          + CASE WHEN inquiries_6m >= 4 THEN 1 ELSE 0 END
          + CASE WHEN credit_history_years < 2 THEN 1 ELSE 0 END
          + CASE WHEN employment_years < 1 THEN 1 ELSE 0 END
		   + CASE WHEN grade = G THEN 1 ELSE 0 END
        ) AS risk_indicator_count

    FROM loans
)

SELECT
    risk_indicator_count,
    COUNT(*) AS total_loans,

    SUM(CASE
        WHEN default_ever = 1 THEN 1
        ELSE 0
    END) AS defaulted_loans,

    ROUND(
        (100.0 * SUM(CASE
            WHEN default_ever = 1 THEN 1
            ELSE 0
        END) / COUNT(*))::NUMERIC,
        2
    ) AS default_rate_pct
FROM borrower_risk
GROUP BY risk_indicator_count
ORDER BY risk_indicator_count;

-- Q20: Loans flagged for manual review
-- Business question: Which loans have 2 or more risk indicators?
-- These flags are exploratory, not an actual credit approval decision.

WITH borrower_risk AS (
    SELECT
        loan_id,
        amount,
        annual_income,
        dti,
        employment_years,
        credit_history_years,
        past_delinquencies_2y,
        inquiries_6m,
        default_ever,

        (
            CASE WHEN dti >= 0.3 THEN 1 ELSE 0 END
          + CASE WHEN past_delinquencies_2y >= 2 THEN 1 ELSE 0 END
          + CASE WHEN inquiries_6m >= 4 THEN 1 ELSE 0 END
          + CASE WHEN credit_history_years < 2 THEN 1 ELSE 0 END
          + CASE WHEN employment_years < 1 THEN 1 ELSE 0 END
        ) AS risk_indicator_count

    FROM loans
)

SELECT
    *,
    'Manual Review' AS review_status

FROM borrower_risk
WHERE risk_indicator_count >= 2
ORDER BY risk_indicator_count DESC, amount DESC;

-- Q21: Rule-based risk segmentation
-- Business question: How many loans fall into each risk category?

WITH borrower_risk AS (
    SELECT
        loan_id,
        amount,
        default_ever,

        (
            CASE WHEN dti >= 0.3 THEN 1 ELSE 0 END
          + CASE WHEN past_delinquencies_2y >= 2 THEN 1 ELSE 0 END
          + CASE WHEN inquiries_6m >= 4 THEN 1 ELSE 0 END
          + CASE WHEN credit_history_years < 2 THEN 1 ELSE 0 END
          + CASE WHEN employment_years < 1 THEN 1 ELSE 0 END
        ) AS risk_indicator_count

    FROM loans
),

risk_categories AS (
    SELECT
        *,
        CASE
            WHEN risk_indicator_count <= 1 THEN 'Low Risk'
            WHEN risk_indicator_count = 2 THEN 'Medium Risk'
            ELSE 'High Risk'
        END AS risk_category

    FROM borrower_risk
)

SELECT
    risk_category,
    COUNT(*) AS total_loans,
    SUM(amount) AS total_loan_amount,

    SUM(CASE
        WHEN default_ever = 1 THEN 1
        ELSE 0
    END) AS defaulted_loans,

    ROUND(
        (100.0 * SUM(CASE
            WHEN default_ever = 1 THEN 1
            ELSE 0
        END) / COUNT(*))::NUMERIC,
        2
    ) AS default_rate_pct

FROM risk_categories
GROUP BY risk_category
ORDER BY
    CASE risk_category
        WHEN 'Low Risk' THEN 1
        WHEN 'Medium Risk' THEN 2
        WHEN 'High Risk' THEN 3
    END;

-- Q22: High-risk loan exposure analysis
-- Business question: How much loan exposure and defaulted loan
-- amount is associated with each risk category?

WITH borrower_risk AS (
    SELECT
        loan_id,
        amount,
        default_ever,

        (
            CASE WHEN dti >= 0.3 THEN 1 ELSE 0 END
          + CASE WHEN past_delinquencies_2y >= 2 THEN 1 ELSE 0 END
          + CASE WHEN inquiries_6m >= 4 THEN 1 ELSE 0 END
          + CASE WHEN credit_history_years < 2 THEN 1 ELSE 0 END
          + CASE WHEN employment_years < 1 THEN 1 ELSE 0 END
        ) AS risk_indicator_count

    FROM loans
),

risk_categories AS (
    SELECT
        *,
        CASE
            WHEN risk_indicator_count <= 1 THEN 'Low Risk'
            WHEN risk_indicator_count = 2 THEN 'Medium Risk'
            ELSE 'High Risk'
        END AS risk_category

    FROM borrower_risk
)

SELECT
    risk_category,
    COUNT(*) AS total_loans,
    SUM(amount) AS total_loan_exposure,

    SUM(CASE
        WHEN default_ever = 1 THEN amount
        ELSE 0
    END) AS defaulted_loan_amount,

    ROUND(
        (
            100.0 * SUM(CASE
                WHEN default_ever = 1 THEN amount
                ELSE 0
            END) / NULLIF(SUM(amount), 0)
        )::NUMERIC,
        2
    ) AS defaulted_amount_pct

FROM risk_categories
GROUP BY risk_category
ORDER BY defaulted_loan_amount DESC;

SELECT
    loan_id,

    -- 1. Individual risk indicators
    CASE WHEN dti >= 0.3 THEN 1 ELSE 0 END AS dti_risk,
    CASE WHEN past_delinquencies_2y >= 2 THEN 1 ELSE 0 END AS delinquency_risk,
    CASE WHEN inquiries_6m >= 4 THEN 1 ELSE 0 END AS inquiry_risk,
    CASE WHEN credit_history_years < 2 THEN 1 ELSE 0 END AS credit_history_risk,
    CASE WHEN employment_years < 1 THEN 1 ELSE 0 END AS employment_risk,

    -- 2. Total risk score
    (
        CASE WHEN dti >= 0.3 THEN 1 ELSE 0 END +
        CASE WHEN past_delinquencies_2y >= 2 THEN 1 ELSE 0 END +
        CASE WHEN inquiries_6m >= 4 THEN 1 ELSE 0 END +
        CASE WHEN credit_history_years< 2 THEN 1 ELSE 0 END +
        CASE WHEN employment_years < 1 THEN 1 ELSE 0 END
    ) AS total_risk_score,

    -- 3. Manual review decision
    CASE
        WHEN (
            CASE WHEN dti >= 0.3 THEN 1 ELSE 0 END +
            CASE WHEN past_delinquencies_2y >= 2 THEN 1 ELSE 0 END +
            CASE WHEN inquiries_6m >= 4 THEN 1 ELSE 0 END +
            CASE WHEN credit_history_years < 2 THEN 1 ELSE 0 END +
            CASE WHEN employment_years < 1 THEN 1 ELSE 0 END
        ) >= 2
        THEN 'Manual Review'
        ELSE 'Normal Review'
    END AS review_status

FROM loans;

--Evaluate our Manual Review Rule

SELECT
    review_status,
    default_ever,
    COUNT(*) AS total_loans

FROM
(
    SELECT
        loan_id,
        default_ever,

        CASE
            WHEN (
                CASE WHEN dti >= 0.3 THEN 1 ELSE 0 END +
                CASE WHEN past_delinquencies_2y >= 2 THEN 1 ELSE 0 END +
                CASE WHEN inquiries_6m >= 4 THEN 1 ELSE 0 END +
                CASE WHEN credit_history_years < 2 THEN 1 ELSE 0 END +
                CASE WHEN employment_years < 1 THEN 1 ELSE 0 END
            ) >= 2
            THEN 'Manual Review'
            ELSE 'Normal Review'
        END AS review_status

    FROM loans
) AS risk_analysis

GROUP BY
    review_status,
    default_ever

ORDER BY
    review_status,
    default_ever;


---- 
WITH risk_scores AS (
    SELECT
        loan_id,
        amount,
        default_ever,

        CASE WHEN dti >= 0.3 THEN 1 ELSE 0 END +
        CASE WHEN past_delinquencies_2y >= 2 THEN 1 ELSE 0 END +
        CASE WHEN inquiries_6m >= 4 THEN 1 ELSE 0 END +
        CASE WHEN credit_history_years < 2 THEN 1 ELSE 0 END +
        CASE WHEN employment_years < 1 THEN 1 ELSE 0 END
        AS risk_score

    FROM loans
)

SELECT
    risk_score,
    COUNT(*) AS total_loans,

    COUNT(*) FILTER (
        WHERE default_ever = 1
    ) AS defaulted_loans,

    ROUND(
        (
            100.0 * COUNT(*) FILTER (
                WHERE default_ever = 1
            ) / COUNT(*)
        )::NUMERIC,
        2
    ) AS default_rate,

    ROUND(
        (
            100.0 * COUNT(*) / SUM(COUNT(*)) OVER ()
        )::NUMERIC,
        2
    ) AS portfolio_percentage

FROM risk_scores
GROUP BY risk_score
ORDER BY risk_score;

--Individual indicator analysis

SELECT
    'High DTI (>=30)' AS risk_indicator,

    COUNT(*) FILTER (WHERE dti >= 0.3) AS flagged_loans,

    COUNT(*) FILTER (
        WHERE dti >= 0.3 AND default_ever = 1
    ) AS defaults,

    ROUND(
        (
            100.0 * COUNT(*) FILTER (
                WHERE dti >= 0.3 AND default_ever = 1
            )
            / NULLIF(COUNT(*) FILTER (WHERE dti >= 0.3), 0)
        )::NUMERIC, 2
    ) AS default_rate

FROM loans

UNION ALL

SELECT
    'Past Delinquencies (>=2)',
    COUNT(*) FILTER (WHERE past_delinquencies_2y >= 2),
    COUNT(*) FILTER (
        WHERE past_delinquencies_2y >= 2 AND default_ever = 1
    ),
    ROUND(
        (
            100.0 * COUNT(*) FILTER (
                WHERE past_delinquencies_2y >= 2 AND default_ever = 1
            )
            / NULLIF(COUNT(*) FILTER (WHERE past_delinquencies_2y >= 2), 0)
        )::NUMERIC, 2
    )
FROM loans

UNION ALL

SELECT
    'Recent Inquiries (>=4)',
    COUNT(*) FILTER (WHERE inquiries_6m >= 4),
    COUNT(*) FILTER (
        WHERE inquiries_6m >= 4 AND default_ever = 1
    ),
    ROUND(
        (
            100.0 * COUNT(*) FILTER (
                WHERE inquiries_6m >= 4 AND default_ever = 1
            )
            / NULLIF(COUNT(*) FILTER (WHERE inquiries_6m >= 4), 0)
        )::NUMERIC, 2
    )
FROM loans

UNION ALL

SELECT
    'Short Credit History (<2 years)',
    COUNT(*) FILTER (WHERE credit_history_years < 2),
    COUNT(*) FILTER (
        WHERE credit_history_years < 2 AND default_ever = 1
    ),
    ROUND(
        (
            100.0 * COUNT(*) FILTER (
                WHERE credit_history_years < 2 AND default_ever = 1
            )
            / NULLIF(COUNT(*) FILTER (WHERE credit_history_years < 2), 0)
        )::NUMERIC, 2
    )
FROM loans

UNION ALL

SELECT
    'Short Employment (<1 year)',
    COUNT(*) FILTER (WHERE employment_years < 1),
    COUNT(*) FILTER (
        WHERE employment_years < 1 AND default_ever = 1
    ),
    ROUND(
        (
            100.0 * COUNT(*) FILTER (
                WHERE employment_years < 1 AND default_ever = 1
            )
            / NULLIF(COUNT(*) FILTER (WHERE employment_years < 1), 0)
        )::NUMERIC, 2
    )
FROM loans;

SELECT
    MIN(dti) AS minimum_dti,
    MAX(dti) AS maximum_dti,
    AVG(dti) AS average_dti,
    COUNT(*) FILTER (WHERE dti >= 0.30) AS loans_above_30_percent
FROM loans;

--What is the historical default rate when borrowers have High DTI,
--Past Delinquencies, both, or neither?"

SELECT
    CASE
        WHEN dti >= 0.30
             AND past_delinquencies_2y >= 2
            THEN 'Both Indicators'

        WHEN dti >= 0.30
            THEN 'High DTI Only'

        WHEN past_delinquencies_2y >= 2
            THEN 'Past Delinquencies Only'

        ELSE 'Neither Indicator'
    END AS risk_group,

    COUNT(*) AS total_loans,

    COUNT(*) FILTER (
        WHERE default_ever = 1
    ) AS defaulted_loans,

    ROUND(
        (
            100.0 * COUNT(*) FILTER (
                WHERE default_ever = 1
            ) / COUNT(*)
        )::NUMERIC,
        2
    ) AS default_rate

FROM loans

GROUP BY risk_group

ORDER BY default_rate DESC;

--final screening
WITH screening AS (
    SELECT
        loan_id,
        default_ever,

        CASE
            WHEN dti >= 0.30
                 AND past_delinquencies_2y >= 2
                THEN 'Priority Manual Review'

            WHEN dti >= 0.30
                 OR past_delinquencies_2y >= 2
                THEN 'Additional Verification'

            ELSE 'Standard Assessment'
        END AS recommended_action

    FROM loans
)

SELECT
    recommended_action,
    COUNT(*) AS total_loans,

    COUNT(*) FILTER (
        WHERE default_ever = 1
    ) AS historical_defaults,

    ROUND(
        (
            100.0 * COUNT(*) FILTER (
                WHERE default_ever = 1
            ) / COUNT(*)
        )::NUMERIC,
        2
    ) AS default_rate

FROM screening
GROUP BY recommended_action
ORDER BY
    CASE recommended_action
        WHEN 'Priority Manual Review' THEN 1
        WHEN 'Additional Verification' THEN 2
        ELSE 3
    END;

-- screening framework

WITH loan_screening AS (
    SELECT
        loan_id,
        amount,
        default_ever,

        CASE
            WHEN dti >= 0.30
                 AND past_delinquencies_2y >= 2
                THEN 'Priority Manual Review'

            WHEN dti >= 0.30
                 OR past_delinquencies_2y >= 2
                THEN 'Additional Verification'

            ELSE 'Standard Assessment'
        END AS recommended_action

    FROM loans
)

SELECT
    recommended_action,

    COUNT(*) AS total_applications,

    COUNT(*) FILTER (
        WHERE default_ever = 1
    ) AS historical_defaults,

    ROUND(
        (
            100.0 * COUNT(*) FILTER (
                WHERE default_ever = 1
            ) / COUNT(*)
        )::NUMERIC,
        2
    ) AS historical_default_rate,

    ROUND(
        SUM(amount)::NUMERIC,
        2
    ) AS total_loan_amount

FROM loan_screening

GROUP BY recommended_action

ORDER BY
    CASE recommended_action
        WHEN 'Priority Manual Review' THEN 1
        WHEN 'Additional Verification' THEN 2
        ELSE 3
    END;

SELECT grade, COUNT(*) AS total_loans,
       ROUND(100.0 * SUM(default_12m) / COUNT(*), 2) AS default_percent
FROM loans
GROUP BY grade
order by default_percent desc;

--Risk score view
CREATE OR REPLACE VIEW loans_scored AS
SELECT *,
  CASE WHEN grade IN ('F','G') THEN 3 WHEN grade IN ('D','E') THEN 1 ELSE 0 END
+ CASE WHEN dti > 0.5 THEN 3 WHEN dti > 0.4 THEN 2 WHEN dti > 0.3 THEN 1 ELSE 0 END
+ CASE WHEN revolving_utilisation > 0.8 THEN 2 WHEN revolving_utilisation > 0.6 THEN 1 ELSE 0 END
+ CASE WHEN past_delinquencies_2y >= 2 THEN 2 WHEN past_delinquencies_2y = 1 THEN 1 ELSE 0 END
+ CASE WHEN employment_type = 'unemployed_benefits' THEN 2 ELSE 0 END
+ CASE WHEN annual_income <= 30000 THEN 2 WHEN annual_income <= 50000 THEN 1 ELSE 0 END
+ CASE WHEN inquiries_6m >= 4 THEN 1 ELSE 0 END
  AS risk_score
FROM loans;


select * from loans_scored;

--Bands view (loans_bi)
CREATE OR REPLACE VIEW loans_bi AS
SELECT s.*,
  CASE WHEN annual_income < 30000  THEN '1. Below 30K'
       WHEN annual_income < 50000  THEN '2. 30K-50K'
       WHEN annual_income < 75000  THEN '3. 50K-75K'
       WHEN annual_income < 100000 THEN '4. 75K-100K'
       ELSE '5. 100K+' END AS income_band,
  CASE WHEN dti < 0.1 THEN '1. Below 10%'
       WHEN dti < 0.2 THEN '2. 10-20%'
       WHEN dti < 0.3 THEN '3. 20-30%'
       WHEN dti < 0.4 THEN '4. 30-40%'
       WHEN dti < 0.5 THEN '5. 40-50%'
       ELSE '6. 50%+' END AS dti_band,
  CASE WHEN revolving_utilisation < 0.3 THEN '1. Low (<30%)'
       WHEN revolving_utilisation < 0.6 THEN '2. Medium (30-60%)'
       WHEN revolving_utilisation < 0.8 THEN '3. High (60-80%)'
       ELSE '4. Very High (80%+)' END AS utilisation_band,
  CASE WHEN risk_score <= 3 THEN '1. Low'
       WHEN risk_score <= 6 THEN '2. Medium'
       ELSE '3. High' END AS risk_tier
FROM loans_scored s;

select * from loans_bi;

-- Combined segment 
-- default rate by dti and income_bracket
SELECT dti_band, income_band,
       COUNT(*) AS loans,
       ROUND(100.0 * AVG(default_ever), 2) AS default_rate_pct
FROM loans_bi
GROUP BY dti_band, income_band
HAVING COUNT(*) >= 100
ORDER BY default_rate_pct DESC;

-- default rate by purpose and grade 
SELECT purpose, grade,
       COUNT(*) AS total_loans,
       COUNT(*) FILTER (WHERE default_ever = 1) AS default_loans,
	   ROUND(100.0 * SUM(default_ever) / COUNT(*), 2) AS default_rate_pct
FROM loans
GROUP BY purpose, grade
order by default_rate_pct desc ;

---backtest
SELECT t.threshold,
  ROUND(100.0 * COUNT(*) FILTER (WHERE s.risk_score >= t.threshold) / COUNT(*), 1) AS pct_of_applications,
  ROUND(100.0 * COUNT(*) FILTER (WHERE s.risk_score >= t.threshold AND s.default_ever = 1)
        / NULLIF(COUNT(*) FILTER (WHERE s.risk_score >= t.threshold), 0), 1) AS default_rate_in_flagged,
  ROUND(100.0 * COUNT(*) FILTER (WHERE s.risk_score >= t.threshold AND s.default_ever = 1)
        / COUNT(*) FILTER (WHERE s.default_ever = 1), 1) AS defaults_captured_pct
FROM loans_scored s
CROSS JOIN generate_series(4, 9) AS t(threshold)
GROUP BY t.threshold
ORDER BY t.threshold;

--testing of this rule
SELECT origination_month,
       COUNT(*) AS loans,
       ROUND(100.0 * AVG(default_ever), 1) AS overall_rate,
       ROUND(100.0 * COUNT(*) FILTER (WHERE risk_score >= 6) / COUNT(*), 1) AS pct_flagged,
       ROUND(100.0 * AVG(default_ever) FILTER (WHERE risk_score >= 6), 1) AS flagged_default_rate,
       ROUND(100.0 * AVG(default_ever) FILTER (WHERE risk_score < 6), 1) AS rest_default_rate,
       ROUND(100.0 * SUM(default_ever) FILTER (WHERE risk_score >= 6) / SUM(default_ever), 1) AS defaults_captured
FROM loans_scored
GROUP BY origination_month
ORDER BY origination_month;

select curr