# Changelog

All notable changes to this project are documented in this file.

The format is based on [Keep a Changelog](https://keepachangelog.com/en/1.1.0/),
and this project adheres to [Semantic Versioning](https://semver.org/spec/v2.0.0.html).

## [3.1.0] - 2026-12-24

### Added

- **Application Log for suppressed handler failures.** `ZIF_APG_LOGGER` with
  `ZCL_APG_APPLICATION_LOG`, log object `ZAPG` / `HANDLER`. Every entry names handler,
  point and sequence number and keeps the whole chain of `previous` exceptions. It is
  saved on a second database connection, so it survives a rollback of the host.
- `ZCL_APG_INJECTOR=>INJECT_LOGGER` and `GET_LOGGER`.
- `ZCX_APG_ERROR=>HANDLER_FAILED` with the attributes `POINT_ID` and `SEQNO`; `SEQNO` and
  `HANDLER_CLASS` in `ZCL_APG_FACTORY=>TY_ACTIVE_HANDLER`.
- Messages `ZAPG 012` to `015`.
- `ZIF_APG_CLASS_INSPECTOR~IS_UNRELEASED`, optional for implementing classes.
- 41 unit tests, among them the first tests of the RAP authorization handlers and of the
  clock.

### Fixed

- **`ZAPG_POINT` and `ZAPG_GATE_HANDLE` were not buffered**, although the factory counts on
  it. Every execution of an active point read the database twice. Both are fully buffered.
- **The message of a failing handler had lost its identity.** It now carries message class,
  number and variables. An exception the handler contract does not declare is reported as
  itself, not as the `CX_SY_NO_HANDLER` around it.
- **Display-only users could open a draft and attach a handler to any point.** `Edit` and
  create-by-association were never answered by the authorization handlers, and the RAP
  runtime allows what is not answered.
- Creating a point ignored a restriction to certain point IDs. A precheck refuses it.
- An exception from the constructor of a handler or toggle class reached the host as it was,
  instead of as `ZCX_APG_ERROR`.
- `ZIF_APG_CONTEXT~GET_DATE` returned text that is no calendar date as a date. The typed
  getters dumped on a structure, a table or a reference. All raise `ZCX_APG_ERROR` 005.
- `ZCL_APG_CLASS_INSPECTOR` treats a class with a syntax error as unusable instead of
  passing on `CX_SY_RTTI_SYNTAX_ERROR`.
- A handler or toggle class that ABAP Cloud does not let the framework use is reported as
  `ZAPG 015`, at runtime and in the app. The README explains where such classes have to live.
- Validation messages of a gate carry the `%path` to their point.
- `ZIF_APG_CLOCK~TODAY` returned the UTC date, which shortly after midnight in Athens is
  still the day before. It returns the date in the time zone of the user.
- A pull into a new package failed for `ZC_APG_POINT` and `ZC_APG_GATEHANDLE`, because both
  metadata extensions carried no ABAP language version.

### Changed

- The four views of the business object use `@AccessControl.authorizationCheck: #MANDATORY`,
  so a missing DCL role stops the access instead of showing all data.

## [3.0.0] - 2026-09-20

Hardening release. The framework keeps its shape; what changed is that every
dependency on the outside world now sits behind an interface, the configuration
business object has an authorization layer, and everything that is not a boundary
adapter is covered by tests.

### Added

- **Authorization layer.** Authorization object `ZAPG_POINT` (`ZAPG_PID` / `ACTVT`),
  `ZIF_APG_AUTHORIZATION` with `ZCL_APG_AUTHORIZATION` — the single `AUTHORITY-CHECK`
  of the framework — and global/instance authorization handlers in the behavior pool.
- **DCL roles** `ZR_APG_POINT`, `ZC_APG_POINT` and `ZI_APG_VALUE_HELPS`, so the
  `@AccessControl.authorizationCheck: #CHECK` annotations are actually backed by rules.
- **`ZIF_APG_CLOCK` / `ZCL_APG_SYSTEM_CLOCK`** — system date behind an interface, so
  time-dependent toggles are testable and no consumer reads the system context directly.
- **`ZIF_APG_CLASS_INSPECTOR` / `ZCL_APG_CLASS_INSPECTOR`** — RTTI lookups behind an
  interface, replacing the duplicated class checks in the injector and the behavior pool.
- **`ZIF_APG_DOMAIN_VALUES` / `ZCL_APG_DOMAIN_VALUES`** — domain fixed values for the
  value-help custom entities.
- **`ZIF_APG_EXECUTION`** — the facade is now instantiable and injectable; the static
  `ZCL_APG_EXECUTION=>EXECUTE_GATE` stays as a thin wrapper.
- **`ZCM_APG_POINT`** — RAP message class, so validation messages are named constants
  the tests assert on instead of message numbers.
- `ZCL_APG_INJECTOR=>HAS_CONFIGURATIONS` and `INJECT_CLASS_INSPECTOR`.
- Message `ZAPG 011` — "Context value &1 is stored but empty".
- **RAP layer:** `use etag` in the projection, `side effects` on the activation fields,
  `%state_area` state messages in every draft validation, administrative-data facet on
  the Gate entity, and the five missing value helps exposed in the service definition.
- **66 ABAP Unit tests** across 11 test includes, including RAP validation tests through
  `CL_CDS_TEST_ENVIRONMENT`.

### Fixed

- **`ZCL_APG_CONTEXT=>SET_DATA` deleted the entire context.** `DELETE entries WHERE
  name = name` compared the table component with itself, which is always true, so every
  stored value was dropped on each call. Replaced with a keyed `DELETE TABLE`. The
  existing test passed only because it re-stored the same key.
- `ZCL_APG_FACTORY` read the configuration through a join, which bypasses the table
  buffer. Split into two single-table reads ordered by primary key.
- An injected but empty configuration is now honoured instead of silently falling back
  to the database — a test asking for "no gates" no longer reads the persistent tables.
- `ZCL_APG_CONTEXT` reported a missing name and an unusable reference with the same
  message; the second case now has its own.

### Changed

- **Breaking:** `ZCL_APG_EXECUTION` is no longer a pure static utility. Existing calls to
  `ZCL_APG_EXECUTION=>EXECUTE_GATE` keep working unchanged.
- The behavior pool no longer performs RTTI lookups or system-context reads of its own;
  both go through injectable adapters.
- DDIC: `PROGNAME` replaced by `SYREPID`, blank domain fixed value removed.

## [2.0.0] - 2026-08-09

Full production-hardening rewrite: ABAP Cloud readiness, T100-based error handling,
handler parameters, hardened RAP layer (validations, optimistic locking, domain-based
value helps) and unit-test coverage. Contains breaking API changes.

## [1.0.0] - 2026-01-04

Initial release.

[3.0.0]: https://github.com/greltel/abap-point-gate/releases/tag/v3.0.0
[2.0.0]: https://github.com/greltel/abap-point-gate/releases/tag/v2.0.0
[1.0.0]: https://github.com/greltel/abap-point-gate/releases/tag/v1.0.0
