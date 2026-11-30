\timing on

DROP TABLE IF EXISTS ca_par_etat_categorie_v2;

CREATE TABLE ca_par_etat_categorie_v2 AS
SELECT customer_state, categorie, COUNT(DISTINCT order_id) AS nb_commandes, ROUND(SUM(price), 2) AS chiffre_affaires
FROM ventes_detail
WHERE order_status IN ('delivered', 'shipped')
GROUP BY customer_state, categorie;

SELECT * FROM ca_par_etat_categorie_v2 ORDER BY chiffre_affaires DESC LIMIT 1;
