<h1 align="center">Fruit Shop API JMeter Framework</h1>

<p align="center"><strong>API checks. Reusable test plans. Actionable results.</strong></p>

<p align="center">
  A Maven and JMeter framework for testing the
  <a href="https://api.predic8.de/api-docs/ui/fruit-shop-api-v2-2-0">Predic8 Fruit Shop API</a>.
</p>

<p align="center">
  <img alt="Java 17" src="https://img.shields.io/badge/Java-17-orange">
  <img alt="JMeter 5.6.3" src="https://img.shields.io/badge/JMeter-5.6.3-blue">
  <img alt="Maven 3.9 or later" src="https://img.shields.io/badge/Build-Maven%203.9%2B-C71A36">
  <img alt="JMeter Maven plugin 3.8.0" src="https://img.shields.io/badge/JMeter%20Maven%20plugin-3.8.0-green">
  <img alt="OpenAPI 3.0.3" src="https://img.shields.io/badge/OpenAPI-3.0.3-6BA539">
  <a href="https://github.com/PrashanthBandela/jmeter-cli/actions/workflows/jmeter-tests.yml"><img alt="JMeter tests" src="https://github.com/PrashanthBandela/jmeter-cli/actions/workflows/jmeter-tests.yml/badge.svg"></a>
  <a href="https://prashanthbandela.github.io/jmeter-cli/"><img alt="GitHub Pages report" src="https://img.shields.io/badge/GitHub%20Pages-Report-222?logo=github"></a>
</p>

## [VIEW THE LIVE JMETER DASHBOARDS](https://prashanthbandela.github.io/jmeter-cli/)

[![View JMeter dashboards](https://img.shields.io/badge/VIEW_LIVE-JMETER_DASHBOARDS-D22128?style=for-the-badge&logo=githubpages&logoColor=white)](https://prashanthbandela.github.io/jmeter-cli/)

## Prerequisites

- Network access to Maven repositories and `https://api.predic8.de`, or a configured test environment.

The upstream OpenAPI document is checked in as [`fruit-shop-api-v2-2-0.yaml`](fruit-shop-api-v2-2-0.yaml); it is a snapshot, not a local Swagger server.

## Software used and installation

| Software | What it does here | Install |
| --- | --- | --- |
| Java 17 JDK | Runs Maven and JMeter. | Download a JDK from [Eclipse Temurin](https://adoptium.net/temurin/releases/) and configure `JAVA_HOME` and `PATH`. |
| Apache Maven 3.9+ | Resolves dependencies, runs the test plans, and builds reports. | Follow the [Maven installation guide](https://maven.apache.org/install.html), add Maven's `bin` directory to `PATH`, and verify with `mvn -version`. |
| Apache JMeter 5.6.3 | Executes the API test plans. | The Maven plugin downloads JMeter automatically; no standalone install is needed for `mvn verify`. For optional GUI runs, download it from the [JMeter site](https://jmeter.apache.org/download_jmeter.cgi). |
| Apache Ant (optional) | Builds the additional detailed HTML reports from XML JTL files. | Install from the [Ant site](https://ant.apache.org/bindownload.cgi), add `bin` to `PATH`, and verify with `ant -version`. |

After installing Java and Maven, open a new terminal and run `java -version`
and `mvn -version`. Then run the commands below from this project directory.

## Architecture

```mermaid
flowchart LR
    Dev[Developer / GitLab CI] --> Maven[Maven verify]
    Spec[OpenAPI 2.2.0 snapshot] -. contract .-> Plans
    Maven --> Plugin[JMeter Maven plugin]
    Plugin --> Plans[Overview / Products / Vendors / Customers / Orders JMX]
    Plans --> API[Predic8 Fruit Shop v2 API]
    API --> Plans
    Plans --> Results[JTL results and JMeter logs]
    Results --> Gate[Maven results failure gate]
```

## Running

From the project root:

```shell
mvn --batch-mode clean verify
```

The plugin runs every plan in `src/test/jmeter` and fails the build on failed samples. JTL results are under `target/jmeter/results`, dashboards under `target/jmeter/reports/<plan>/index.html`, and logs under `target/jmeter/logs`. The GitLab pipeline publishes these as artifacts even on failure. In the JMeter GUI, open any JMX separately; its defaults target the public API.

Each test plan also has a Simple Data Writer that saves XML JTL results under
`target/jmeter/bin/<plan>.jtl`. To generate an additional Ant report for each
available XML JTL, including after a failed test run, run from the project
root in a Bash-compatible shell:

```bash
mkdir -p target/jmeter/ant-reports
cp report/build.xml report/jmeter-results-detail-report_21.xsl report/*.jar report/*.png target/jmeter/ant-reports/
cp target/jmeter/bin/*.jtl target/jmeter/ant-reports/
cd target/jmeter/ant-reports
for result in *.jtl; do ant "-Dtest=${result%.jtl}"; done
```

Ant uses the existing `report/build.xml`, stylesheet, jars and images to write
one HTML report per plan in `target/jmeter/ant-reports`. Each report summarizes
results and timings; expand a test case and named request to inspect its captured
request and response. Run `mvn clean verify` before regenerating reports to
avoid stale results. Native dashboards and CSV results are still generated
separately.

**Public-report warning:** XML JTLs and Ant reports include request and
response headers and bodies. Published reports can expose credentials,
personal data, and other sensitive content. Never run or publish this workflow
with real credentials, sensitive data, or a target whose responses are private.

The defaults are one thread, one iteration and a one-second ramp-up. Override with Maven properties, for example `mvn verify -Dthreads=2 -Dloops=1 -DrampUp=2`. `host`, `port`, `protocol`, and `basePath` are also configurable. Use a test environment you are authorized to modify; the public service is shared and periodically reset. Avoid heavy load against it. Plans create and update products, vendors and orders; created products are deleted and created orders are canceled, but the API has no vendor delete endpoint. An interrupted or failed run can leave test data behind. Each thread stops after a failed sample to avoid cascading writes with missing IDs.

## Coverage

| Plan | Positive and negative cases |
| --- | --- |
| `overview.jmx` | Overview, OpenAPI and Swagger UI; unsupported methods |
| `products.jmx` | List, get, create, update, patch, delete, image download and optional authenticated upload; invalid inputs and missing IDs |
| `vendors.jmx` | List, create, get, update, list products and associate a product; invalid inputs and missing IDs |
| `customers.jmx` | List and get customers, list and create customer orders; invalid inputs and missing IDs |
| `orders.jmx` | List, get, list items, purchase and cancel; invalid pagination and missing IDs |

Created resource IDs and IDs from collection responses are extracted per thread; tests do not depend on specific customer, order, vendor or product IDs. Created product and vendor names include a random per-thread token. Collection-based setup requires at least one customer and product. Assertions verify HTTP status and representative response fields and state transitions. Negative HTTP responses count as successful samples only when their expected status is returned.

Image upload requires valid Basic authorization supplied by the API provider. It is **disabled by default**; set `FRUIT_SHOP_UPLOAD_AUTHORIZATION` to the complete `Basic ...` header value in the process environment and run `mvn verify -Dupload.enabled=true`. The upload targets a newly created product, not an existing shared image. The default fixture is `src/test/jmeter/fruit-shop-test.svg`; override its absolute path with `-Dupload.file=...` if the server requires a different supported image. Do not commit credentials or publish JMeter logs containing them. The missing-file/authorization negative case always runs.

## Known upstream discrepancies

The published OpenAPI contract declares `GET /shop/v2/swagger-ui` as HTTP 200. At the time of writing, the live API redirects to an unavailable target; the overview plan checks the redirect and separately checks the canonical Swagger UI URL. The API currently returns an empty 200 response for orders of a nonexistent customer, despite documenting a 4XX response; the customer plan checks the observed empty list and also checks the invalid ID boundary (`0`). These checks reflect the live service, not the documented contract. The service may change or reset between requests, particularly when multiple users are testing it.

The root CSV is historical output from the old API plan; the Ant build and its
supporting assets in `report/` are reused.

The GitLab pipeline copies the XML JTLs and Ant assets into `Report/` after the
test job, then generates and uploads the HTML reports in a separate Ant job,
including when tests fail. The original Maven test job retains its failure status.

## GitHub Actions workflow

[`jmeter-tests.yml`](.github/workflows/jmeter-tests.yml) is started using
**Actions → JMeter tests → Run workflow** because its plans modify a shared API.
The `jmeter-tests-and-dashboard` job runs Maven in the `integration`
environment without upload credentials, generates Ant reports from available
XML JTL results, and uploads the available `jmeter-results` artifact, including
after failures. The `deploy-jmeter-dashboards` job publishes an index linking
the available dashboards and Ant reports by test area, even when tests fail,
but only for manual runs on the default branch. Missing report types are shown
on the landing page, and published reports have a link back to it. Approve the
integration environment if required, and enable **Settings → Pages → Source:
GitHub Actions**; the link above works after the first successful deployment.

The native JMeter dashboard includes latency, throughput, percentiles and
error statistics. Ant reports provide individual sample details. Published
reports can be public and may contain sample labels, URLs and errors; use only
non-sensitive test data.
