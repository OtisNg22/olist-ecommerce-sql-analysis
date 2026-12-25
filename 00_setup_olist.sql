--Run this file once, before olist_analysis.sql.
--The import wizard named the translation table's columns column1 / column2
--and kept the header row as data.  This fixes both.

DELETE FROM category_name_translation
WHERE column2 = 'product_category_name_english';    -- the leftover header row

EXEC sp_rename 'category_name_translation.column1', 'product_category_name',         'COLUMN';
EXEC sp_rename 'category_name_translation.column2', 'product_category_name_english', 'COLUMN';
