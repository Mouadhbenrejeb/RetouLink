"""Génère une fiche PDF par membre de l'équipe : ses tickets Jira (story,
description, critères d'acceptation, priorité, sprint, statut) et où les
montrer pendant la soutenance.

usage : python tools/make_member_pdfs.py
sortie : docs/equipe/RetouLink-taches-<Nom>.pdf
Source : docs/backlog.json (contenu identique aux tickets Jira SCRUM) ;
les assignations, statuts et priorités ont été vérifiés dans Jira le 02/12/2026.
"""
import html
import json
import os
import re
import subprocess
import sys
import tempfile

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
OUT = os.path.join(ROOT, "docs", "equipe")
CHROME = r"C:\Program Files\Google\Chrome\Application\chrome.exe"
JIRA = "https://retoulink.atlassian.net/browse/"
DATE = "04/12/2026"

backlog = json.load(open(os.path.join(ROOT, "docs", "backlog.json"), encoding="utf-8"))
keys = json.load(open(os.path.join(ROOT, "docs", "jira-keys.json"), encoding="utf-8"))["items"]

# Corrections constatées dans Jira (source de vérité pour l'assignation).
JIRA_ASSIGNEE = {"US22": "AG"}
# Statut Jira : tous les tickets sont « Terminé(e) » sauf T11 (« À faire », Sprint 4).
JIRA_PRIORITY = {"Must": "Highest", "Should": "High", "Could": "Medium", "Won't": "Low"}
MOSCOW_FR = {"Must": "Must have (indispensable)", "Should": "Should have (important)",
             "Could": "Could have (souhaitable)", "Won't": "Won't have (pas cette version)"}

team = {m["key"]: m for m in backlog["team"]}
epics = {e["id"]: e["title"] for e in backlog["epics"]}
sprints = {s["id"]: s for s in backlog["sprints"]}
SPRINT_ORDER = ["S0", "S1", "S2", "S3", "S4"]

# Où trouver chaque ticket dans le code ou les livrables.
WHERE = {
    "T01": "Tableau Jira : retoulink.atlassian.net (projet SCRUM, tableau 1)",
    "T02": "README.md (équipe et rôles) ; Jira : rôles du projet",
    "T03": "docs/01-cahier-des-charges.md (problématique et idée)",
    "T04": "docs/01-cahier-des-charges.md",
    "T05": "docs/02-backlog-user-stories.md ; docs/backlog.json ; Jira (backlog)",
    "T06": "docs/03-planning-sprints.md ; Jira (sprints 0 à 4)",
    "T07": "GitHub Mouadhbenrejeb/RetouLink : branches main / develop / feature/*, commits conventionnels",
    "T08": "docs/04-conception-uml.md",
    "T09": "docs/05-choix-techniques-architecture.md",
    "T10": "Fichier Figma RetouLink (maquettes haute fidélité)",
    "T11": "Prototype Figma ; docs/06-tests-utilisateurs.md ; docs/tests-utilisateurs/ (fiche testeur PDF, classeur SUS)",
    "T12": "lib/ (organisation par fonctionnalité : domain / data / presentation) ; lib/core/router/app_router.dart",
    "T13": "firestore.rules ; firebase.json ; lib/firebase_options.dart",
    "T14": "lib/features/*/domain (modèles) ; lib/core/demo/demo_database.dart (données de démo)",
    "T15": "test/ (tests unitaires et de widgets) ; commande flutter test",
    "T16": "docs/03-planning-sprints.md (Sprint Review du 12/11)",
    "T17": "docs/07-recette.md (cas de recette et anomalies A-01 à A-06)",
    "T18": "docs/08-installation.md ; GitHub › Releases (APK Firebase et démo)",
    "T19": "docs/09-soutenance.md ; docs/soutenance/RetouLink-soutenance.pptx et .pdf",
    "US01": "lib/features/auth/presentation/login_screen.dart",
    "US02": "lib/core/router/app_router.dart (garde de rôle) ; firestore.rules",
    "US03": "Icône de déconnexion des espaces ; lib/features/auth/presentation/profile_screen.dart",
    "US04": "lib/features/auth/presentation/forgot_password_screen.dart",
    "US05": "lib/features/returns/presentation/new_return_screen.dart",
    "US06": "lib/features/returns/presentation/store_home_screen.dart",
    "US07": "lib/features/returns/presentation/store_request_detail_screen.dart (Corriger et renvoyer)",
    "US08": "lib/features/returns/presentation/store_request_detail_screen.dart (historique)",
    "US09": "lib/features/review/presentation/supplier_home_screen.dart ; review_detail_screen.dart",
    "US10": "lib/features/review/presentation/review_detail_screen.dart",
    "US11": "lib/features/review/presentation/supplier_home_screen.dart (filtres)",
    "US12": "lib/features/planning/presentation/planning_screen.dart (regroupement par zone)",
    "US13": "lib/features/planning/presentation/proposal_screen.dart ; domain/gemini_planning.dart ; domain/heuristic_planner.dart",
    "US14": "lib/features/planning/presentation/route_map.dart ; domain/road_route.dart ; data/osrm_routing.dart",
    "US15": "lib/features/planning/presentation/proposal_screen.dart (Modifier / Accepter / Refuser)",
    "US16": "lib/features/driver/presentation/driver_home_screen.dart ; driver_planning_screen.dart",
    "US17": "lib/features/driver/presentation/stop_widgets.dart ; planning/presentation/collection_detail_screen.dart",
    "US18": "lib/features/notifications/presentation/notifications_screen.dart ; functions/index.js",
    "US19": "lib/features/admin/presentation/admin_home_screen.dart ; create_user_screen.dart",
    "US20": "lib/features/admin/presentation/edit_user_screen.dart",
    "US21": "lib/features/admin/presentation/fleet_screen.dart ; stores_screen.dart",
    "US22": "lib/features/review/presentation/statistics_screen.dart",
    "US23": "lib/core/theme/app_theme.dart ; lib/core/widgets/motion.dart ; lib/core/widgets/brand.dart (intro, animation de connexion)",
}

# Étapes du scénario complet (docs/10-scenario-complet.md) qui démontrent chaque story.
steps = {}
for line in open(os.path.join(ROOT, "docs", "10-scenario-complet.md"), encoding="utf-8"):
    m = re.match(r"\|\s*(\d+\.\d+)\s*\|(.*)\|\s*([^|]*)\|\s*$", line)
    if not m:
        continue
    for us in re.findall(r"US\d\d", m.group(3)):
        steps.setdefault(us, []).append(m.group(1))

e = html.escape


def item_card(i):
    pts = i["points"]
    done = i["done"]
    status = "Terminé(e)" if done else "À faire"
    prio = JIRA_PRIORITY[i["moscow"]]
    rows = [
        ("Ticket Jira", f'<a href="{JIRA}{keys[i["id"]]}">{keys[i["id"]]}</a> · {e(i["type"])}'),
        ("Epic", e(epics[i["epic"]])),
        ("Sprint", e(sprints[i["sprint"]]["name"])
         + (f' <span class="muted">(reporté du {e(sprints[i["carriedOverFrom"]]["name"].split(" –")[0])})</span>'
            if i.get("carriedOverFrom") else "")),
        ("Priorité", f'<b>{prio}</b> · MoSCoW : {e(MOSCOW_FR[i["moscow"]])}'
         + (f'<br><span class="muted">{e(i["moscowHistory"])}</span>' if i.get("moscowHistory") else "")),
        ("Estimation", f"{pts} point{'s' if pts > 1 else ''}"),
    ]
    body = "".join(f"<tr><th>{k}</th><td>{v}</td></tr>" for k, v in rows)
    parts = [f'<table class="meta">{body}</table>']
    if i.get("story"):
        parts.append(f'<div class="label">User story (description)</div><p class="story">{e(i["story"])}</p>')
    else:
        parts.append(f'<div class="label">Description</div><p>{e(i["title"])}.</p>')
    if i.get("criteria"):
        lis = "".join(f"<li>{e(c)}</li>" for c in i["criteria"])
        parts.append(f'<div class="label">Critères d\'acceptation</div><ul>{lis}</ul>')
    if i.get("note"):
        parts.append(f'<div class="label">Remarque</div><p>{e(i["note"])}</p>')
    prep = [f"<li><b>Livrable / code :</b> {e(WHERE[i['id']])}</li>"]
    if steps.get(i["id"]):
        prep.append(f"<li><b>À montrer :</b> scénario complet, étape{'s' if len(steps[i['id']]) > 1 else ''} "
                    f"{', '.join(steps[i['id']])} (docs/10-scenario-complet.md)</li>")
    parts.append(f'<div class="label">Pour préparer la présentation</div><ul class="prep">{"".join(prep)}</ul>')
    badge = "done" if done else "todo"
    return (f'<section class="card"><div class="card-h"><span class="id">{e(i["id"])}</span>'
            f'<h3>{e(i["title"])}</h3><span class="badge {badge}">{status}</span></div>'
            + "".join(parts) + "</section>")


CSS = """
@page { size: A4; margin: 16mm 15mm 16mm 15mm; }
* { box-sizing: border-box; }
body { font-family: 'Segoe UI', Roboto, Arial, sans-serif; color: #1c2434; font-size: 10.5pt; line-height: 1.45; margin: 0; }
a { color: #1d4ed8; text-decoration: none; }
header { border-bottom: 3px solid #1d4ed8; padding-bottom: 10px; margin-bottom: 14px; }
.brand { color: #1d4ed8; font-weight: 700; letter-spacing: .5px; font-size: 9.5pt; text-transform: uppercase; }
h1 { font-size: 21pt; margin: 4px 0 2px; }
.role { color: #475569; font-size: 11pt; }
.ctx { color: #64748b; font-size: 9pt; margin-top: 6px; }
.kpis { display: flex; gap: 8px; margin: 12px 0 6px; }
.kpi { flex: 1; background: #f1f5f9; border-radius: 8px; padding: 8px 10px; }
.kpi b { display: block; font-size: 16pt; color: #0f172a; }
.kpi span { color: #475569; font-size: 8.5pt; }
h2 { font-size: 13pt; margin: 16px 0 6px; color: #0f172a; }
table.sum { width: 100%; border-collapse: collapse; font-size: 9.5pt; }
table.sum th { background: #1d4ed8; color: #fff; text-align: left; padding: 5px 6px; font-weight: 600; }
table.sum td { border-bottom: 1px solid #e2e8f0; padding: 5px 6px; vertical-align: top; }
table.sum tr:nth-child(even) td { background: #f8fafc; }
.card { border: 1px solid #dbe3ee; border-radius: 10px; padding: 10px 12px; margin: 10px 0; break-inside: avoid; }
.card-h { display: flex; align-items: center; gap: 8px; margin-bottom: 6px; }
.card-h h3 { font-size: 11.5pt; margin: 0; flex: 1; }
.id { background: #1d4ed8; color: #fff; border-radius: 6px; padding: 2px 7px; font-weight: 700; font-size: 9pt; }
.badge { border-radius: 999px; padding: 2px 9px; font-size: 8.5pt; font-weight: 600; white-space: nowrap; }
.badge.done { background: #dcfce7; color: #166534; }
.badge.todo { background: #fef3c7; color: #92400e; }
table.meta { width: 100%; border-collapse: collapse; font-size: 9.5pt; margin-bottom: 4px; }
table.meta th { width: 24%; text-align: left; color: #64748b; font-weight: 600; padding: 2px 6px 2px 0; vertical-align: top; }
table.meta td { padding: 2px 0; }
.label { font-weight: 700; color: #1d4ed8; font-size: 9pt; text-transform: uppercase; letter-spacing: .3px; margin-top: 7px; }
p { margin: 3px 0; }
p.story { font-style: italic; background: #eff6ff; border-left: 3px solid #1d4ed8; padding: 5px 8px; border-radius: 0 6px 6px 0; }
ul { margin: 3px 0 0 0; padding-left: 18px; }
ul.prep { list-style: square; }
.muted { color: #64748b; font-size: 9pt; }
.keep { break-inside: avoid; }
table.sum td:first-child { white-space: nowrap; }
footer { margin-top: 16px; border-top: 1px solid #e2e8f0; padding-top: 6px; color: #64748b; font-size: 8.5pt; }
"""


def page(member, items):
    total = sum(i["points"] for i in items)
    done = sum(i["points"] for i in items if i["done"])
    n_us = sum(1 for i in items if i["type"] == "Story")
    rows = "".join(
        f'<tr><td><b>{e(i["id"])}</b><br><a href="{JIRA}{keys[i["id"]]}">{keys[i["id"]]}</a></td>'
        f'<td>{e(i["title"])}</td><td>{e(i["sprint"])}</td><td>{JIRA_PRIORITY[i["moscow"]]}<br>'
        f'<span class="muted">{e(i["moscow"])}</span></td><td>{i["points"]}</td>'
        f'<td>{"Terminé(e)" if i["done"] else "À faire"}</td></tr>'
        for i in items)
    by_sprint = []
    for s in SPRINT_ORDER:
        group = [i for i in items if i["sprint"] == s]
        if group:
            # Titre du sprint gardé sur la même page que sa première carte.
            by_sprint.append(f'<div class="keep"><h2>{e(sprints[s]["name"])}</h2>'
                             f'<p class="muted">Objectif du sprint : {e(sprints[s]["goal"])}</p>'
                             + item_card(group[0]) + "</div>"
                             + "".join(item_card(i) for i in group[1:]))
    note = ""
    if member["key"] == "SO":
        note = ('<p class="ctx">Compte Jira pas encore créé : ses tickets portent l\'étiquette '
                '« Shayma » dans Jira (filtre : labels = Shayma).</p>')
    return f"""<!DOCTYPE html><html lang="fr"><head><meta charset="utf-8">
<title>RetouLink — tâches de {e(member['name'])}</title><style>{CSS}</style></head><body>
<header><div class="brand">RetouLink · Master 2 IDM · ISG Gabès</div>
<h1>{e(member['name'])}</h1><div class="role">{e(member['role'])}</div>
<div class="ctx">Ma part du travail dans Jira (projet SCRUM). État du tableau au {DATE}.</div>{note}</header>
<div class="kpis">
<div class="kpi"><b>{len(items)}</b><span>tickets assignés</span></div>
<div class="kpi"><b>{n_us}</b><span>user stories</span></div>
<div class="kpi"><b>{len(items) - n_us}</b><span>tâches</span></div>
<div class="kpi"><b>{done} / {total}</b><span>points terminés</span></div>
</div>
<h2>Récapitulatif</h2>
<table class="sum"><tr><th>ID / Jira</th><th>Titre</th><th>Sprint</th><th>Priorité</th><th>Pts</th><th>Statut</th></tr>{rows}</table>
{''.join(by_sprint)}
<footer>Priorité Jira ↔ MoSCoW : Highest = Must · High = Should · Medium = Could · Low = Won't.
Tableau Jira : retoulink.atlassian.net/jira/software/projects/SCRUM/boards/1 · Code : github.com/Mouadhbenrejeb/RetouLink</footer>
</body></html>"""


def main():
    os.makedirs(OUT, exist_ok=True)
    profile = tempfile.mkdtemp(prefix="retoulink-pdf-")
    for key in ["MR", "AG", "NR", "RN", "JZ", "SO"]:
        member = team[key]
        items = [i for i in backlog["items"] if JIRA_ASSIGNEE.get(i["id"], i["assignee"]) == key]
        items.sort(key=lambda i: (SPRINT_ORDER.index(i["sprint"]), i["type"] != "Tâche",
                                  int(re.sub(r"\D", "", i["id"]))))
        slug = member["name"].split(" (")[0].replace(" ", "-")
        if key == "SO":
            slug = "Shayma-Othmeni"
        html_path = os.path.join(profile, f"RetouLink-taches-{slug}.html")
        pdf_path = os.path.join(OUT, f"RetouLink-taches-{slug}.pdf")
        open(html_path, "w", encoding="utf-8").write(page(member, items))
        subprocess.run([CHROME, "--headless=new", "--disable-gpu", "--no-pdf-header-footer",
                        f"--user-data-dir={profile}", f"--print-to-pdf={pdf_path}",
                        "file:///" + html_path.replace("\\", "/")],
                       check=True, capture_output=True, timeout=120)
        print(f"{member['name']:<28} {len(items):>2} tickets  {sum(i['points'] for i in items):>3} pts  {pdf_path}")


if __name__ == "__main__":
    sys.exit(main())
