# Virtualisation des données avec Dremio

Projet du module Virtualisation et Cloud Computing. Démonstration de la **virtualisation de données** avec Dremio (PostgreSQL + fichiers CSV), comparée à un pipeline **ELT** réel, sur le jeu de données Olist (e-commerce brésilien).

## Ce que montre le projet

| Approche | Où sont les données | Fraîcheur | Changer une règle |
|---|---|---|---|
| Virtualisation (Dremio, vues virtuelles) | restent dans les sources, aucune copie | toujours à jour | une instruction SQL, effet immédiat |
| Virtualisation + Reflection | copie accélérée gérée par Dremio | en retard jusqu'au prochain rafraîchissement (1 h par défaut) | idem, mais la copie se reconstruit |
| ELT (entrepôt PostgreSQL séparé) | copie complète dans `warehouse` | en retard jusqu'à la prochaine exécution du pipeline | recalcul de la table transformée |

## Prérequis
- Docker Desktop (Windows avec WSL2, ou macOS). Sous Windows, lancer les commandes dans le terminal WSL2.
- Sur Mac Apple Silicon, Dremio tourne en émulation (`linux/amd64`) : le démarrage est lent et les temps mesurés sont plus élevés.
- Les données Olist (voir `data/README.md`). Elles ne sont pas dans Git.

Toutes les commandes se lancent à la racine du dépôt.

## Architecture
Trois conteneurs (`docker-compose.yml`) :
- `dremio` : moteur de virtualisation, interface sur http://localhost:9047
- `postgres` : base source `shop` (tables `orders`, `customers`, `sellers`), port 5432
- `warehouse` : entrepôt de l'ELT, base `dw`, port 5433 (séparé de la source pour pouvoir tester une panne)

Identifiants de développement local uniquement : utilisateur `demo`, mot de passe `demo`.

Ne jamais lancer `docker compose down -v` : l'option `-v` supprime les volumes (données de Dremio et de PostgreSQL).

## Reconstruire le projet à partir de zéro

### 1. Cloner et préparer les données
```bash
git clone https://github.com/NisrineG123/dremio-data-virtualization.git
cd dremio-data-virtualization
```
Suivre `data/README.md` : placer 6 CSV dans `data/` et garder `olist_customers_dataset.csv`, `olist_orders_dataset.csv` et `olist_sellers_dataset.csv` dans un dossier **hors du dépôt**, par exemple `~/olist-raw/`.

### 2. Démarrer l'environnement
```bash
docker compose up -d
docker compose ps -a
```
Les trois conteneurs doivent être `Up`. Si le dépôt a été cloné avant la fusion de la branche `elt-comparison`, faire `git checkout elt-comparison`.

### 3. Charger les trois tables dans PostgreSQL
```bash
docker cp ~/olist-raw/olist_customers_dataset.csv postgres:/tmp/customers.csv
docker cp ~/olist-raw/olist_orders_dataset.csv postgres:/tmp/orders.csv
docker cp ~/olist-raw/olist_sellers_dataset.csv postgres:/tmp/sellers.csv
docker exec -i postgres psql -U demo -d shop < sql/02_olist_tables.sql
```
Vérification : `docker exec -i postgres psql -U demo -d shop -c "SELECT COUNT(*) FROM orders;"` doit donner 99441.

### 4. Configurer Dremio (http://localhost:9047)
1. Créer le compte administrateur au premier accès.
2. Ajouter la source **PostgreSQL**, nommée exactement `postgres` : hôte `postgres`, port `5432`, base `shop`, utilisateur `demo`, mot de passe `demo`.
3. Ajouter la source **NAS**, nommée exactement `NAS`, avec le chemin `/data` (dossier monté depuis `./data`).
4. Pour chacun des 6 fichiers CSV de `NAS` : cliquer sur le fichier, choisir le format *Text (delimited)*, cocher **Extract Column Names**, puis enregistrer. Sans cette case, l'en-tête est traité comme une ligne de données.
5. Créer un espace (Space) nommé `analytics`.

Les noms `postgres`, `NAS` et `analytics` doivent être exacts : les scripts SQL les utilisent.

### 5. Exécuter les scripts SQL dans le SQL Runner de Dremio
Copier le contenu de chaque fichier, puis cliquer sur **Run** (et non Preview, qui tronque les résultats) :

| Fichier | Rôle |
|---|---|
| `sql/03_checks_counts.sql` | comptages des sources |
| `sql/04_federated_query.sql` | requête fédérée PostgreSQL + CSV |
| `sql/05_vds_ventes_detail.sql` | vue virtuelle `analytics.ventes_detail` |
| `sql/06_vds_ca_par_etat_categorie.sql` | vue virtuelle `analytics.ca_par_etat_categorie` |
| `sql/07_checks_views.sql` | vérifications des vues |
| `sql/08_rule_change.sql` | test de changement de règle |

### 6. Reflection
Ouvrir `analytics.ventes_detail`, puis Settings, Reflections, activer **Raw Reflections** et enregistrer. Attendre la coche verte. Dans Jobs, ouvrir le job d'une requête, puis Raw Profile : **Chosen Reflections** doit valoir 1.
La politique de rafraîchissement (Source Settings, Reflection Refresh) est de 1 heure pour le rafraîchissement et 3 heures pour l'expiration, sur `postgres` et sur `NAS`.

### 7. Pipeline ELT
```bash
time bash elt/run_elt.sh
```
Le script copie les CSV et les tables `orders` et `customers` dans l'entrepôt (extraction et chargement bruts), puis crée les tables transformées `ventes_detail` et `ca_par_etat_categorie` en SQL. Durée d'environ 2 secondes.
Test de changement de règle : `docker exec -i warehouse psql -U demo -d dw < elt/03_rule_change.sql`.

## Résultats attendus

| Contrôle | Valeur |
|---|---|
| orders / customers / sellers | 99441 / 99441 / 3095 |
| order_items (CSV) | 112650 |
| `ventes_detail` (Dremio et ELT) | 111023 |
| articles sans catégorie (écartés par la jointure interne) | 1627 |
| `ca_par_etat_categorie` (ELT) | 1351 lignes |
| première ligne du classement | SP, bed_bath_table, 4347, 472238.07 |
| chiffre d'affaires total | 13 406 593,94 (Dremio l'affiche `1.340659394E7`) |
| règle `delivered` + `shipped`, première ligne | SP, bed_bath_table, 4391, 476448.34 |

## Résultats mesurés
Détail et conditions dans `docs/results.md`. Résumé (médianes de 5 exécutions, en ms, Dremio émulé) :

| Requête | Dremio sans reflection | Dremio avec reflection | Table ELT |
|---|---|---|---|
| `COUNT(*)` sur `ventes_detail` | 1102 | 308 | 3,0 |
| top 10 sur `ca_par_etat_categorie` | 1086 | 613 | 0,5 |

Observations :
- **Fraîcheur** : après un `UPDATE` dans PostgreSQL, la requête directe voit la nouvelle valeur ; la vue avec reflection et la table ELT gardent l'ancienne valeur jusqu'au rafraîchissement ou à la réexécution.
- **Panne de la source** : avec `postgres` arrêté, Dremio échoue (source indisponible), même avec une reflection construite ; l'entrepôt continue de répondre.
- **Changement de règle** : une instruction SQL dans les deux cas.

Les temps ne sont pas directement comparables : Dremio est émulé, les durées sont mesurées par deux outils différents, et Dremio joint deux sources alors que la table ELT est déjà jointe.

## Limites
- Un seul jeu de données, environ 111 000 lignes, une seule machine : les mesures illustrent le mécanisme, pas la performance en production.
- La jointure interne écarte 1627 articles sans catégorie ; en production, une `LEFT JOIN` serait préférable.
- Les fichiers `olist_geolocation`, `olist_order_reviews` et `olist_order_payments` sont présents dans `data/` mais non exploités pour l'instant.
- La reflection est de type brut ; une reflection d'agrégation pourrait accélérer davantage la requête de classement (hypothèse non testée).

## Dépannage
- **Aucune ligne dans les requêtes ou colonnes nommées A, B, C** : la case *Extract Column Names* n'a pas été cochée sur le CSV.
- **Source introuvable dans une requête** : le nom de la source diffère de `postgres` ou `NAS`.
- **`docker cp` : fichier introuvable** : vérifier le chemin du dossier hors dépôt.
- **Dremio très lent au démarrage sur Mac** : émulation `linux/amd64`, attendre quelques minutes.

## Structure du dépôt
- `docker-compose.yml` : les trois conteneurs
- `sql/` : scripts Dremio et PostgreSQL (source)
- `elt/` : pipeline ELT (`run_elt.sh`, `01_extract_load.sql`, `02_transform.sql`, `03_rule_change.sql`)
- `data/` : jeux de données (non versionnés, voir `data/README.md`)
- `docs/` : captures d'écran et `results.md`
