"""Los casos de `ci_rules.py`. En el NAS y en el job `changes` del CI: python3 -m unittest discover -s scripts"""

import re
import unittest
from datetime import datetime, timezone
from pathlib import Path

import ci_rules as rules
from ci_rules import APP, EVERYTHING, INTEL_SIMULATOR, RELEASE, WATCH, Job, Proof

ROOT = Path(__file__).parent.parent
WORKFLOW = (ROOT / ".github/workflows/build.yml").read_text(encoding="utf-8")


class JobsForFilesTests(unittest.TestCase):
    def test_solo_documentacion_no_pide_mac(self):
        self.assertEqual(rules.jobs_for(["docs/paridad.md", "docs/pwa-tests-no-aplican.tsv", "CLAUDE.md"]), set())

    def test_solo_el_reloj(self):
        self.assertEqual(rules.jobs_for(["Watch/RestView.swift"]), {WATCH, RELEASE})
        self.assertEqual(rules.jobs_for(["WatchUITests/WatchScreenshotTests.swift", "README.md"]), {WATCH, RELEASE})

    def test_solo_el_iphone(self):
        self.assertEqual(rules.jobs_for(["App/Today/TodayView.swift", "UITests/HistoryTests.swift"]), {APP, RELEASE})
        self.assertEqual(rules.jobs_for(["Widgets/WorkoutLiveActivity.swift"]), {APP, RELEASE})

    def test_el_iphone_y_el_reloj(self):
        self.assertEqual(rules.jobs_for(["App/Today/TodayView.swift", "Watch/RestView.swift"]), EVERYTHING)

    def test_lo_que_comparten_pide_todo(self):
        for path in ("App/Shared/LookEnvironment.swift", "App/Assets.xcassets/AppIcon.appiconset/Contents.json", "UITests/Waiting.swift"):
            self.assertEqual(rules.jobs_for([path]), EVERYTHING, path)

    def test_paquete_proyecto_ci_y_desconocido_piden_todo(self):
        for path in (
            "Packages/GymCore/Sources/Domain/Plan.swift", "Packages/GymCore/NOTAS.md", "project.yml",
            "scripts/ci-start.sh", ".github/workflows/build.yml", "Entitlements/GymCompanion.entitlements",
            ".gitignore", "Nueva/Cosa.swift", "Apple/Cosa.swift",
        ):
            self.assertEqual(rules.jobs_for(["docs/x.md", path]), EVERYTHING, path)

    def test_un_md_dentro_de_la_app_cuenta_como_app(self):
        self.assertEqual(rules.jobs_for(["App/Ayuda.md"]), {APP, RELEASE})

    def test_sin_lista_todo(self):
        self.assertEqual(rules.jobs_for(None), EVERYTHING)

    def test_lo_compartido_con_el_reloj_es_lo_de_project_yml(self):
        targets = re.split(r"^  (?=\w+:$)", (ROOT / "project.yml").read_text(encoding="utf-8"), flags=re.MULTILINE)
        watch = [target for target in targets if target.startswith("GymCompanionWatch")]
        self.assertEqual(len(watch), 2)
        code = re.sub(r"#.*", "", "".join(watch))
        self.assertEqual(set(re.findall(r"\b(?:App|UITests)/[\w./]+", code)), set(rules.SHARED_WITH_WATCH))


class ShortClassesTests(unittest.TestCase):
    SOURCES = {
        "UITests/Waiting.swift": "extension XCUIElement {\n}\n",
        "UITests/ScreenshotTests.swift": "@MainActor\nfinal class ScreenshotTests: XCTestCase {\n}\n",
        "UITests/RoutinesScreenshotTests.swift": "final class RoutinesScreenshotTests: XCTestCase {\n}\n",
        "UITests/HistoryTests.swift": "// class DeMentiraTests\n@MainActor final class HistoryTests: XCTestCase {\n}\n",
        "UITests/WorkoutTests.swift": "final class WorkoutTests: XCTestCase {\n}\nclass WorkoutPage {\n}\n",
    }

    def test_las_que_cambian_y_todas_las_capturas(self):
        self.assertEqual(
            rules.short_classes(["UITests/HistoryTests.swift", "App/X.swift"], self.SOURCES),
            ["HistoryTests", "RoutinesScreenshotTests", "ScreenshotTests"],
        )

    def test_sin_tocar_uitests_solo_las_capturas(self):
        self.assertEqual(rules.short_classes(["App/X.swift"], self.SOURCES), ["RoutinesScreenshotTests", "ScreenshotTests"])

    def test_un_fichero_borrado_no_deja_su_clase(self):
        self.assertNotIn("ChartsTests", rules.short_classes(["UITests/ChartsTests.swift"], self.SOURCES))

    def test_sin_lista_todas(self):
        self.assertEqual(len(rules.short_classes(None, self.SOURCES)), 4)

    def test_encuentra_las_clases_de_verdad(self):
        """Cada `…Tests.swift` de UITests tiene la clase de su nombre."""
        for path in (ROOT / "UITests").rglob("*Tests.swift"):
            self.assertIn(path.stem, rules.test_classes(path.read_text(encoding="utf-8")))


class PullRequestPlanTests(unittest.TestCase):
    SOURCES = ShortClassesTests.SOURCES

    def outputs(self, base, head, files):
        return rules.plan_pull_request(base, head, files, self.SOURCES).outputs()

    def test_a_master_lo_que_toca_y_no_publica(self):
        out = self.outputs("master", "reloj", ["Watch/RestView.swift"])
        self.assertEqual((out["tests"], out["app"], out["watch"], out["release"]), ("true", "false", "true", "true"))
        self.assertEqual((out["parts"], out["publish"]), ("[]", ""))

    def test_la_app_en_tres_partes(self):
        self.assertEqual(self.outputs("master", "x", ["App/X.swift"])["parts"], '["1", "2", "3"]')

    def test_solo_docs_pasa_los_de_linux_sin_mac(self):
        for base in ("master", "rediseno"):
            out = self.outputs(base, "docs", ["docs/x.md"])
            self.assertEqual((out["tests"], out["app"], out["watch"], out["release"]), ("true", "false", "false", "false"))

    def test_a_rediseno_un_solo_job_de_mac(self):
        for path in ("App/X.swift", "Watch/X.swift", "Packages/GymCore/Package.swift"):
            out = self.outputs("rediseno", "rutinas", [path])
            self.assertEqual((out["app"], out["parts"]), ("true", '["corto"]'))
            self.assertEqual((out["watch"], out["release"]), ("false", "false"))
            self.assertEqual(out["classes"], "RoutinesScreenshotTests ScreenshotTests")

    def test_rediseno_a_master_todo_aunque_solo_cambien_docs(self):
        self.assertEqual(rules.plan_pull_request("master", "rediseno", ["docs/x.md"], {}).jobs, EVERYTHING)


class PushPlanTests(unittest.TestCase):
    PROOF = Proof(7, 350, True)

    def test_probado_publica_la_de_la_pr_sin_mac(self):
        out = rules.plan_push(EVERYTHING, self.PROOF, set()).outputs()
        self.assertEqual((out["tests"], out["app"], out["watch"], out["release"]), ("false",) * 4)
        self.assertEqual((out["publish"], out["ipa_run"], out["ipa_build"]), ("pr", "7", "350"))

    def test_probado_sin_ipa_compila_y_publica(self):
        plan = rules.plan_push(EVERYTHING, Proof(7, 350, False), set())
        self.assertEqual((plan.jobs, plan.publish, plan.ipa_run, plan.tests), ({RELEASE}, "tested", "", False))

    def test_probado_con_cachés_viejas_publica_y_las_renueva_en_un_job_cada_una(self):
        plan = rules.plan_push(EVERYTHING, self.PROOF, {APP, WATCH})
        self.assertEqual((plan.jobs, plan.parts, plan.publish, plan.tests), ({APP, WATCH}, ("cache",), "pr", False))

    def test_el_simulador_de_intel_se_prepara_sin_compilar_la_app(self):
        plan = rules.plan_push(EVERYTHING, self.PROOF, {INTEL_SIMULATOR})
        self.assertEqual((plan.outputs()["intel_simulator"], plan.outputs()["app"], plan.parts), ("true", "false", ()))
        self.assertEqual(rules.plan_push(EVERYTHING, None, set()).outputs()["intel_simulator"], "false")

    def test_solo_docs_ni_mac_ni_publica(self):
        plan = rules.plan_push(frozenset(), self.PROOF, set())
        self.assertEqual((plan.jobs, plan.publish, plan.tests), (set(), "", False))
        plan = rules.plan_push(frozenset(), None, set())
        self.assertEqual((plan.jobs, plan.publish, plan.tests), (set(), "", True))

    def test_sin_probar_pasa_lo_que_toca_y_publica_lo_suyo(self):
        plan = rules.plan_push(frozenset({WATCH, RELEASE}), None, set())
        self.assertEqual((plan.jobs, plan.parts, plan.publish, plan.tests), ({WATCH, RELEASE}, (), "run", True))
        self.assertEqual(rules.plan_push(EVERYTHING, None, set()).parts, rules.PARTS)


class CoversTests(unittest.TestCase):
    FULL = ("core-linux", "pwa-tests", "app (1)", "app (2)", "app (3)", "watch", "release-build", "capturas")

    def run_with(self, *names, **others):
        return [{"name": name, "conclusion": "success"} for name in names] + [
            {"name": name.replace("_", "-"), "conclusion": conclusion} for name, conclusion in others.items()
        ]

    def test_un_run_completo_vale_para_todo(self):
        for needed in (EVERYTHING, {WATCH, RELEASE}, set()):
            self.assertTrue(rules.covers(needed, self.run_with(*self.FULL)))

    def test_uno_de_solo_el_reloj_no_vale_para_la_app(self):
        jobs = self.run_with("core-linux", "pwa-tests", "watch", "release-build", app="skipped")
        self.assertTrue(rules.covers({WATCH, RELEASE}, jobs))
        self.assertFalse(rules.covers(EVERYTHING, jobs))

    def test_uno_de_solo_docs_vale_solo_para_docs(self):
        jobs = self.run_with("core-linux", "pwa-tests", app="skipped", watch="skipped", release_build="skipped")
        self.assertTrue(rules.covers(set(), jobs))
        self.assertFalse(rules.covers({APP, RELEASE}, jobs))

    def test_el_ci_corto_no_vale_para_master(self):
        self.assertFalse(rules.covers({APP, RELEASE}, self.run_with("core-linux", "pwa-tests", "app (corto)", "capturas")))

    def test_falta_una_parte(self):
        jobs = [job for job in self.run_with(*self.FULL) if job["name"] != "app (2)"]
        self.assertFalse(rules.covers(EVERYTHING, jobs))

    def test_sin_los_de_linux_no_vale(self):
        self.assertFalse(rules.covers(set(), self.run_with("core-linux", pwa_tests="skipped")))


class StaleCachesTests(unittest.TestCase):
    NOW = datetime(2026, 12, 27, 12, tzinfo=timezone.utc)

    def caches(self, **changes):
        """Las de master al día, como las da GitHub; con `clave=None` falta y con `clave=(…)` cambia."""
        base = {
            "app": ("app-debug-aaa", "refs/heads/master", "2026-12-25T14:47:22.576861Z"),
            "watch": ("watch-debug-intel-bbb", "refs/heads/master", "2026-12-25T13:36:23.448072Z"),
            "release": ("app-release-intel-bbb", "refs/heads/master", "2026-12-25T13:25:03.517518Z"),
            "iphone": ("sim-iphone-iPhone-17-Pro-23E254a-17F113-v1", "refs/heads/master", "2026-12-22T22:46:34.583497Z"),
            "intel": ("sim-intel-iphone-iPhone-17-Pro-23E254a-17F113-v1", "refs/heads/master", "2026-12-23T10:00:00Z"),
        } | changes
        return [dict(zip(("key", "ref", "created_at"), cache)) for cache in base.values() if cache]

    def stale(self, caches, changed=lambda commit: ["App/X.swift", ".github/workflows/build.yml"]):
        return rules.stale_caches(caches, self.NOW, changed)

    def test_al_dia_ninguna(self):
        self.assertEqual(self.stale(self.caches()), set())

    def test_la_que_falta(self):
        self.assertEqual(self.stale(self.caches(release=None)), {RELEASE})
        self.assertEqual(self.stale(self.caches(iphone=None)), {APP})
        self.assertEqual(self.stale(self.caches(intel=None)), {INTEL_SIMULATOR})
        self.assertEqual(self.stale([]), EVERYTHING | {INTEL_SIMULATOR})

    def test_las_de_una_pr_no_sirven_a_master(self):
        pr = ("watch-debug-intel-ccc", "refs/pull/127/merge", "2026-12-27T10:00:00Z")
        self.assertEqual(self.stale(self.caches(watch=pr)), {WATCH})

    def test_las_de_arm_no_sirven_a_intel(self):
        arm = ("watch-debug-ccc", "refs/heads/master", "2026-12-27T10:00:00Z")
        self.assertEqual(self.stale(self.caches(watch=arm)), {WATCH})

    def test_son_las_que_guarda_el_workflow(self):
        for prefix in rules.BUILD_CACHES.values():
            self.assertIn(f"key: {prefix}${{{{ github.sha }}}}\n", WORKFLOW)
            self.assertIn(f"restore-keys: {prefix}\n", WORKFLOW)

    def test_de_mas_de_cinco_dias(self):
        self.assertEqual(self.stale(self.caches(app=("app-debug-aaa", "refs/heads/master", "2026-12-22T11:59:00Z"))), {APP})
        self.assertEqual(self.stale(self.caches(app=("app-debug-aaa", "refs/heads/master", "2026-12-22T12:01:00Z"))), set())

    def test_cambia_la_compilacion_desde_su_commit(self):
        changed = {"aaa": ["project.yml"], "bbb": ["Watch/X.swift"]}.get
        self.assertEqual(self.stale(self.caches(), changed), {APP})

    def test_su_commit_no_esta(self):
        self.assertEqual(self.stale(self.caches(), lambda commit: None), EVERYTHING)

    def test_una_pr_ha_estrenado_otro_xcode(self):
        new = {"key": "sim-iphone-iPhone-17-Pro-23F1-17G1-v1", "ref": "refs/pull/130/merge", "created_at": "2026-12-27T09:00:00Z"}
        self.assertEqual(self.stale(self.caches() + [new]), {APP})
        self.assertEqual(self.stale(self.caches() + [new, new | {"ref": "refs/heads/master"}]), set())
        intel = new | {"key": "sim-intel-iphone-iPhone-17-Pro-23F1-17G1-v1"}
        self.assertEqual(self.stale(self.caches() + [intel]), {INTEL_SIMULATOR})


# Anotaciones de runs de diciembre de 2026, tal como las da GitHub.
LOST = (
    "The job was not acquired by Runner of type hosted even after multiple attempts",
    "Due to capacity constraints, jobs targeting macOS arm64 runners may experience longer queue times.",
)
PUSHED = (
    "Canceling since a higher priority waiting request for build-refs/pull/125/merge exists",
    "Due to capacity constraints, jobs targeting macOS arm64 runners may experience longer queue times.",
)
TIMEOUT = (
    "The job has exceeded the maximum execution time of 30m0s",
    "The operation was canceled.",
    "Due to capacity constraints, jobs targeting macOS arm64 runners may experience longer queue times.",
)
FAILED = ("Process completed with exit code 65.", LOST[1])

NOT_STARTED = ("Los tests no han llegado a empezar: el simulador no ha respondido a tiempo", FAILED[0])

OK = Job("core-linux", "success", True)
SKIPPED = Job("publish", "skipped", False)


def lost(name):
    return Job(name, "cancelled", False, LOST)


class RerunTests(unittest.TestCase):
    def rerun(self, *jobs, attempt=1, is_current=True):
        return rules.rerun_decision(attempt, is_current, jobs)[0]

    def test_sin_maquina_se_repite(self):
        self.assertTrue(self.rerun(OK, SKIPPED, lost("watch"), lost("release-build")))

    def test_sin_simulador_se_repite(self):
        stuck = Job("app (1)", "failure", True, NOT_STARTED)
        self.assertTrue(self.rerun(OK, stuck))
        self.assertTrue(self.rerun(OK, stuck, lost("app (2)")))
        self.assertFalse(self.rerun(OK, stuck, Job("app (2)", "failure", True, FAILED)))

    def test_la_anotacion_es_la_que_deja_el_script(self):
        script = (ROOT / "scripts/ci-xcodebuild.sh").read_text(encoding="utf-8")
        self.assertIn(f"::error::{rules.TESTS_NOT_STARTED}", script)

    def test_un_test_caido_nunca(self):
        failed = Job("app (1)", "failure", True, FAILED)
        self.assertFalse(self.rerun(OK, failed))
        self.assertFalse(self.rerun(OK, failed, lost("watch")))

    def test_el_job_que_agota_su_tiempo_no(self):
        self.assertFalse(self.rerun(lost("watch"), Job("app (2)", "cancelled", True, TIMEOUT)))

    def test_un_run_cancelado_por_un_push_no(self):
        self.assertFalse(self.rerun(Job("app (1)", "cancelled", False, PUSHED), Job("publish", "cancelled", False)))
        self.assertFalse(self.rerun(lost("watch"), Job("app (1)", "cancelled", False, PUSHED)))

    def test_los_que_dependen_de_uno_caido_no_lo_impiden(self):
        self.assertTrue(self.rerun(lost("app (1)"), Job("publish", "cancelled", False), Job("capturas", "cancelled", False)))

    def test_publicar_que_falla_si_lo_impide(self):
        self.assertFalse(self.rerun(lost("app (cache)"), Job("publish-from-pr", "failure", True, ("exit code 1",))))

    def test_cancelado_sin_explicacion_no(self):
        self.assertFalse(self.rerun(lost("watch"), Job("app (1)", "cancelled", False)))

    def test_nada_caido_no(self):
        self.assertFalse(self.rerun(OK, SKIPPED))

    def test_cuatro_intentos_como_mucho(self):
        self.assertTrue(self.rerun(lost("watch"), attempt=3))
        self.assertFalse(self.rerun(lost("watch"), attempt=4))

    def test_el_iphone_a_intel_a_la_segunda(self):
        thresholds = {int(number) for number in re.findall(r"github\.run_attempt > (\d+)", WORKFLOW)}
        self.assertEqual(thresholds, {1})  # la máquina y su tiempo máximo, a la vez

    def test_un_commit_que_ya_no_es_el_ultimo_no(self):
        self.assertFalse(self.rerun(lost("watch"), is_current=False))


if __name__ == "__main__":
    unittest.main()
