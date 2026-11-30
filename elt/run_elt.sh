#!/usr/bin/env bash
set -euo pipefail
cd "$(dirname "$0")/.."

docker cp data/olist_order_items_dataset.csv warehouse:/tmp/order_items.csv
docker cp data/olist_products_dataset.csv warehouse:/tmp/products.csv
docker cp data/product_category_name_translation.csv warehouse:/tmp/translation.csv

docker exec -i warehouse psql -U demo -d dw -v ON_ERROR_STOP=1 < elt/01_extract_load.sql

docker exec -i warehouse psql -U demo -d dw -v ON_ERROR_STOP=1 -c "DROP TABLE IF EXISTS orders, customers;"
docker exec postgres pg_dump -U demo -d shop -t orders -t customers | docker exec -i warehouse psql -q -U demo -d dw -v ON_ERROR_STOP=1

docker exec -i warehouse psql -U demo -d dw -v ON_ERROR_STOP=1 < elt/02_transform.sql

docker exec -i warehouse psql -U demo -d dw -c "SELECT COUNT(*) FROM ventes_detail;"
docker exec -i warehouse psql -U demo -d dw -c "SELECT * FROM ca_par_etat_categorie ORDER BY chiffre_affaires DESC LIMIT 1;"
