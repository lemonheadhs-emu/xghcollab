# Domain Docs

How the engineering skills should consume this repo's domain documentation when exploring the codebase.

This repo is **single-context**: one business domain (order capture, pricing, tax, CSV export) layered as `src/domain` → `src/application` → `src/infra`. The layer directories are not bounded contexts.

## Before exploring, read these

- **`GLOSSARY.md`** at the repo root — the domain vocabulary for orders, pricing, tax, discounts and exports.
- **`docs/adr/`** — read ADRs that touch the area you're about to work in. The index is `docs/adr/README.md`.
- **`docs/api/`** — the API reference, when the area you are in is exposed over HTTP.
- **`docs/runbooks/`** — operational runbooks, when the area you are in is deployed or owned.

If any of these files don't exist, **proceed silently**. Don't flag their absence; don't suggest creating them upfront. The `/domain-modeling` skill (reached via `/grill-with-docs` and `/improve-codebase-architecture`) creates them lazily when terms or decisions actually get resolved.

Note: `curriculum/feature-glossary.md` is a glossary of _GitHub platform features_, not of this service's domain. It is not a substitute for `GLOSSARY.md`.

## File structure

Single-context repo (this one):

```
/
├── GLOSSARY.md
├── docs/
│   ├── adr/
│   │   ├── README.md                        ← ADR index
│   │   ├── ADR-0001-export-status-transport.md
│   │   └── ADR-0002-release-governance.md
│   ├── api/
│   └── runbooks/
└── src/
```

## Repo conventions for domain docs

- **ADR filenames**: `ADR-NNNN-<kebab-title>.md`, numbered from 0001, never renumbered.
- **ADRs are immutable after acceptance.** A superseded decision gets a _new_ ADR that references the old one; the accepted ADR keeps its original text.
- **Every new ADR is added to the index** in `docs/adr/README.md`.
- **Files under `docs/` need a provenance footer** — an HTML comment naming the lab that produced them, e.g. `<!-- produced-by: Lab 02 — triage-and-discuss -->`. `curriculum/scripts/check-docs.sh` enforces this on every `.md` under `docs/`, and fails if the referenced lab directory does not exist in `curriculum/labs/`. A root-level `GLOSSARY.md` is outside `docs/` and does not need one.

## Use the glossary's vocabulary

When your output names a domain concept (in an issue title, a refactor proposal, a hypothesis, a test name), use the term as defined in `GLOSSARY.md`. Don't drift to synonyms the glossary explicitly avoids.

If the concept you need isn't in the glossary yet, that's a signal: either you're inventing language the project doesn't use (reconsider) or there's a real gap (note it for `/domain-modeling`).

## Flag ADR conflicts

If your output contradicts an existing ADR, surface it explicitly rather than silently overriding:

> _Contradicts ADR-0007 (event-sourced orders), but worth reopening because…_

<!-- produced-by: Lab 00 — setup -->
