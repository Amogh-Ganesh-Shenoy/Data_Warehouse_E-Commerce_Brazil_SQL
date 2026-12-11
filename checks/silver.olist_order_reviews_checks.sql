/*
===============================================================================
Quality Checks: silver.olist_order_reviews_dataset
===============================================================================
Purpose: Checks Silver reviews after the load: duplicate/null keys,
         32-char hex ids, review_score values, comment blanks/spaces,
         date ranges and order, and orphan reviews.
Expected: comment checks return 0 rows (load trims and sets '' to NULL).
Note:    The orphan check needs silver.olist_orders_dataset loaded first;
         until then it flags every review.
Usage:   Run after the Silver reviews load. Most checks expect 0 rows.
===============================================================================
*/
-- Check: review_id, order_id 
-- Duplicate key: expect 0 rows
SELECT 
  review_id, 
  order_id, 
  COUNT(*) AS cnt
FROM  silver.olist_order_reviews_dataset
GROUP BY review_id, order_id
HAVING COUNT(*) > 1;

-- Check: review_id, order_id
-- Nulls, wrong length, non-hex: expect 0 rows
SELECT 
	review_id,
	order_id
FROM  silver.olist_order_reviews_dataset
WHERE review_id IS NULL OR order_id IS NULL
   OR LEN(review_id) != 32 OR LEN(order_id) != 32
   OR review_id LIKE '%[^0-9a-f]%'
   OR order_id  LIKE '%[^0-9a-f]%';

-- Check: review_score
-- Every value and its count: expect only 1 to 5
SELECT
	review_score,
	COUNT(*) AS cnt
FROM  silver.olist_order_reviews_dataset
GROUP BY review_score
ORDER BY review_score;

-- Check: review_comment_title, review_comment_message
-- Empty strings or extra spaces 
SELECT 
	review_comment_title, 
	review_comment_message
FROM  silver.olist_order_reviews_dataset
WHERE review_comment_title = '' OR review_comment_message = ''
   OR LEN(review_comment_title)   != LEN(TRIM(review_comment_title))
   OR LEN(review_comment_message) != LEN(TRIM(review_comment_message));

-- Check: review_creation_date, review_answer_timestamp
-- Nulls, outside 2016-2020, or answer before creation: expect 0 rows
SELECT *
FROM  silver.olist_order_reviews_dataset
WHERE review_creation_date IS NULL OR review_answer_timestamp IS NULL
   OR review_creation_date < '2016-01-01'
   OR review_creation_date > '2020-12-31'
   OR review_answer_timestamp < review_creation_date;

-- Check: links to other tables
-- Reviews whose order does not exist in orders: expect 0 rows
SELECT 
	r.order_id
FROM  silver.olist_order_reviews_dataset AS r
LEFT JOIN  silver.olist_orders_dataset AS o
ON r.order_id = o.order_id
WHERE o.order_id IS NULL;

