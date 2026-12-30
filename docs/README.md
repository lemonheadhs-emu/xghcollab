# Documentation

Three kinds of document live here. Most are artifacts **produced by doing the
work** on `orders-api`. Some describe how the work is done — the rules, and
why each one is there — and are written by hand. One holds the research those
rules were drawn from.

| Path               | Contains                              | Produced in                                                    |
| ------------------ | ------------------------------------- | -------------------------------------------------------------- |
| `adr/`             | Architecture decision records         | Lab 02, Lab 12                                                 |
| `api/`             | API reference                         | Lab 01, Lab 10                                                 |
| `runbooks/`        | Operational runbooks                  | Lab 04, Lab 05, Lab 06, Lab 07, Lab 08, Lab 09, Lab 11, Lab 12 |
| `onboarding/`      | Guides for new team members           | Lab 00                                                         |
| `collaboration.md` | The GitHub collaboration process      | Hand-authored                                                  |
| `sdlc.md`          | The development process               | Hand-authored                                                  |
| `ai-assistance.md` | The AI assistance process             | Hand-authored                                                  |
| `ai-mechanics.md`  | The mechanics of AI assistance        | Hand-authored                                                  |
| `research/`        | Research behind the process documents | Hand-authorwritten                                             |

## Provenance

Every file here ends with a provenance footer — an HTML comment naming where
the file came from. A document produced by a lab names the lab, for example
`<!-- produced-by: Lab 05 — branch-rules -->`. A document written by hand says
`<!-- produced-by: hand-authored -->`.

`curriculum/scripts/check-docs.sh` verifies that a footer is present on every
file, and that the lab named by a lab footer exists. Run it before you open a
PR.

<!-- produced-by: Lab 00 — setup -->
