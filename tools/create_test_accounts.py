"""Crée les comptes de test RetouLink dans le projet Firebase « retoulink ».

Usage (depuis la racine du dépôt) :
    python tools/create_test_accounts.py

Le script demande :
  1. l'e-mail et le mot de passe de l'administrateur (compte déjà créé) ;
  2. le mot de passe commun des comptes de test (6 caractères minimum).

Les mots de passe sont saisis au clavier et ne sont jamais enregistrés.
Le script peut être relancé : un compte existant est simplement mis à jour.
"""
import getpass
import json
import sys
import urllib.error
import urllib.request

API_KEY = "AIzaSyAJpBdnOiZpQT36DQwh1Y2pBrR5_VMlJCQ"
PROJECT = "retoulink"
AUTH = "https://identitytoolkit.googleapis.com/v1/accounts:"
FIRESTORE = f"https://firestore.googleapis.com/v1/projects/{PROJECT}/databases/(default)/documents"

ACCOUNTS = [
    {"name": "Magasin Gabès Centre", "email": "gabes@retoulink.tn", "role": "store", "storeId": "store-gabes"},
    {"name": "Magasin Médenine Nord", "email": "medenine@retoulink.tn", "role": "store", "storeId": "store-medenine"},
    {"name": "Fournisseur RetouLink", "email": "fournisseur@retoulink.tn", "role": "supplier"},
    {"name": "Chauffeur Karim", "email": "chauffeur@retoulink.tn", "role": "driver"},
]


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


def sign_in(email, password):
    return call(AUTH + "signInWithPassword?key=" + API_KEY,
                {"email": email, "password": password, "returnSecureToken": True})


def sign_up(email, password):
    return call(AUTH + "signUp?key=" + API_KEY,
                {"email": email, "password": password, "returnSecureToken": True})


def save_profile(uid, account, admin_token):
    fields = {
        "name": {"stringValue": account["name"]},
        "email": {"stringValue": account["email"]},
        "role": {"stringValue": account["role"]},
        "active": {"booleanValue": True},
    }
    if "storeId" in account:
        fields["storeId"] = {"stringValue": account["storeId"]}
    call(f"{FIRESTORE}/users/{uid}", {"fields": fields}, admin_token, method="PATCH")


def main():
    admin_email = input("E-mail de l'administrateur : ").strip()
    admin_password = getpass.getpass("Mot de passe de l'administrateur : ")
    test_password = getpass.getpass("Mot de passe commun des comptes de test (6+ caractères) : ")
    if len(test_password) < 6:
        sys.exit("Le mot de passe doit contenir au moins 6 caractères.")

    try:
        admin_token = sign_in(admin_email, admin_password)["idToken"]
    except RuntimeError as e:
        sys.exit(f"Connexion administrateur impossible : {e}")

    for account in ACCOUNTS:
        try:
            try:
                uid = sign_up(account["email"], test_password)["localId"]
                status = "créé"
            except RuntimeError as e:
                if "EMAIL_EXISTS" not in str(e):
                    raise
                uid = sign_in(account["email"], test_password)["localId"]
                status = "déjà existant, profil mis à jour"
            save_profile(uid, account, admin_token)
            print(f"  OK  {account['email']:<28} {account['role']:<9} ({status})")
        except RuntimeError as e:
            print(f"  ÉCHEC {account['email']} : {e}")

    print("\nTerminé. Connectez-vous dans l'application avec ces e-mails et le mot de passe commun.")


if __name__ == "__main__":
    main()
