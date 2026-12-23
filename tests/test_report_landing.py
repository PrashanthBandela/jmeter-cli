import shutil
import subprocess
import sys
import tempfile
import textwrap
import unittest
from html.parser import HTMLParser
from pathlib import Path
from urllib.parse import unquote


ROOT = Path(__file__).resolve().parents[1]


class LinkParser(HTMLParser):
    def __init__(self):
        super().__init__()
        self.links = []

    def handle_starttag(self, tag, attrs):
        if tag == "a":
            self.links.append(dict(attrs)["href"])


class ReportLandingTests(unittest.TestCase):
    def setUp(self):
        self.directory = tempfile.TemporaryDirectory()
        self.addCleanup(self.directory.cleanup)
        self.root = Path(self.directory.name)
        (self.root / "report").mkdir()
        shutil.copy(ROOT / "report" / "index-template.html", self.root / "report")

    def prepare_site(self):
        workflow = (ROOT / ".github" / "workflows" / "jmeter-tests.yml").read_text(encoding="utf-8")
        code = workflow.split("python - <<'PY'\n", 1)[1].split("\n          PY", 1)[0]
        return subprocess.run(
            [sys.executable, "-c", textwrap.dedent(code)],
            cwd=self.root, capture_output=True, text=True,
        )

    def test_links_both_report_types_and_excludes_raw_assets(self):
        dashboard = self.root / "target" / "jmeter" / "reports" / "orders & vendors"
        dashboard.mkdir(parents=True)
        (dashboard / "index.html").write_text("<html><body>dashboard</body></html>", encoding="utf-8")
        nested = dashboard / "content" / "pages"
        nested.mkdir(parents=True)
        (nested / "response.html").write_text(
            '<html><body class="dashboard">response</body></html>', encoding="utf-8",
        )
        ant = self.root / "target" / "jmeter" / "ant-reports"
        ant.mkdir(parents=True)
        (ant / "orders & vendors.html").write_text("<html><body>ant report</body></html>", encoding="utf-8")
        (ant / "results.jtl").write_text("raw results", encoding="utf-8")
        (ant / "expand.png").write_bytes(b"image")

        result = self.prepare_site()
        self.assertEqual(result.returncode, 0, result.stderr)
        page = (self.root / "site" / "index.html").read_text(encoding="utf-8")
        self.assertIn("Orders &amp; Vendors", page)
        parser = LinkParser()
        parser.feed(page)
        self.assertEqual(len(parser.links), 2)
        self.assertTrue(all((self.root / "site" / unquote(href)).is_file() for href in parser.links))
        self.assertTrue((self.root / "site" / "ant-reports" / "expand.png").is_file())
        self.assertFalse((self.root / "site" / "ant-reports" / "results.jtl").exists())
        for path in ("orders & vendors/index.html", "orders & vendors/content/pages/response.html",
                     "ant-reports/orders & vendors.html"):
            page_path = self.root / "site" / path
            report_parser = LinkParser()
            report_parser.feed(page_path.read_text(encoding="utf-8"))
            self.assertEqual(len(report_parser.links), 1)
            self.assertEqual((page_path.parent / report_parser.links[0]).resolve(),
                             (self.root / "site" / "index.html").resolve())
        self.assertNotIn("Back to reports", (dashboard / "index.html").read_text(encoding="utf-8"))

    def test_handles_missing_report_type_and_no_reports(self):
        result = self.prepare_site()
        self.assertNotEqual(result.returncode, 0)
        self.assertIn("No JMeter dashboards or Ant reports were generated", result.stderr)

        ant = self.root / "target" / "jmeter" / "ant-reports"
        ant.mkdir(parents=True)
        (ant / "products.html").write_text("<html><body>ant report</body></html>", encoding="utf-8")
        result = self.prepare_site()
        self.assertEqual(result.returncode, 0, result.stderr)
        page = (self.root / "site" / "index.html").read_text(encoding="utf-8")
        self.assertIn("No dashboard reports were generated for this run", page)
        self.assertIn("ant-reports/products.html", page)

    def test_invalid_report_fails_instead_of_publishing_without_navigation(self):
        ant = self.root / "target" / "jmeter" / "ant-reports"
        ant.mkdir(parents=True)
        (ant / "broken.html").write_text("<html>missing body</html>", encoding="utf-8")
        result = self.prepare_site()
        self.assertNotEqual(result.returncode, 0)
        self.assertIn("has no body element", result.stderr)


if __name__ == "__main__":
    unittest.main()
