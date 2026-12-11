/*
===============================================================================
Load Script: Bronze -> Silver (olist_order_reviews_dataset)
===============================================================================
Purpose: Loads order reviews from bronze into silver.
Transformations:
    - review_comment_title / message: trimmed; empty text set to NULL.
    - review_creation_date: stored as DATE (source has no time part).
    - review_answer_timestamp: DATETIME2(0) by the Silver table.
Source:  bronze.olist_order_reviews_dataset
Note:    Truncates silver first, so rerunning does not duplicate rows.
===============================================================================
*/
TRUNCATE TABLE silver.olist_order_reviews_dataset;   
INSERT INTO silver.olist_order_reviews_dataset
(
	review_id,
	order_id,
	review_score,
	review_comment_title,
	review_comment_message,
	review_creation_date,
	review_answer_timestamp
)
SELECT 
  review_id,
  order_id,
  review_score,
  NULLIF(TRIM(review_comment_title), '')   AS review_comment_title,    --Trim and empty strings change to NULL
  NULLIF(TRIM(review_comment_message), '') AS review_comment_message,  --Trim and empty strings change to NULL
  CAST(review_creation_date AS DATE) AS review_creation_date,
  review_answer_timestamp
FROM bronze.olist_order_reviews_dataset
