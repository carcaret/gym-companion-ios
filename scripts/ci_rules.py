"""Las reglas del CI: qué jobs le tocan a cada cambio, qué run da por probado un commit, cuándo hay que
renovar las cachés de master y cuándo se repite un run en el que no llegaron a correr los tests.

Aquí solo se decide, sin hablar con nadie: quien pregunta a git y a GitHub son `ci_changes.py` (el job
`changes` de build.yml) y `ci_rerun.py` (rerun.yml). Casos en `test_ci_rules.py`.
"""

import re
from dataclasses import dataclass, field
from datetime import datetime, timedelta

# --- Qué le toca a cada cambio ---------------------------------------------------------------------

APP, WATCH, RELEASE = "app", "watch", "release"
EVERYTHING = frozenset({APP, WATCH, RELEASE})
# Solo en master: prepara el simulador del iPhone que usan los tests cuando van a un Mac Intel.
INTEL_SIMULATOR = "intel_simulator"

# Las partes de los tests de UI del iPhone (ci-ui-selection.sh).
PARTS = ("1", "2", "3")
# La única parte del CI corto y la que solo compila, para renovar la caché de master.
SHORT_PART, CACHE_PART = "corto", "cache"

# La rama del rediseño (#128): sus PR pasan el CI corto y, al ir ella a master, el completo entero.
SHORT_BRANCH = "rediseno"

# Lo del iPhone que también compilan el reloj o sus tests. Un test lo compara con project.yml.
SHARED_WITH_WATCH = (
    "App/Assets.xcassets",
    "App/Demo/DemoData.swift",
    "App/Shared/AccessibilityID.swift",
    "App/Shared/BodyFigure.swift",
    "App/Shared/ExerciseThumbnail.swift",
    "App/Shared/LaunchArgument.swift",
    "App/Shared/LookEnvironment.swift",
    "App/Shared/PresentationBinding.swift",
    "App/Shared/ScaledFont.swift",
    "UITests/Capture.swift",
    "UITests/Waiting.swift",
)


def jobs_for_file(path):
    """Los jobs de macOS que prueban un fichero. Lo que no se conoce, todos."""
    if any(path == shared or path.startswith(shared + "/") for shared in SHARED_WITH_WATCH):
        return EVERYTHING
    folder = path.split("/")[0] if "/" in path else ""
    if folder in ("App", "UITests", "Widgets"):
        return frozenset({APP, RELEASE})
    if folder in ("Watch", "WatchUITests"):
        return frozenset({WATCH, RELEASE})
    if folder == "docs" or (path.endswith(".md") and folder != "Packages"):
        return frozenset()
    return EVERYTHING


def jobs_for(files):
    """Los jobs de macOS que tocan a unos ficheros. Sin lista (`None`: no se ha podido sacar), todos."""
    if files is None:
        return EVERYTHING
    return frozenset().union(*(jobs_for_file(path) for path in files))


def test_classes(source):
    """Las clases de tests de un fichero de UITests."""
    return re.findall(r"^[ \t]*(?:(?:@\w+|final|public|open)[ \t]+)*class[ \t]+(\w+Tests)\b", source, re.MULTILINE)


def short_classes(files, sources):
    """Las clases que corre el CI corto: las capturas (`…ScreenshotTests`, estén en el fichero que
    estén) y las de los ficheros de UITests que cambian. `sources` son los que hay tras el cambio
    (ruta: contenido), así que una clase borrada no sale."""
    changed = set(sources if files is None else files)
    return sorted(
        name
        for path, source in sources.items()
        for name in test_classes(source)
        if path in changed or name.endswith("ScreenshotTests")
    )


# --- El plan de un run -----------------------------------------------------------------------------


@dataclass(frozen=True)
class Proof:
    """El run de la PR que ya probó este mismo árbol y, si GitHub la guarda, su .ipa."""

    run_id: int
    run_number: int
    has_ipa: bool


@dataclass(frozen=True)
class Plan:
    """Lo que hace un run. Las salidas del job `changes`, de las que cuelgan todos los demás."""

    tests: bool  # si se pasan los tests; si no, los jobs de macOS solo compilan, para la caché
    jobs: frozenset
    parts: tuple = ()
    classes: tuple = ()
    publish: str = ""  # "run" (lo de este run), "tested" (compilar y publicar), "pr" (la .ipa de la PR)
    ipa_run: str = ""
    ipa_build: str = ""

    def outputs(self):
        return {
            "tests": _flag(self.tests),
            "app": _flag(APP in self.jobs),
            "watch": _flag(WATCH in self.jobs),
            "release": _flag(RELEASE in self.jobs),
            "intel_simulator": _flag(INTEL_SIMULATOR in self.jobs),
            "parts": "[" + ", ".join(f'"{part}"' for part in self.parts) + "]",
            "classes": " ".join(self.classes),
            "publish": self.publish,
            "ipa_run": self.ipa_run,
            "ipa_build": self.ipa_build,
        }


def _flag(value):
    return "true" if value else "false"


def plan_pull_request(base, head, files, sources):
    """El plan de una PR de `head` a `base` que cambia `files`."""
    if base == SHORT_BRANCH:
        if not jobs_for(files):
            return Plan(tests=True, jobs=frozenset())
        return Plan(tests=True, jobs=frozenset({APP}), parts=(SHORT_PART,), classes=tuple(short_classes(files, sources)))
    jobs = EVERYTHING if head == SHORT_BRANCH else jobs_for(files)
    return Plan(tests=True, jobs=jobs, parts=PARTS if APP in jobs else ())


def plan_push(needed, proof, stale):
    """El plan de un push a master. `needed` son los jobs que le tocan a lo que cambia desde la última
    app publicada; `proof`, el run de la PR que ya los pasó (o `None`); `stale`, los que tienen la caché
    por renovar."""
    publishes = RELEASE in needed
    if proof is None:
        return Plan(tests=True, jobs=needed, parts=PARTS if APP in needed else (), publish="run" if publishes else "")
    jobs = frozenset(stale)
    publish = ""
    if publishes:
        publish = "pr" if proof.has_ipa else "tested"
    if publish == "tested":
        jobs |= {RELEASE}
    return Plan(
        tests=False,
        jobs=jobs,
        parts=(CACHE_PART,) if APP in jobs else (),
        publish=publish,
        ipa_run=str(proof.run_id) if publish == "pr" else "",
        ipa_build=str(proof.run_number) if publish == "pr" else "",
    )


def covers(needed, run_jobs):
    """¿Probó un run lo que hace falta? `run_jobs` son sus jobs (`name` y `conclusion`). Un job saltado no
    prueba nada, y el del CI corto se llama de otra manera."""
    names = {"core-linux", "pwa-tests"}
    if APP in needed:
        names |= {f"app ({part})" for part in PARTS}
    if WATCH in needed:
        names.add("watch")
    if RELEASE in needed:
        names.add("release-build")
    return names <= {job["name"] for job in run_jobs if job["conclusion"] == "success"}


# --- Las cachés de master --------------------------------------------------------------------------

# Medido en diciembre de 2026: con una caché de 4 días la app compila en lo mismo (130-270 s) que con una
# del día (110-350 s); sin caché, en 300-560 s. GitHub borra las que llevan 7 días sin usarse: con 5 se
# renuevan antes.
CACHE_MAX_AGE = timedelta(days=5)

# El job que renueva cada caché: las de la compilación (acaban en el commit) y las del simulador del iPhone
# (acaban en la versión de Xcode). El reloj y la release se compilan en un Mac Intel; el simulador del reloj no
# lleva caché.
BUILD_CACHES = {APP: "app-debug-", WATCH: "watch-debug-intel-", RELEASE: "app-release-intel-"}
SIMULATOR_CACHES = {APP: "sim-iphone-", INTEL_SIMULATOR: "sim-intel-iphone-"}

# Lo que, si cambia, deja sin valor lo compilado.
BUILD_FILES = frozenset({
    "project.yml",
    "scripts/ci-xcodebuild.sh",
    "scripts/ci-xcodegen.sh",
    "scripts/restore-mtimes.sh",
})

MASTER = "refs/heads/master"


def stale_caches(caches, now, changed_since):
    """Los jobs cuya caché de master hay que renovar. `caches` son las del repositorio (`key`, `ref`,
    `created_at`); `changed_since(commit)`, los ficheros que han cambiado desde un commit o `None`."""
    builds = {job for job, prefix in BUILD_CACHES.items() if _stale_build(caches, prefix, now, changed_since)}
    simulators = {job for job, prefix in SIMULATOR_CACHES.items() if _stale_simulator(caches, prefix)}
    return frozenset(builds | simulators)


def _stale_build(caches, prefix, now, changed_since):
    newest = _newest(cache for cache in caches if cache["ref"] == MASTER and cache["key"].startswith(prefix))
    if newest is None or now - _date(newest["created_at"]) > CACHE_MAX_AGE:
        return True
    changed = changed_since(newest["key"].removeprefix(prefix))
    return changed is None or not BUILD_FILES.isdisjoint(changed)


def _stale_simulator(caches, prefix):
    """El último simulador guardado lo deja quien no lo encuentra: si es de una PR y master no lo tiene, el
    runner ha cambiado de Xcode."""
    simulators = [cache for cache in caches if cache["key"].startswith(prefix)]
    newest = _newest(simulators)
    return newest is None or all(cache["key"] != newest["key"] for cache in simulators if cache["ref"] == MASTER)


def _newest(caches):
    return max(caches, key=lambda cache: _date(cache["created_at"]), default=None)


def _date(text):
    return datetime.fromisoformat(text.replace("Z", "+00:00"))


# --- Repetir un run en el que no llegaron a correr los tests ---------------------------------------

MAX_ATTEMPTS = 4
NO_MACHINE = "The job was not acquired by Runner of type hosted"
# Lo anota ci-xcodebuild.sh cuando el simulador no responde y no ha corrido ningún test.
TESTS_NOT_STARTED = "Los tests no han llegado a empezar"
# Los que solo recogen lo de otros: si no llegan a empezar, es por ellos.
DEPENDENT_JOBS = frozenset({"capturas", "publish", "publish-tested", "publish-from-pr"})


@dataclass(frozen=True)
class Job:
    """Un job del último intento de un run, con los textos de sus anotaciones."""

    name: str
    conclusion: str
    started: bool  # si llegó a ejecutar algún paso
    annotations: tuple = field(default=())

    @property
    def fell(self):
        return self.conclusion not in ("success", "skipped", "neutral")

    @property
    def without_machine(self):
        return (
            self.conclusion == "cancelled"
            and not self.started
            and any(NO_MACHINE in text for text in self.annotations)
        )

    @property
    def without_tests(self):
        return self.conclusion == "failure" and any(TESTS_NOT_STARTED in text for text in self.annotations)

    @property
    def dragged(self):
        return self.name in DEPENDENT_JOBS and self.conclusion == "cancelled" and not self.started and not self.annotations


def rerun_decision(attempt, is_current, jobs):
    """¿Se repiten los jobs caídos? Devuelve (sí o no, el motivo). Solo si todos se quedaron sin
    máquina o sin que el simulador empezara los tests: un test que falla, un job que agota su tiempo o un run
    cancelado por un push nuevo no se repiten."""
    if attempt >= MAX_ATTEMPTS:
        return False, f"ya van {attempt} intentos (el tope es {MAX_ATTEMPTS})"
    if not is_current:
        return False, "ya no es el último commit de su rama, o su PR está cerrada"
    lost = [job.name for job in jobs if job.without_machine or job.without_tests]
    others = [job.name for job in jobs if job.fell and job.name not in lost and not job.dragged]
    if others:
        return False, f"no es solo falta de máquina o de simulador: {', '.join(others)}"
    if not lost:
        return False, "a ningún job le ha faltado la máquina o el simulador"
    return True, f"sin máquina o sin simulador: {', '.join(lost)} (intento {attempt} de {MAX_ATTEMPTS})"
