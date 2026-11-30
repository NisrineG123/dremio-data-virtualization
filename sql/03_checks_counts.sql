SELECT COUNT(*) FROM postgres.public.orders;
SELECT COUNT(*) FROM postgres.public.customers;
SELECT COUNT(*) FROM postgres.public.sellers;
SELECT COUNT(*) FROM "NAS"."olist_order_items_dataset.csv";

SELECT order_status, COUNT(*) AS nb
FROM postgres.public.orders
GROUP BY order_status
ORDER BY nb DESC;