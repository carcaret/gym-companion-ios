#!/usr/bin/env python3
"""El job `changes` de build.yml: mira qué ha cambiado y deja en $GITHUB_OUTPUT lo que corre este run
(`ci_rules.Plan`). Necesita el historial entero, con las etiquetas (`fetch-depth: 0`).

- En una PR, lo que su commit de prueba (la fusión con la base) cambia respecto a la base.
- En master, lo que cambia desde la última app publicada (la etiqueta `latest`), y no desde el commit
  anterior: si un run no llegó a publicar, el siguiente responde también de lo suyo. No se repiten los
  tests si el commit es una PR fusionada cuyo último commit tiene exactamente el mismo árbol (los mismos
  ficheros, byte a byte) y un run suyo pasó todos los jobs que tocan. Entonces tampoco se espera a
  compilar: se publica la .ipa que dejó ese run, mientras GitHub la guarde (7 días; después, se compila).

Si no se puede saber qué ha cambiado, corre todo. Si el script falla, el run falla: nada pasa sin probar.
"""

import os
import subprocess
from datetime import datetime, timezone
from pathlib import Path

import ci_rules as rules
from ci_github import api, api_list, run_jobs, summary


def git(*args):
    """La salida de git, o `None` si falla (un commit que no está)."""
    done = subprocess.run(["git", *args], stdout=subprocess.PIPE, text=True)
    return done.stdout if done.returncode == 0 else None


def changed_files(old, new="HEAD"):
    """Los ficheros que cambian entre dos commits (de uno renombrado, el viejo y el nuevo), o `None`."""
    out = git("diff", "--name-only", "--no-renames", "-z", old, new, "--")
    return None if out is None else [path for path in out.split("\0") if path]


def pull_request_plan():
    # HEAD es la fusión de la PR con su base: su primer padre es la base.
    commits = (git("rev-list", "--parents", "-n", "1", "HEAD") or "").split()
    files = changed_files(commits[1]) if len(commits) == 3 else None
    sources = {str(path): path.read_text(encoding="utf-8") for path in sorted(Path("UITests").rglob("*.swift"))}
    plan = rules.plan_pull_request(os.environ["GITHUB_BASE_REF"], os.environ["GITHUB_HEAD_REF"], files, sources)
    return plan, "todos los que tocan (es una PR)."


def push_plan():
    needed = rules.jobs_for(changed_files("refs/tags/latest"))
    proof, reason = find_proof(os.environ["GITHUB_SHA"], needed)
    stale = frozenset()
    if proof:
        caches = api_list("actions/caches", "actions_caches")
        stale = rules.stale_caches(caches, datetime.now(timezone.utc), changed_files)
        summary("Cachés por renovar", ", ".join(sorted(stale)) or "ninguna")
    return rules.plan_push(needed, proof, stale), reason


def find_proof(sha, needed):
    """El run de la PR fusionada en `sha` que ya probó lo que toca (o `None`) y el motivo."""
    merged = [pr for pr in api(f"commits/{sha}/pulls") if pr["merged_at"]]
    if not merged:
        return None, "se pasan (push a master que no viene de una PR)."
    number, head = merged[0]["number"], merged[0]["head"]["sha"]
    if tree(sha) != tree(head):
        return None, f"se pasan (la PR #{number} no estaba al día con master: el árbol fusionado no es el probado)."
    runs = api(f"actions/workflows/build.yml/runs?head_sha={head}&event=pull_request&status=success")["workflow_runs"]
    for run in runs:
        if rules.covers(needed, run_jobs(run["id"])):
            ipas = api(f"actions/runs/{run['id']}/artifacts?name=ipa")["artifacts"]
            proof = rules.Proof(run["id"], run["run_number"], any(not ipa["expired"] for ipa in ipas))
            return proof, f"ya pasaron en la PR #{number} ({head[:7]}, mismo árbol que este commit)."
    return None, f"se pasan (ningún run de la PR #{number} para {head[:7]} terminó bien con todo lo que toca)."


def tree(sha):
    return api(f"git/commits/{sha}")["tree"]["sha"]


def main():
    plan, reason = push_plan() if os.environ["GITHUB_EVENT_NAME"] == "push" else pull_request_plan()
    outputs = plan.outputs()
    with open(os.environ["GITHUB_OUTPUT"], "a", encoding="utf-8") as file:
        file.writelines(f"{name}={value}\n" for name, value in outputs.items())
    summary("Tests", reason)
    summary("Jobs de macOS", ", ".join(sorted(plan.jobs)) or "ninguno")
    if plan.classes:
        summary("CI corto", ", ".join(plan.classes))
    if plan.publish == "pr":
        summary("App", f"se publica la .ipa de la PR, la compilación {plan.ipa_build}.")
    elif plan.publish:
        summary("App", "se compila y se publica.")
    print(outputs)


if __name__ == "__main__":
    main()
