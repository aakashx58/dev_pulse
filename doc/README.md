# `dev_pulse` Documentation Index

Central index for all architecture specs, decision records, implementation tasks, and versioned feature plans.

> Existing root spec paths (`doc/*.md`, `doc/decisions/`, `doc/tasks/`) are preserved so internal cross-references remain intact.

---

## 1. Core Specifications

| Document | Purpose |
| --- | --- |
| [PROJECT_SPEC.md](PROJECT_SPEC.md) | Product scope, goals, non-goals, and baseline decision register |
| [ARCHITECTURE.md](ARCHITECTURE.md) | Package layering, core/UI separation, and lifecycle boundaries |
| [API_DESIGN.md](API_DESIGN.md) | Public API surface, signatures, and behavior contracts |
| [DATA_MODELS.md](DATA_MODELS.md) | Immutable models, ring-buffer store, and serialization schemas |
| [UI_UX_SPEC.md](UI_UX_SPEC.md) | Floating bubble, dashboard tabs, log list, detail view, and actions |
| [SECURITY_PERFORMANCE.md](SECURITY_PERFORMANCE.md) | Redaction rules, truncation budgets, and release-mode guarantees |
| [TESTING_STRATEGY.md](TESTING_STRATEGY.md) | Unit, widget, integration, and benchmark test strategy |

---

## 2. Workflow & Roadmap

| Document | Purpose |
| --- | --- |
| [AI_WORKFLOW.md](AI_WORKFLOW.md) | Engineering rules, task template, and spec-sync workflow |
| [IMPLEMENTATION_ROADMAP.md](IMPLEMENTATION_ROADMAP.md) | Phased delivery roadmap for v0.1.0â€“v0.2.x |
| [CHANGELOG.md](../CHANGELOG.md) | Released version history (`0.2.0`, `0.2.1`, etc.) |

---

## 3. Versioned Feature Plans (`new_feature/`)

New feature planning and implementation check sheets organized by target version:

- [new_feature/README.md](new_feature/README.md) â€” Version index & guide
  - **v1.0.0 (Implemented):** [FEATURE_PLAN_CHECKLIST.md](new_feature/v1.0.0/FEATURE_PLAN_CHECKLIST.md)

---

## 4. Architecture Decision Records (`decisions/`)

| ADR | Topic |
| --- | --- |
| [0003-reinitialization-replace.md](decisions/0003-reinitialization-replace.md) | Reinitialization & controller replacement |
| [0004-build-mode-policy.md](decisions/0004-build-mode-policy.md) | Release vs non-release build-mode policy |
| [0007-dio-companion-package.md](decisions/0007-dio-companion-package.md) | Companion package separation (0 runtime dependencies) |
| [0008-uncaught-error-capture.md](decisions/0008-uncaught-error-capture.md) | Opt-in uncaught error capture hooks |
| [0015-sdk-constraints.md](decisions/0015-sdk-constraints.md) | Dart & Flutter SDK constraints |
| [0019-mit-license.md](decisions/0019-mit-license.md) | MIT licensing |

---

## 5. Task Breakdown (`tasks/`)

<details>
<summary>Phase 1: Foundation (T1.1 â€“ T1.5)</summary>

- [T1.1-scaffold.md](tasks/T1.1-scaffold.md)
- [T1.2-decision-approvals.md](tasks/T1.2-decision-approvals.md)
- [T1.3-ci-skeleton.md](tasks/T1.3-ci-skeleton.md)
- [T1.4-public-api-stubs.md](tasks/T1.4-public-api-stubs.md)
- [T1.5-consistency-review.md](tasks/T1.5-consistency-review.md)

</details>

<details>
<summary>Phase 2: Core Pipeline & Store (T2.1 â€“ T2.10)</summary>

- [T2.1-model-level-enhancements.md](tasks/T2.1-model-level-enhancements.md)
- [T2.2-bounded-store.md](tasks/T2.2-bounded-store.md)
- [T2.3-redactor.md](tasks/T2.3-redactor.md)
- [T2.4-payload-conversion.md](tasks/T2.4-payload-conversion.md)
- [T2.5-pipeline-service.md](tasks/T2.5-pipeline-service.md)
- [T2.6-controller-facade-lifecycle.md](tasks/T2.6-controller-facade-lifecycle.md)
- [T2.7-filter-matching-and-exporters.md](tasks/T2.7-filter-matching-and-exporters.md)
- [T2.8-global-error-handlers.md](tasks/T2.8-global-error-handlers.md)
- [T2.9-benchmark-harness.md](tasks/T2.9-benchmark-harness.md)
- [T2.10-consistency-review.md](tasks/T2.10-consistency-review.md)

</details>

<details>
<summary>Phase 3: UI & Dashboard (T3.1 â€“ T3.9)</summary>

- [T3.1-ui-hosting-foundation.md](tasks/T3.1-ui-hosting-foundation.md)
- [T3.2-draggable-bubble.md](tasks/T3.2-draggable-bubble.md)
- [T3.3-dashboard-shell.md](tasks/T3.3-dashboard-shell.md)
- [T3.4-log-list.md](tasks/T3.4-log-list.md)
- [T3.5-entry-detail.md](tasks/T3.5-entry-detail.md)
- [T3.6-dashboard-actions.md](tasks/T3.6-dashboard-actions.md)
- [T3.7-theme-accessibility.md](tasks/T3.7-theme-accessibility.md)
- [T3.8-info-tab.md](tasks/T3.8-info-tab.md)
- [T3.9-example-app-integration.md](tasks/T3.9-example-app-integration.md)

</details>

