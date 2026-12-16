# Tata 1mg SQL Analytics Project

Business analysis of an online pharmacy, lab test and doctor consultation platform, done entirely in **MySQL**. The project answers **13 business questions** using joins, CTEs, window functions and subqueries.

> **Note:** The dataset is **simulated for learning**. It is not real data and is not affiliated with Tata 1mg.

**Author:** Nikhil Tiwari

---

## Tools and skills

- MySQL 8.0+
- Multi-table `JOIN`s, CTEs, subqueries, `NOT EXISTS`
- Window functions: `LAG`, `DENSE_RANK`, `PARTITION BY`
- Conditional aggregation (`CASE WHEN`), date and time functions
- Year-on-year (YoY) and week-on-week (WoW) analysis

---

## Dataset

Period: **1 Jan 2025 to 31 Oct 2026**. Database name: `tata1mg_db`.

| Table | Rows | What it holds |
|---|---|---|
| `cities` | 15 | City, state, region, express availability |
| `customers` | 5,000 | Demographics, signup date, acquisition channel |
| `products` | 116 | Category, brand type, MRP, selling price |
| `orders` | 29,998 | Order time, delivery type, status, payment mode, value |
| `order_items` | 64,736 | Items per order, fulfilment status, generic substitution |
| `lab_tests` | 20 | Test name, category, price |
| `phlebotomists` | 63 | Sample collectors and their city |
| `lab_bookings` | 11,565 | Booking time, collection status, amount |
| `consultations` | 6,000 | Specialty, mode, fee, status |

### Relationships (one-to-many, parent to child)

```
cities ──< customers ──< orders ──< order_items >── products
cities ──< phlebotomists ──< lab_bookings >── lab_tests
customers ──< lab_bookings
customers ──< consultations
```

### Business rules used

- An order's city is the customer's city (`orders` > `customers` > `cities`).
- Revenue = `order_value` of orders with status `Delivered`.
- A lab booking's city is the phlebotomist's city. Lab revenue = `Collected` bookings.

---

## The 13 questions and key findings

| # | Question | Key finding |
|---|---|---|
| 1 | Total orders, delivered orders, revenue and AOV for Oct 2026 | 1,800 orders, 1,658 delivered, Rs.1,897,452 revenue, AOV Rs.1,129.70 |
| 2 | Top 10 cities by orders and their % share | Delhi, Bengaluru and Mumbai = 44.8% of orders; top 10 = 87.35% |
| 3 | % of express orders delivered after 60 minutes, per city | **Pune: 29.3%**, about 4x any other city (6.5% to 8.4%) |
| 4 | Fever & Cold sales, Sep-Oct 2026 vs 2025, by region | +58.5% overall; North +98.5% |
| 5 | Fever-panel bookings per city per week; flag jumps over 50% | Weekly bookings rose from about 27 to 130; Delhi, Jaipur, Lucknow flagged |
| 6 | Out-of-stock Fever & Cold products, orders affected, units lost | Feverol 650, Hydrolyte ORS, Koflin DX in Delhi and Gurugram = 144 of 168 lost units |
| 7 | Top 3 phlebotomists per city by collections (ties included) | Kavya Chopra (Jaipur) leads with 264 collections |
| 8 | Items switched to cheaper generics, % switched, customer savings | Rs.7.78 lakh saved; Diabetes = 35% of it |
| 9 | Pune express: hour with highest average delivery time | Evening (6 to 9 PM) is slowest, about 58 minutes |
| 10 | Acquisition channel with the highest AOV | Corporate, Rs.1,212.61 |
| 11 | Lab tests with the most Missed or Rescheduled collections | Malaria Antigen (16.27%) and Full Body Checkup Basic (16.04%) |
| 12 | Diabetes buyers (3+ orders) with no order in Oct 2026 | 546 customers |
| 13 | Are COD orders cancelled more than UPI or card? | COD 4.62%, Card 4.56%, UPI 4.25%: only slightly higher |

---

## Repository structure

```
.
├── tata1mg_db.sql                      # Creates the database and loads all data
├── Tata_1mg_Sql_Project_MySql.sql      # The 13 analysis queries
├── Tata_1mg_SQL_Project_Report.pptx    # Presentation (SQL code + results)
├── Tata_1mg_SQL_Project_Report.docx    # Detailed written report
└── README.md
```

---

## How to run

1. Install MySQL 8.0 or later.
2. Create the database and load the data:
   ```bash
   mysql -u root -p < tata1mg_db.sql
   ```
3. Open `Tata_1mg_Sql_Project_MySql.sql` in MySQL Workbench (or any client) and run the queries one by one.

The first line of the query file is `use tata1mg_db;`.

---

## Notes on the queries

- **Q4 date range:** use `< '2025-11-01'` instead of `<= '2025-10-31'`. The second form drops orders placed after midnight on 31 October. With the fix, North's YoY growth is +98.46% instead of +101.91%.
- **Q1 AOV:** the query averages all orders (including cancelled and returned). Delivered-only AOV is Rs.1,144.42.
- **Q5:** uses `YEARWEEK(date, 3)` (ISO weeks), so the first and last weeks in the range are partial.
- **Q9:** the single slowest hour (1 AM) has only 4 orders. Add `HAVING COUNT(*) >= 30` to ignore tiny samples.

---

## Recommendations from the analysis

1. **Pune:** add rider capacity for the 6 to 9 PM express window.
2. **Fever season:** pre-stock Feverol 650, ORS and Koflin DX in Delhi NCR from August.
3. **Retention:** send refill reminders to the 546 lapsed diabetes customers.
4. **Lab operations:** add slot-confirmation reminders for Malaria Antigen and Full Body Checkup tests.
5. **Generics:** promote substitution in Diabetes, Digestive and Cardiac.

---

## Connect

- LinkedIn: _add your profile link here_
- GitHub: _add your profile link here_
