# Licence register (P0)

Every rule source, reference and dependency of the S++ Open Credit Card
Platform, with its licence and the verdict. This repository is Apache-2.0.

Verdicts:

* **allowed**: may be used, adapted or linked; keep its notice (Apache-2.0
  sources go into [NOTICE](../NOTICE) when material derived from them is added).
* **reference only**: we may read it and design from the facts and concepts it
  describes; no code, text, tables or test data are copied.
* **avoid**: not used, not linked, not read for design.

Licences were checked on 2026-12-10 from the upstream repository metadata or
licence file.

## Rule sources and references

| Source | What we take | Licence | Verdict | Notes |
| --- | --- | --- | --- | --- |
| [AWS CardDemo](https://github.com/aws-samples/aws-mainframe-modernization-carddemo) @ `59cc6c2` | Business rules of the card programs (see coverage matrix) | Apache-2.0 | allowed | Attribution in NOTICE. The COBOL itself is not copied into this repository. |
| [spp-examples/demos/carddemo](https://github.com/lidonge/spp-examples/tree/main/demos/carddemo) | S++ translation of CardDemo, specifications, differential evidence | Apache-2.0 (directory `LICENSE`); rest of spp-examples MIT; the book is all rights reserved | allowed | Book chapters are not used. |
| [Apache Fineract](https://github.com/apache/fineract) @ `de0e825` (`fineract-loan`, `fineract-progressive-loan`, `fineract-accounting`) | Repayment allocation rules, reverse-and-replay, chargeback, charge-off, re-age, accounting rules | Apache-2.0 | allowed | Re-expressed in S++; no Java is copied. Attribution in NOTICE. |
| [BIAN semantic APIs](https://github.com/bian-official/public) release 14.0.0 (and 13.0.0 for Credit Card Position Keeping) | Service-domain names, control records, behaviour qualifiers, operation names | Apache-2.0 | allowed | BIAN names used for alignment only; no affiliation claimed. |
| BIAN Service Landscape and BIAN book material (bian.org) | Domain descriptions beyond the public API files | BIAN copyright, member terms | reference only | Cite, do not copy text. |
| Regulation Z, 12 CFR Part 1026 (eCFR) | Open-end credit rules: grace period, APR, minimum payment disclosures, payment allocation and crediting, fees, billing errors | US federal regulation, public domain | allowed | Rules designed from the text; citations by section. |
| CFPB Official Interpretations (Supplement I to Part 1026) | Interpretation of the sections above | US government work, public domain | allowed | |
| Credit CARD Act of 2009 (Public Law 111-24) | Statutory basis of §1026.51 to §1026.60 | US federal statute, public domain | allowed | |
| ISO 8583 (financial transaction card messages) | Message and field semantics for authorization and clearing | ISO copyright, paid standard | reference only | No field tables or text copied. |
| ISO 20022 card messages (CAPE, ATICA) | Message concepts | ISO 20022 terms | reference only | |
| EMV specifications (EMVCo) | Chip, 3-D Secure concepts for adapters | EMVCo terms of use | reference only | Only behind adapters (P5). |
| Card network operating rules (Visa, Mastercard and others) | Chargeback and clearing timelines | Proprietary, member-confidential | avoid | Use Regulation Z timelines; network specifics go into bank-supplied adapters. |
| [jPOS](https://github.com/jpos/jPOS) | ISO 8583 protocol behaviour | AGPL-3.0 | reference only | Protocol reference only. No code, no dependency, no tests derived from its sources. |
| [moov-io/iso8583](https://github.com/moov-io/iso8583) | ISO 8583 packing (Go) | Apache-2.0 | allowed | Candidate for a test message generator in P4; not used yet. |
| Private legacy core-banking material | Business behaviour of points, quasi-credit interest, account lifecycle, fees | Proprietary, not public | reference only | Re-expressed with new names. Never commit legacy source text, table names, field names, error codes, program names or brand names. Enforced by `scripts/scan-identifiers.sh`. |

## Build and runtime dependencies

Planned for P1 and later; none is in the repository yet.

| Dependency | Use | Licence | Verdict | Notes |
| --- | --- | --- | --- | --- |
| [S++ Basic SDK](https://github.com/lidonge/spp-basic) (compiler, generator, JDBC runtime) | Compile and run the S++ sources | Apache-2.0 | allowed | Community edition, single process. |
| Distributed S++ components (QService, distributed coordinator) | Distributed quantum store | Commercial, separately supplied | avoid as a dependency | The open platform must build and pass its tests with the Basic SDK only; distribution is a deployment option, not a requirement. |
| JDK 25 (Eclipse Temurin) | Runtime | GPL-2.0 with Classpath Exception | allowed | Not redistributed. |
| Maven 3.9 | Build | Apache-2.0 | allowed | |
| Spring Boot | Generated service host | Apache-2.0 | allowed | |
| MyBatis | Generated persistence | Apache-2.0 | allowed | |
| Jackson | JSON | Apache-2.0 | allowed | |
| PostgreSQL JDBC driver | Database driver | BSD-2-Clause | allowed | |
| H2 Database | Embedded test database | MPL-2.0 or EPL-1.0 (dual) | allowed | Test scope; unmodified. |
| JUnit 5 | Tests | EPL-2.0 | allowed | Test scope. |
| Apache Seata | TCC / saga coordinator (optional APP choice) | Apache-2.0 | allowed | |
| DTM | Saga / TCC coordinator (optional APP choice) | BSD-3-Clause | allowed | |
| NestJS, Kysely | TypeScript emit target (later) | MIT | allowed | |
| GnuCOBOL | CardDemo differential oracle (in spp-examples only) | GPL-3.0 (compiler), LGPL-3.0 (runtime) | allowed as a tool | Not a dependency of this repository; never linked or redistributed. |
| GitHub Actions `actions/checkout` | CI | MIT | allowed | |

## Rules for adding a source or dependency

1. Add a row here before the first commit that uses it.
2. AGPL, SSPL, BUSL, Commons Clause and unlicensed code: **avoid**, or reference
   only with an explicit note, as for jPOS.
3. Apache-2.0 material that is adapted keeps its attribution in NOTICE.
4. Run `scripts/scan-identifiers.sh` before every push.
