# AIDLC State — Airlock .NET Rebuild

**Project**: Airlock-DotNet — rebuild of github.com/JJWren/Airlock (master @ 0a62ba3) on .NET 10 LTS with a Blazor UI
**Project type**: Greenfield target workspace; brownfield source system (remote repository)
**Workflow path**: Full (decision N8)
**Current phase**: OPERATIONS
**Current stage**: Operations — v2.0.1 released 2026-12-01 and checked, with follow-ups; v2.0.0 released 2026-11-04; Build and Test approved 2026-11-02T14:34:31Z
**Last updated**: 2026-12-01T21:45:36Z

## INCEPTION PHASE

- [x] Workspace Detection — greenfield target, brownfield source (`inception/plans/workspace-detection.md`)
- [x] Reverse Engineering — `inception/reverse-engineering/` (approved via round 1 Q4)
- [x] Requirements Analysis — Comprehensive depth; approved 2026-10-20T16:58:35Z (`inception/requirements/`)
- [x] User Stories — Standard depth; 3 personas, 15 epics; approved 2026-10-21T00:41:37Z (`inception/user-stories/`)
- [x] Workflow Planning — approved 2026-10-21T00:48:27Z (`inception/plans/workflow-planning.md`)
- [x] Application Design — Standard; approved 2026-10-21T12:41:19Z with the ADR-0001 exports refinement (`inception/application-design/`)
- [x] Units Generation — Standard; 6 units; approved 2026-10-21T22:02:29Z (`inception/application-design/unit-of-work*.md`)

## CONSTRUCTION PHASE

- [x] S0 spikes — Syft artifact classes, NVD behaviour; review answered 2026-10-21T22:35:25Z
      (`construction/spikes/spike-results.md`; requirements amended, ADR-0006 added)

| Unit | Functional Design | NFR Requirements | NFR Design | Infrastructure Design | Code Generation |
|---|---|---|---|---|---|
| U1 Domain | [x] | [x] | [x] | n/a | [x] |
| U2 Application | [x] | [x] | [x] | n/a | [x] |
| U3 Infrastructure | [x] | [x] | [x] | n/a | [x] |
| U4 Web API | [x] | [x] | [x] | [x] | [x] |
| U5 Web UI | [x] | [x] | [x] | n/a | [x] |
| U6 Delivery | [x] | [x] | [x] | [x] | [x] |

- [x] Build and Test — Standard depth; every planned check run, 8 defects found and fixed, 1,253 tests; approved
      2026-11-02T14:34:31Z (`construction/build-and-test/`)

Per-unit stage applicability is confirmed during Workflow Planning.

## OPERATIONS PHASE

- [x] Operations — the first push, 2026-11-03, and the first release, 2026-11-04, checked 2026-11-30 as
      `construction/build-and-test/integration-test-instructions.md` ("After the push") lists: CI's first two runs
      found defects 9 to 11 (`construction/build-and-test/build-and-test-summary.md`), pull request 1 merged as
      9ae665b, v2.0.0 published to ghcr.io/jjwren/airlock-dotnet with both attestations verified from outside, CodeQL
      with no open alert, Dependabot opening its updates
- [x] Operations — Syft v1.57.2 replaces v1.55.0, whose binary in the 2.0.0 image has a Critical finding in CISA's
      Known Exploited Vulnerabilities and two High ones published since; `.grype.yaml` accepts none; .NET 10.0.15;
      version 2.0.1, merged as 2dac0b7 (pull request 18), released 2026-12-01 as
      ghcr.io/jjwren/airlock-dotnet:2.0.1 and latest, both attestations verified from outside (`audit.md`)
- [ ] Operations — follow-ups found 2026-11-30 and 2026-12-01 (`audit.md`): the notices for Dependabot's package
      updates; its weekly Docker job's error. Fixed since: Syft's cancellation test on Windows, which failed 2.0.1's
      first release run (pull request 19, merged as 8142e41); the architecture rules, blind to async code in Release
      builds, with ArchUnitNET 0.13.5 (branch fix/release-architecture-rule)

## Skipped stages

- None (Full path chosen).
