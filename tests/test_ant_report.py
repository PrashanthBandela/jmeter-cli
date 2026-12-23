import re
import shutil
import subprocess
import tempfile
import unittest
import xml.etree.ElementTree as ET
from pathlib import Path


ROOT = Path(__file__).resolve().parents[1]


class AntReportTests(unittest.TestCase):
    def test_each_plan_writes_a_separate_full_xml_result(self):
        plans = sorted((ROOT / "src" / "test" / "jmeter").glob("*.jmx"))
        self.assertEqual(len(plans), 5)
        for plan in plans:
            with self.subTest(plan=plan.name):
                writers = ET.parse(plan).findall(".//ResultCollector[@guiclass='SimpleDataWriter']")
                self.assertEqual(len(writers), 1)
                self.assertEqual(
                    writers[0].find("./stringProp[@name='filename']").text,
                    "${__P(JtlPath,)}" + plan.stem + ".jtl",
                )
                config = writers[0].find("./objProp/value")
                for field in ("xml", "assertions", "requestHeaders", "responseHeaders",
                              "samplerData", "responseData", "subresults"):
                    self.assertEqual(config.find(field).text, "true", field)

    def test_report_includes_failures_from_later_samples(self):
        ant = shutil.which("ant")
        self.assertIsNotNone(ant, "Apache Ant is required to test the report")
        with tempfile.TemporaryDirectory() as directory:
            output = Path(directory)
            assets = ROOT / "report"
            for name in ("build.xml", "jmeter-results-detail-report_21.xsl",
                         "xalan-2.7.3.jar", "serializer-2.7.3.jar",
                         "expand.png", "collapse.png"):
                shutil.copy(assets / name, output / name)
            (output / "sample.jtl").write_text(
                '<?xml version="1.0" encoding="UTF-8"?>'
                '<testResults version="1.2">'
                '<httpSample lb="same &amp; label" s="true" t="10" tn="thread"/>'
                '<httpSample lb="same &amp; label" s="false" t="20" tn="thread" rc="500" rm="Error">'
                '<assertionResult><failure>true</failure><error>false</error>'
                '<failureMessage>later assertion failed</failureMessage></assertionResult>'
                '<requestHeader>Request header</requestHeader>'
                '<responseHeader>Response header</responseHeader>'
                '<responseData>Response body &lt;script&gt;bad&lt;/script&gt;</responseData></httpSample>'
                '<httpSample lb="same &amp; label" s="false" t="30" tn="thread" rc="503" rm="Unavailable"/>'
                '</testResults>',
                encoding="utf-8",
            )
            subprocess.run(
                [ant, "-Dtest=sample", "-Dshow-data=y"], cwd=output,
                check=True, capture_output=True, text=True,
            )
            report = (output / "sample.html").read_text(encoding="utf-8")
            for expected in ("later assertion failed", "503", "Unavailable",
                             "Request header", "Response header", "Response body"):
                self.assertIn(expected, report)
            self.assertIn("503 Unavailable", report)
            self.assertIn("same &amp; label #1", report)
            self.assertIn("same &amp; label #2", report)
            self.assertIn("Response: 503 Unavailable", report)
            self.assertIn("Thread: thread", report)
            self.assertNotIn("Sample 1", report)
            self.assertIn("&lt;script&gt;bad&lt;/script&gt;", report)
            self.assertNotIn("<script>bad</script>", report)
            self.assertEqual(report.count('<details class="case">'), 1)
            self.assertEqual(
                re.findall(r'<span class="metric-value">\s*(.*?)\s*</span>', report),
                ["3", "33.33%", "2", "20 ms", "10 ms", "30 ms"],
            )

            (output / "empty.jtl").write_text("<testResults/>", encoding="utf-8")
            subprocess.run(
                [ant, "-Dtest=empty"], cwd=output,
                check=True, capture_output=True, text=True,
            )
            empty_report = (output / "empty.html").read_text(encoding="utf-8")
            self.assertIn("No samples were recorded", empty_report)
            self.assertNotIn("NaN", empty_report)

            (output / "single.jtl").write_text(
                '<testResults><httpSample lb="List customers" s="true" t="1"/></testResults>',
                encoding="utf-8",
            )
            subprocess.run(
                [ant, "-Dtest=single"], cwd=output,
                check=True, capture_output=True, text=True,
            )
            single_report = (output / "single.html").read_text(encoding="utf-8")
            self.assertIn('<span class="sample-title">List customers</span>', single_report)
            self.assertNotIn("List customers #1", single_report)


if __name__ == "__main__":
    unittest.main()
