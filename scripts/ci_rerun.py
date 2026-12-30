#!/usr/bin/env python3
"""Repite los jobs caídos de un run de build.yml si se quedaron sin máquina o sin simulador
(`ci_rules.rerun_decision`).
Lo llama rerun.yml al acabar mal un run, con RUN_ID."""

import os

import ci_rules as rules
from ci_github import api, run_jobs, summary


def is_current(run):
    """Si el commit del run sigue siendo el último: de una PR abierta o de su rama. Repetir uno viejo gasta
    máquinas y cancelaría el del commit nuevo (la concurrencia de build.yml)."""
    branch = run["head_branch"]
    if run["event"] == "pull_request":
        owner = run["head_repository"]["owner"]["login"]
        return any(pr["head"]["sha"] == run["head_sha"] for pr in api(f"pulls?state=open&head={owner}:{branch}"))
    return api(f"branches/{branch}")["commit"]["sha"] == run["head_sha"]


def job(data):
    fell = data["conclusion"] not in ("success", "skipped")
    notes = api(f"check-runs/{data['id']}/annotations?per_page=100") if fell else []
    return rules.Job(data["name"], data["conclusion"], bool(data["steps"]), tuple(note["message"] for note in notes))


def main():
    run = api(f"actions/runs/{os.environ['RUN_ID']}")
    if run["status"] != "completed":
        summary("No se repite", "ya se está repitiendo")
        return
    again, reason = rules.rerun_decision(run["run_attempt"], is_current(run), [job(data) for data in run_jobs(run["id"])])
    if again:
        api(f"actions/runs/{run['id']}/rerun-failed-jobs", method="POST")
    summary("Se repite" if again else "No se repite", f"{reason}. {run['html_url']}")


if __name__ == "__main__":
    main()
