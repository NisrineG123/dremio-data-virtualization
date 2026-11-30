CREATE OR REPLACE VIEW analytics.ventes_detail AS
SELECT o.order_id,
       o.order_status,
       o.order_purchase_timestamp,
       c.customer_state,
       t.product_category_name_english AS categorie,
       CAST(i.price AS DOUBLE) AS price,
       CAST(i.freight_value AS DOUBLE) AS freight_value
FROM postgres.public.orders o
JOIN postgres.public.customers c ON o.customer_id = c.customer_id
JOIN "NAS"."olist_order_items_dataset.csv" i ON i.order_id = o.order_id
JOIN "NAS"."olist_products_dataset.csv" p ON p.product_id = i.product_id
JOIN "NAS"."product_category_name_translation.csv" t
  ON t.product_category_name = p.product_category_name;