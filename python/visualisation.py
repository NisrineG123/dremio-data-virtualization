import os
from pathlib import Path

import matplotlib
matplotlib.use("Agg")  # enregistre les images sans ouvrir de fenetre
import matplotlib.pyplot as plt
import pandas as pd
from pyarrow import flight

USER = os.environ["DREMIO_USER"]
PASSWORD = os.environ["DREMIO_PASSWORD"]

DOCS = Path(__file__).resolve().parent.parent / "docs"
DOCS.mkdir(exist_ok=True)

client = flight.FlightClient("grpc+tcp://localhost:32010")
token = client.authenticate_basic_token(USER, PASSWORD)
options = flight.FlightCallOptions(headers=[token])


def requete(sql):
    info = client.get_flight_info(flight.FlightDescriptor.for_command(sql), options)
    return client.do_get(info.endpoints[0].ticket, options).read_all().to_pandas()


def sauver(nom):
    plt.tight_layout()
    plt.savefig(DOCS / nom, dpi=120)
    plt.close()
    print("OK :", nom)


# 1. ventes_detail : chiffre d'affaires des 10 premiers Etats
df = requete("""
    SELECT customer_state, ROUND(SUM(price), 2) AS chiffre_affaires
    FROM analytics.ventes_detail
    WHERE order_status = 'delivered'
    GROUP BY customer_state
    ORDER BY chiffre_affaires DESC
    LIMIT 10""")
df.plot.bar(x="customer_state", y="chiffre_affaires", legend=False,
            title="ventes_detail : chiffre d'affaires par Etat (top 10)")
sauver("ventes_detail.png")

# 2. ca_par_etat_categorie : 10 meilleures combinaisons Etat + categorie
df = requete("""
    SELECT * FROM analytics.ca_par_etat_categorie
    ORDER BY chiffre_affaires DESC LIMIT 10""")
df["etat_categorie"] = df["customer_state"] + " - " + df["categorie"]
df.plot.barh(x="etat_categorie", y="chiffre_affaires", legend=False,
             title="ca_par_etat_categorie : top 10").invert_yaxis()
sauver("ca_par_etat_categorie.png")

# 3. ca_par_mois : evolution du chiffre d'affaires
df = requete("SELECT * FROM analytics.ca_par_mois ORDER BY mois")
df["mois"] = pd.to_datetime(df["mois"])
df.plot(x="mois", y="chiffre_affaires", marker="o", legend=False,
        title="ca_par_mois : chiffre d'affaires par mois")
sauver("ca_par_mois.png")

# 4. top_categories : 10 meilleures categories
df = requete("""
    SELECT * FROM analytics.top_categories
    ORDER BY chiffre_affaires DESC LIMIT 10""")
df.plot.barh(x="categorie", y="chiffre_affaires", legend=False,
             title="top_categories : top 10").invert_yaxis()
sauver("top_categories.png")

# 5. paiements_par_type : modes de paiement
df = requete("SELECT * FROM analytics.paiements_par_type")
df.set_index("payment_type")["nb_paiements"].plot.pie(
    autopct="%1.0f%%", ylabel="", title="paiements_par_type : modes de paiement")
sauver("paiements_par_type.png")

# 6. retards_livraison : a l'heure ou en retard
df = requete("SELECT * FROM analytics.retards_livraison")
df.set_index("statut_livraison")["nb_commandes"].plot.pie(
    autopct="%1.0f%%", ylabel="", title="retards_livraison : livraisons")
sauver("retards_livraison.png")