import json
import pathlib
import unittest


REPO_ROOT = pathlib.Path(__file__).resolve().parents[1]
MANIFEST_PATH = REPO_ROOT / "windows" / "manifest.json"
CURATED_SKILLS_PATH = REPO_ROOT / "skills" / "curated-list.json"
PROJECT_SKILL_PATH = (
    REPO_ROOT / ".codex" / "skills" / "windows-codex-bootstrap" / "SKILL.md"
)


class BootstrapRepoTests(unittest.TestCase):
    def setUp(self):
        self.manifest = json.loads(MANIFEST_PATH.read_text())
        self.curated = json.loads(CURATED_SKILLS_PATH.read_text())

    def test_manifest_handlers_exist(self):
        for module in self.manifest["modules"]:
            handler = REPO_ROOT / module["handler"]
            self.assertTrue(handler.exists(), f"missing handler: {handler}")

    def test_manifest_dependencies_reference_real_modules(self):
        module_ids = {module["id"] for module in self.manifest["modules"]}
        for module in self.manifest["modules"]:
            for dependency in module.get("dependsOn", []):
                self.assertIn(
                    dependency, module_ids, f"unknown dependency: {dependency}"
                )

    def test_feishu_disabled_by_default(self):
        feishu = next(
            module for module in self.manifest["modules"] if module["id"] == "06-feishu"
        )
        self.assertFalse(feishu["enabled"])

    def test_success_criteria_reference_known_modules(self):
        module_ids = {module["id"] for module in self.manifest["modules"]}
        for group in ("core", "full"):
            for item in self.manifest["successCriteria"][group]:
                module_id = item.split(":", 1)[0]
                self.assertIn(
                    module_id, module_ids, f"unknown success criteria module: {item}"
                )

    def test_curated_skills_shape(self):
        self.assertEqual(self.curated["schemaVersion"], "1.0")
        self.assertGreater(len(self.curated["sources"]), 0)
        for source in self.curated["sources"]:
            self.assertTrue(source["items"], f"source {source['id']} has no items")

    def test_project_skill_exists(self):
        self.assertTrue(PROJECT_SKILL_PATH.exists())


if __name__ == "__main__":
    unittest.main()
