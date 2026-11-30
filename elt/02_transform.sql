\timing on

DROP TABLE IF EXISTS ca_par_etat_categorie;
DROP TABLE IF EXISTS ventes_detail;

CREATE TABLE ventes_detail AS
SELECT o.order_id,
       o.order_status,
       o.order_purchase_timestamp,
       c.customer_state,
       t.product_category_name_english AS categorie,
       CAST(i.price AS NUMERIC(10,2)) AS price,
       CAST(i.freight_value AS NUMERIC(10,2)) AS freight_value
FROM orders o
JOIN customers c ON o.customer_id = c.customer_id
JOIN raw_order_items i ON i.order_id = o.order_id
JOIN raw_products p ON p.product_id = i.product_id
JOIN raw_category_translation t ON t.product_category_name = p.product_category_name;

CREATE TABLE ca_par_etat_categorie AS
SELECT customer_state,
       categorie,
       COUNT(DISTINCT order_id) AS nb_commandes,
       ROUND(SUM(price), 2) AS chiffre_affaires
FROM ventes_detail
WHERE order_status = 'delivered'
GROUP BY customer_state, categorie;
