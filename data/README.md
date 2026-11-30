# Données

Les fichiers CSV ne sont pas versionnés (voir `.gitignore`).

Jeu de données : Brazilian E-Commerce Public Dataset by Olist (Kaggle). Vérifier la licence sur la page Kaggle avant toute réutilisation.

## Fichiers à placer dans ce dossier (6)
- `olist_order_items_dataset.csv`
- `olist_products_dataset.csv`
- `product_category_name_translation.csv`
- `olist_order_payments_dataset.csv`
- `olist_order_reviews_dataset.csv`
- `olist_geolocation_dataset.csv`

## Fichiers à garder hors du dépôt (3)
`olist_customers_dataset.csv`, `olist_orders_dataset.csv` et `olist_sellers_dataset.csv` sont chargés dans PostgreSQL : ne pas les laisser dans `data/`, sinon ils apparaissent aussi dans la source `NAS`.
