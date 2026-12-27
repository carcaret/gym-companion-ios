"""La API de GitHub para los scripts del CI, con el `gh` de los runners (necesita GH_TOKEN)."""

import json
import os
import subprocess


def api(path, method="GET"):
    """Una llamada a la API del repositorio (`path` sin `repos/…`). Falla si GitHub no responde bien."""
    url = f"repos/{os.environ['GITHUB_REPOSITORY']}/{path}"
    out = subprocess.run(["gh", "api", "--method", method, url], check=True, stdout=subprocess.PIPE).stdout
    return json.loads(out) if out.strip() else None


def api_list(path, key):
    """Todas las páginas de una lista."""
    items, page = [], 1
    while True:
        separator = "&" if "?" in path else "?"
        batch = api(f"{path}{separator}per_page=100&page={page}")[key]
        items += batch
        if len(batch) < 100:
            return items
        page += 1


def run_jobs(run_id):
    """Los jobs del último intento de un run."""
    return api_list(f"actions/runs/{run_id}/jobs?filter=latest", "jobs")


def summary(title, text):
    """Una línea en la salida del paso y en el resumen del run."""
    print(f"{title}: {text}")
    with open(os.environ["GITHUB_STEP_SUMMARY"], "a", encoding="utf-8") as file:
        file.write(f"**{title}**: {text}\n\n")
