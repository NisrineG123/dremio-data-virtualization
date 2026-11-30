SELECT o.order_status,
       COUNT(DISTINCT o.order_id) AS nb_commandes,
       ROUND(SUM(CAST(i.price AS DOUBLE)), 2) AS chiffre_affaires
FROM postgres.public.orders o
JOIN "NAS"."olist_order_items_dataset.csv" i ON i.order_id = o.order_id
GROUP BY o.order_status
ORDER BY chiffre_affaires DESC;