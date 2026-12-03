# Getting started: your first scan

This walks a first-time user from nothing to a finished report in about fifteen minutes. You will run Airlock in
Docker, scan two small sample manifests whose packages have known vulnerabilities, read the report, and then do the
same through the API. The [README](../README.md) is the reference; this is the tour.

Commands are shown for PowerShell on Windows. Where macOS and Linux differ, a bash version follows.

## 1. What you need

- **Docker** with Compose v2: Docker Desktop on Windows and macOS, or Docker Engine on Linux. Check with:

  ```powershell
  docker compose version
  ```

- **Git**, to get the Compose file.
- **An NVD API key.** It is free: request one at <https://nvd.nist.gov/developers/request-an-api-key>. NVD emails you a
  link, and the key works once you open it. Without a key Airlock still starts, but it says DEGRADED and will not scan.

You do not need .NET or Syft: the image carries both.

## 2. Get Airlock

```powershell
git clone https://github.com/JJWren/Airlock-DotNet.git
```

```powershell
cd Airlock-DotNet
```

## 3. Make a folder for Airlock to scan

Airlock scans one folder on your machine, which it sees, read-only, as `/uploads`. Make one, and put two sample
manifests in it: a Python `requirements.txt` and an npm `package-lock.json`.

```powershell
$dir = "$HOME\airlock-scans"
New-Item -ItemType Directory -Force $dir | Out-Null
Set-Content -Encoding ascii "$dir\requirements.txt" "jinja2==2.10", "pyyaml==5.3", "requests==2.31.0"
Set-Content -Encoding ascii "$dir\package-lock.json" @'
{
  "name": "airlock-demo",
  "version": "1.0.0",
  "lockfileVersion": 3,
  "packages": {
    "": { "name": "airlock-demo", "version": "1.0.0", "dependencies": { "lodash": "4.17.15" } },
    "node_modules/lodash": { "version": "4.17.15" }
  }
}
'@
```

Keep `-Encoding ascii`: Windows PowerShell's `utf8` adds a byte-order mark, which the JSON reader rejects.

On macOS or Linux:

```bash
mkdir -p ~/airlock-scans
printf 'jinja2==2.10\npyyaml==5.3\nrequests==2.31.0\n' > ~/airlock-scans/requirements.txt
cat > ~/airlock-scans/package-lock.json <<'EOF'
{
  "name": "airlock-demo",
  "version": "1.0.0",
  "lockfileVersion": 3,
  "packages": {
    "": { "name": "airlock-demo", "version": "1.0.0", "dependencies": { "lodash": "4.17.15" } },
    "node_modules/lodash": { "version": "4.17.15" }
  }
}
EOF
```

The versions are old on purpose. Four of the five packages are well known; the fifth, `airlock-demo`, is the npm
project itself, which Syft lists too.

## 4. Configure

```powershell
Copy-Item .env.example .env
```

Open `.env` in an editor and set two lines. On Windows, write the folder with forward slashes:

```text
SCAN_UPLOAD_PATH=C:/Users/<you>/airlock-scans
NVD_API_KEY=<your key>
```

On macOS or Linux, use the full path, `/home/<you>/airlock-scans` or `/Users/<you>/airlock-scans`.

Check the folder's spelling. Docker Desktop creates a folder that does not exist instead of refusing it, so a typo
gives you an empty `/uploads` and a scan that finds nothing. Git ignores `.env`, so your key stays out of the
repository.

## 5. Start Airlock

```powershell
docker compose up -d
```

The first start downloads the published image, about 120 MB. Then wait for `(healthy)`, which takes a few seconds:

```powershell
docker compose ps
```

Ask Airlock whether it is ready:

```powershell
Invoke-RestMethod http://localhost:8080/api/v2/system/health | ConvertTo-Json
```

On macOS or Linux: `curl http://localhost:8080/api/v2/system/health`. A ready Airlock answers:

```json
{
  "status": "ONLINE",
  "version": "2.0.1",
  "checks": [
    { "name": "Syft", "passing": true, "detail": "1.57.2" },
    { "name": "NVD API key", "passing": true, "detail": "configured" }
  ]
}
```

`DEGRADED`, with a check that is not passing, names what is missing: usually the key. Fix `.env`, then run
`docker compose up -d` again.

## 6. Run your first scan

Open <http://localhost:8080>. You are on **Control Center**.

1. The pill under the title should read **SYSTEM STATUS: ONLINE**.
2. **Local Directory Path** already says `/uploads`, which is your `airlock-scans` folder.
3. Select **Execute Security Audit**.

The button changes to **Vetting Sequence Active...**, **Elapsed Time** counts up, and a line beside it shows the
phase, for example `Correlating 3 of 5`. The **Global Terminal** below shows each step: Syft generating the SBOM, then
one NVD search per package.

Five packages take from a few seconds to under a minute. NVD is sometimes slow; a yellow
`NVD did not answer in time; retrying` line is normal, and Airlock retries on its own. When the scan ends, the page
moves to **Reports**.

## 7. Read the report

The header says **Post-Scan Analysis**, **COMPLETED**, the target and the scan time. Below it are four counts. On 3
December 2026 these samples gave:

| Total Packages | Critical Findings | High Findings | Clean Packages |
|---|---|---|---|
| 5 | 4 | 2 | 2 |

Findings are CVEs, not packages: lodash alone has three. NVD keeps adding records, so your numbers may be higher.

**Inventory Matrix** lists the packages that need attention: those with findings, and any Airlock could not verify.
Clean packages are counted, not listed.

| Package | Version | Risk | Method | CVEs |
|---|---|---|---|---|
| jinja2 | 2.10 | Critical | Product match | CVE-2019-8341 |
| lodash | 4.17.15 | Critical | CPE match | CVE-2026-4800 (Critical), CVE-2020-8203 (High), CVE-2021-23337 (High) |
| pyyaml | 5.3 | Critical | CPE match | CVE-2020-1747, CVE-2020-14343 |

`requests 2.31.0` and `airlock-demo 1.0.0` are the two clean packages.

What the columns mean:
- **Risk** is the package's worst finding.
- **Method** is how Airlock tied the package to NVD's records. *CPE match*: one of the CPE names Syft generated for
  the package has records. *Product match*: no CPE had any record, so Airlock checked the package's name and version
  against the products each CVE lists.
- **Findings** is the number of CVEs.

Things to try:
- **Select a row.** **Vulnerability Details** opens beside the table, with each CVE's CVSS score, severity and NVD's
  description. **Copy** copies the CVE's id.
- **Type in the filter**, `pyyaml` or `CVE-2020-1747` for example.
- **Export JSON** and **Export PDF** download the report.
- **Rescan Project** runs the same target again.

Only HIGH and CRITICAL CVEs are reported. "Clean" means NVD has neither for that version, not that the package has no
CVE at all.

If a lookup fails, the package is **Unverified**, never Clean, a banner says so, and the scan ends **Incomplete**.

**Keep the report's address**, `http://localhost:8080/reports/<id>`. The **Reports** tab shows the scan this browser
tab started or followed; after a reload it is empty, but the address still works. Airlock keeps a finished scan for 24
hours, and the last 20 scans.

## 8. Upload files instead of a folder

You can scan files without putting them in the folder.

1. Go back to **Control Center**.
2. Select the **Artifact Upload** panel, and pick `requirements.txt` from your `airlock-scans` folder. You may pick up
   to 25 files, 2 GB in all.
3. The files appear under **File(s) Staged**, and the path is dimmed: staged artifacts are scanned instead of the
   folder. Remove a file with its **×**.
4. Select **Execute Security Audit**.

This time there are 3 packages, 3 Critical findings and 1 clean package: only the Python manifest was scanned.

**Active Logs**, in the menu on the left, shows the same live log as the terminal, for every scan. **Export Logs**
saves it. **Emergency Stop** cancels the running scan, whoever started it.

## 9. The same through the API

Everything the UI does goes through the API, and you can call it yourself. In Windows PowerShell, type `curl.exe`,
not `curl`: `curl` there is another command.

Start a scan by uploading a file, and keep its id:

```powershell
$scan = curl.exe -s -F "artifacts=@$HOME\airlock-scans\requirements.txt" http://localhost:8080/api/v2/scans | ConvertFrom-Json
```

Airlock answers `202 Accepted` with `{"id": "...", "status": "RUNNING"}`. Repeat `-F "artifacts=@..."` once per file,
or scan the folder with `-F targetPath=/uploads`.

Follow it as it runs. The stream ends with `event: finished` when the scan does:

```powershell
curl.exe -N "http://localhost:8080/api/v2/scans/$($scan.id)/events"
```

Read the result:

```powershell
$result = Invoke-RestMethod "http://localhost:8080/api/v2/scans/$($scan.id)"
$result.summary
$result.vulnerablePackages | ForEach-Object { "{0} {1}: {2}" -f $_.name, $_.version, ($_.findings.cveId -join ", ") }
```

```text
totalPackages      : 3
vulnerablePackages : 2
cleanPackages      : 1
unverifiedPackages : 0
criticalFindings   : 3
highFindings       : 0

jinja2 2.10: CVE-2019-8341
pyyaml 5.3: CVE-2020-14343, CVE-2020-1747
```

Download the PDF:

```powershell
curl.exe -o report.pdf "http://localhost:8080/api/v2/scans/$($scan.id)/report.pdf"
```

On macOS or Linux, with `jq`:

```bash
id=$(curl -s -F "artifacts=@$HOME/airlock-scans/requirements.txt" http://localhost:8080/api/v2/scans | jq -r .id)
curl -N http://localhost:8080/api/v2/scans/$id/events
curl -s http://localhost:8080/api/v2/scans/$id | jq .summary
curl -o report.pdf http://localhost:8080/api/v2/scans/$id/report.pdf
```

The interactive reference, with every route and its answers, is at <http://localhost:8080/docs>. Errors are problem
documents: each `type` is explained in [problems.md](api/problems.md).

## 10. Scan your own software

Put what you want vetted in your `airlock-scans` folder, or upload it. No restart is needed: Airlock reads the folder
when a scan starts. It understands:

- manifests and lock files: `requirements.txt`, `package-lock.json`, `yarn.lock`, `pom.xml`, `go.mod`, `Cargo.lock`,
  `Gemfile.lock`, `packages.lock.json` and others Syft knows;
- archives, `.jar`, `.whl` and `.nupkg` files;
- container images saved with `docker save`;
- Go binaries and .NET assemblies.

The README's [What Syft finds](../README.md#what-syft-finds) has the details. Airlock runs one scan at a time; start
another once the first ends.

## 11. Stop Airlock

```powershell
docker compose down
```

That keeps the `airlock-data` volume. To remove it as well:

```powershell
docker compose down -v
```

Scans are kept in memory, so either way the reports are gone once Airlock stops. Export what you want to keep first.

## When something goes wrong

| What you see | What to do |
|---|---|
| `Set SCAN_UPLOAD_PATH in .env to the folder Airlock may scan` | `.env` is missing or its `SCAN_UPLOAD_PATH` is empty. |
| `port is already allocated` | Something else uses 8080. Set `AIRLOCK_PORT=8090` in `.env`, run `docker compose up -d` again and open that port. |
| **SYSTEM STATUS: DEGRADED** | Run the health check in step 5: it names what is missing, usually the NVD key. |
| **SYSTEM STATUS: OFFLINE** | The page lost its connection. Check `docker compose ps`, then reload the page. |
| 0 packages and `No packages identified in /uploads` | The folder is empty, or `SCAN_UPLOAD_PATH` is misspelt and Docker made a new, empty folder. Fix it and run `docker compose up -d`. |
| `Path is outside the allowed scan roots` | Under Compose, only `/uploads` and the folders inside it may be scanned. |
| `Target path does not exist` | That folder is not inside your scan folder. |
| `A parameter cannot be found that matches parameter name 'F'` | In Windows PowerShell, type `curl.exe`, not `curl`. |
| A warning `XmlKeyManager[35]` "No XML encryptor configured" at start | Expected on a new volume; see the README's Troubleshooting. |

`docker compose logs` shows Airlock's own log. The README's Troubleshooting covers the rest.

## Running from source

To work on Airlock rather than use it, follow the README's [Running from source](../README.md#running-from-source):
the .NET 10 SDK, Syft installed into `bin/` by a script, and the key in user secrets.
