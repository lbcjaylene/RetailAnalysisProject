# Customer Purchasing Behavior Analysis

## Authors
- Jaylene Khourn
- Matthew Xiong

## Course
CSCI 403 - Database Management

## Project Overview
This project analyzes online retail transactions using
PostgreSQL to identify customer purchasing behavior,
retention patterns, and product associations.

## Dataset
Online Retail II UCI
Records: 1,067,371
Attributes: 8

Source:
https://www.kaggle.com/datasets/mashlyn/online-retail-ii-uci

## Research Questions
1. Do repeat customers spend more per order?
2. What percentage of customers return within
   30, 60, or 90 days?
3. Which products are frequently purchased together?
4. How does monthly purchase revenue change over time?

## Project Outputs
1. Data loading and cleaning
2. Database schema design
3. Complex SQL queries
4. Statistical analysis

## Technologies
- PostgreSQL
- SQL
- Python
- Jupyter Notebook
- GitHub

## Setup

Connect to PostgreSQL and configure the assigned database schema (`group14`). Ensure that `online_retail_II.csv` is located inside the `data` folder.

Run the following SQL scripts in order from the project root:
1. `sql/create_tables.sql`
2. `sql/load_data.sql`
3. `sql/clean_data.sql`
4. `sql/schema.sql`
5. `sql/analysis_queries.sql`
6. `sql/export_results.sql`
7. `sql/statistical_data.sql`

Install the required Python libraries:
`pip install pandas matplotlib scipy jupyter jinja2`
Open `analysis/retail_analysis.ipynb` and run all cells to reproduce the statistical analyses and visualizations.