# Measured results

Environment: Docker Compose on a laptop. Dremio OSS runs emulated (linux/amd64), PostgreSQL 15 runs natively. Dataset: Olist, 111,023 rows in ventes_detail.
Dremio times are Total Query Time from the Raw Profile. ELT times are psql \timing. They are not directly comparable.

## Row counts
| Object | Rows |
|---|---|
| orders / customers | 99,441 / 99,441 |
| order_items | 112,650 |
| products / translation | 32,951 / 71 |
| ventes_detail | 111,023 |
| items without English category (dropped by inner join) | 1,627 |
| ca_par_etat_categorie | 1,351 |
| top row | SP, bed_bath_table, 4347, 472238.07 |
| total revenue | 13,406,593.94 (same in Dremio and ELT) |

## Reflection policy (both sources, postgres and NAS)
Refresh every 1 hour. Expire after 3 hours. Raw reflection on ventes_detail, footprint 2.86 MB. Rebuilt at 15:39:22Z and 15:48:44Z when toggled.

## Timings, SELECT COUNT(*) FROM analytics.ventes_detail (ms, 5 runs, run 1 cold)
| Series | Runs | Median |
|---|---|---|
| Reflection OFF (Chosen 0, 4 joins) | 1665, 712, 1232, 756, 1102 | 1102 (929 without cold run) |
| Reflection ON (Chosen 1, 0 joins) | 493, 222, 308, 261, 400 | 308 (285 without cold run) |
| ELT table (psql timing) | 6.6, 2.9, 3.0, 2.9, 3.3 | 3.0 |

Discarded: 4 earlier runs on an older reflection build (1068, 334, 527, 335).

## Timings, top-10 on ca_par_etat_categorie (ms, 5 runs, run 1 cold)
| Series | Runs | Median |
|---|---|---|
| Reflection OFF (Chosen 0) | 2121, 1390, 784, 1086, 905 | 1086 (995 without cold run) |
| Reflection ON (Chosen 1) | 1169, 613, 473, 376, 923 | 613 (543 without cold run) |
| ELT table (psql timing) | 0.87, 0.45, 0.51, 0.55, 0.45 | 0.5 |

Ranges overlap for this query (OFF min 784, ON warm max 923). The gain is about 1.8x on medians, noisy.

## Federated query (sql/04)
TODO: add timings from the Jobs screenshots.

## Freshness test (order 001c85b5..., status changed delivered to canceled in PostgreSQL)
| Where | Value seen |
|---|---|
| Dremio view, reflection ON | delivered (stale) |
| Dremio direct query on postgres source | canceled |
| ELT warehouse table | delivered (stale until the pipeline is re-run) |
The order was restored to delivered afterwards.

## Source failure test (postgres container stopped)
| Query | Result |
|---|---|
| Dremio: analytics.ventes_detail (reflection ON) | error: source [postgres] unavailable |
| Dremio: postgres.public.orders | same error |
| Warehouse: ventes_detail count | 111,023 |
Dremio recovered after restarting postgres. The warehouse container ran throughout.

## Change a rule (delivered only, then delivered + shipped)
Both pipelines: top row SP, bed_bath_table, 4391, 476448.34 (+44 orders, +4,210.27). Dremio: one CREATE VIEW. ELT: one CREATE TABLE AS, 98.6 ms.

## ELT pipeline cost
Full run of elt/run_elt.sh (extract, load, transform): 1.8 s. Transform alone: about 0.5 s.

## Limits of these measurements
One machine, emulated Dremio, about 111k rows, noisy runs, different timers for Dremio and psql. The inner join silently drops 1,627 items (no category); production should use a LEFT JOIN.
