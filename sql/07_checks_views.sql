SELECT COUNT(*) FROM analytics.ventes_detail;

SELECT COUNT(*) AS lignes_sans_categorie
FROM "NAS"."olist_order_items_dataset.csv" i
JOIN "NAS"."olist_products_dataset.csv" p ON p.product_id = i.product_id
LEFT JOIN "NAS"."product_category_name_translation.csv" t
  ON t.product_category_name = p.product_category_name
WHERE t.product_category_name IS NULL;

SELECT *
FROM analytics.ca_par_etat_categorie
ORDER BY chiffre_affaires DESC
LIMIT 10;