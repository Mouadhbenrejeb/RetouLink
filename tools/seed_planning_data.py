"""Complète les données de planification (Sprint 2) dans le projet Firebase « retoulink ».

Usage (depuis la racine du dépôt) :
    python tools/seed_planning_data.py

Le script se connecte avec le compte administrateur (e-mail et mot de passe
saisis au clavier, jamais enregistrés) puis :
  - ajoute la zone et les coordonnées GPS des magasins ;
  - crée les véhicules de la flotte (capacité en colis).
Il peut être relancé sans risque : les documents sont simplement mis à jour.
"""
import getpass
import json
import sys
import urllib.error
import urllib.parse
import urllib.request

API_KEY = "AIzaSyAJpBdnOiZpQT36DQwh1Y2pBrR5_VMlJCQ"
PROJECT = "retoulink"
AUTH = "https://identitytoolkit.googleapis.com/v1/accounts:signInWithPassword?key=" + API_KEY
FIRESTORE = f"https://firestore.googleapis.com/v1/projects/{PROJECT}/databases/(default)/documents"

STORES = {
    "store-gabes": {"zone": "Gabès Ville", "lat": 33.8815, "lng": 10.0982},
    "store-medenine": {"zone": "Mareth – Médenine", "lat": 33.3549, "lng": 10.5055},
}

VEHICLES = {
    "veh-partner": {"plate": "214 TU 5871", "label": "Fourgonnette Peugeot Partner", "capacityParcels": 8, "active": True},
    "veh-master": {"plate": "198 TU 3302", "label": "Fourgon Renault Master", "capacityParcels": 15, "active": True},
    "veh-isuzu": {"plate": "225 TU 1046", "label": "Camion Isuzu 3,5 t", "capacityParcels": 30, "active": True},
    "veh-daily": {"plate": "176 TU 9420", "label": "Fourgon Iveco Daily (maintenance)", "capacityParcels": 20, "active": False},
}


def value(v):
    if isinstance(v, bool):
        return {"booleanValue": v}
    if isinstance(v, int):
        return {"integerValue": str(v)}
    if isinstance(v, float):
        return {"doubleValue": v}
    return {"stringValue": v}


def call(url, body, token=None, method="POST"):
    headers = {"Content-Type": "application/json"}
    if token:
        headers["Authorization"] = "Bearer " + token
    req = urllib.request.Request(url, json.dumps(body).encode(), headers, method=method)
    try:
        with urllib.request.urlopen(req) as r:
            return json.load(r)
    except urllib.error.HTTPError as e:
        detail = json.load(e).get("error", {})
        raise RuntimeError(detail.get("message", str(e))) from None


def patch(path, fields, token, merge_only=False):
    url = f"{FIRESTORE}/{path}"
    if merge_only:
        url += "?" + "&".join("updateMask.fieldPaths=" + urllib.parse.quote(k) for k in fields)
    call(url, {"fields": {k: value(v) for k, v in fields.items()}}, token, method="PATCH")


def main():
    email = input("E-mail de l'administrateur : ").strip()
    password = getpass.getpass("Mot de passe de l'administrateur : ")
    try:
        token = call(AUTH, {"email": email, "password": password, "returnSecureToken": True})["idToken"]
    except RuntimeError as e:
        sys.exit(f"Connexion administrateur impossible : {e}")

    for store_id, fields in STORES.items():
        try:
            patch(f"stores/{store_id}", fields, token, merge_only=True)
            print(f"  OK  magasin  {store_id:<16} {fields['zone']} ({fields['lat']}, {fields['lng']})")
        except RuntimeError as e:
            print(f"  ÉCHEC magasin {store_id} : {e}")

    for vehicle_id, fields in VEHICLES.items():
        try:
            patch(f"vehicles/{vehicle_id}", fields, token)
            print(f"  OK  véhicule {fields['label']:<36} {fields['capacityParcels']} colis")
        except RuntimeError as e:
            print(f"  ÉCHEC véhicule {vehicle_id} : {e}")

    print("\nTerminé. Le dépôt par défaut (Gabès) est utilisé tant qu'aucun dépôt n'est enregistré.")


if __name__ == "__main__":
    main()
