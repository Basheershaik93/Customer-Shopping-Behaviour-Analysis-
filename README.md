## 🔍 Data Profiling: Key Insights

As a first step, I profiled the raw dataset with `ydata-profiling` to understand its structure and quality before any cleaning or analysis.

### Dataset Overview
| Metric | Value |
|---|---|
| Rows (customers) | 3,900 |
| Columns | 18 (5 numeric, 10 categorical, 3 boolean) |
| Missing cells | 37 (0.1%) |
| Duplicate rows | 0 |

### Data Quality
- **Very clean overall.** There are no duplicate rows, and the only missing values are 37 in `Review Rating` (~0.9%). I plan to impute these with the median, grouped by product category.
- **Customer ID is unique.** All 3,900 values are distinct and run 1 to 3,900, so it works as a primary key. It carries no analytical meaning.
- **Redundant labels in `Frequency of Purchases`.** "Fortnightly" and "Bi-Weekly" mean the same thing, as do "Quarterly" and "Every 3 Months". I will standardize these, which reduces 7 categories to 5.
- **`Discount Applied` and `Promo Code Used` are identical.** Both have the same split (57% False / 43% True) and a correlation of 0.999. One of them is redundant and can be dropped.
- **`Item Purchased` is nested inside `Category`.** There are 25 items across 4 categories, with a correlation of 0.997. They are a hierarchy, not independent variables.

### Customer Profile
- **Gender:** 68% Male, 32% Female.
- **Age:** 18 to 70, mean 44, median 44, roughly evenly spread across ages.
- **Subscription:** only 27% of customers are subscribed.
- **Location:** 50 US states, each with 2% to 2.5% of customers, so no single state dominates.

### Purchase Behavior
- **Purchase amount** ranges from $20 to $100, with a mean of about $59.76 and a median of $60. The distribution is nearly flat, not bell-shaped.
- **Category mix:** Clothing 44.5%, Accessories 31.8%, Footwear 15.4%, Outerwear 8.3%.
- **Item popularity is balanced.** The top items (Blouse, Pants, Jewelry) each hold only ~4.4%.
- **Size:** M 45%, L 27%, S 17%, XL 11%.
- **Season is balanced** at ~25% each. Spring is slightly highest (25.6%) and Summer slightly lowest (24.5%).
- **Review rating** ranges from 2.5 to 5.0, with a mean of 3.75 and a median of 3.8. There are no ratings below 2.5.
- **Previous purchases** range from 1 to 50, with a mean of about 25.
- **Shipping** is spread evenly across 6 options (~16% to 17% each), with Free Shipping slightly highest at 17.3%.
- **Payment** is also spread evenly across 6 methods (~16% to 17% each). PayPal is slightly highest at 17.4%.
- **Purchase frequency** is evenly spread across all 7 labels (~14% each).

### Correlation Findings
- Customer ID shows a very high association with Gender (0.96), Discount Applied (0.96) and Subscription Status (0.94). This is an **artifact of how the file is ordered**, not a real relationship. The early rows are all Male, subscribed and discounted, and the late rows are all Female, unsubscribed and not discounted. I'll exclude Customer ID from any correlation or modeling work.
- Gender is moderately associated with Discount/Promo use (0.60) and Subscription Status (0.42). These are worth testing properly in the analysis.
- Age, Purchase Amount, Previous Purchases and Review Rating show almost no correlation with each other.

### Cleaning Plan / Next Steps
1. Impute the 37 missing `Review Rating` values.
2. Standardize the `Frequency of Purchases` labels.
3. Drop one of `Discount Applied` / `Promo Code Used`.
4. Create age groups (e.g., 18–25, 26–35, 36–50, 51–70) for segmentation.
5. Explore revenue by category and season, subscriber vs non-subscriber spend, and the effect of discounts on purchase amount.

## 🧹 Step 2: Data Cleaning & Feature Engineering
| Step | Action | Reason |
|---|---|---|
| Missing values | Filled 37 missing `review_rating` values with the **median of each product category** | Keeps category-level rating patterns and is robust to outliers |
| Duplicates | Checked with `df.duplicated()` | None found |
| Column names | Converted to lowercase snake_case; renamed `purchase_amount_(usd)` to `purchase_amount` | Consistent, SQL-friendly names |
| Age segmentation | Created `age_group` with quartile-based bins (`pd.qcut`) | Enables demographic comparison |
| Purchase frequency | Created `purchase_frequency_days` (Weekly=7, Fortnightly/Bi-Weekly=14, Monthly=30, Quarterly/Every 3 Months=90, Annually=365) | Converts text labels into a numeric field and merges duplicate labels |
| Redundant column | Verified `discount_applied == promo_code_used` for all rows, then dropped `promo_code_used` | Removes duplicate information |
| Database load | Loaded the cleaned data into PostgreSQL table `customer` | Ready for SQL analysis |

**Result:** 3,900 rows × 19 columns, no missing values, no duplicates.

## 📁 Repository Structure

├── Data_Profiling.ipynb # Profiling report generation
├── Data_cleaning.ipynb # Cleaning & feature engineering
├── customer_shopping_behavior.csv
├── customer_shopping_behavior.html # Full profiling report
└── README.md


## 🚀 Next Steps
- [ ] SQL analysis of revenue, customer segments and discount impact
- [ ] Hypothesis testing on key business questions
- [ ] Visualization and final insights

