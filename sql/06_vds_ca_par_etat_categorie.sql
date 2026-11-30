CREATE OR REPLACE VIEW analytics.ca_par_etat_categorie AS
SELECT customer_state,
       categorie,
       COUNT(DISTINCT order_id) AS nb_commandes,
       ROUND(SUM(price), 2) AS chiffre_affaires
FROM analytics.ventes_detail
WHERE order_status = 'delivered'
GROUP BY customer_state, categorie;