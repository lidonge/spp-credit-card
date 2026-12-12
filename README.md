# S++ Open Credit Card Platform

An open, issuer-side credit card platform written in S++, aligned with the
BIAN 14.0 service landscape and licensed under Apache-2.0.

S++ is a language for business software in every industry: **the language of
value**. A business service states what it decides and which value moves, and
nothing else. Technology choices (database, transport, transaction coordinator,
deployment) live in separate APP and PHY files. In this repository the S++
sources are the requirements: there is no separate rule catalogue to keep in
step with the code.

## Status

Phases P1 to P5: fifteen Community domain packages under `spp/src` plus the distributed `cardadapters` package under `spp/pro/src` (account, card, authorization, posting,
billing, payment, dispute, delinquency and collections, rewards, clearing, general ledger, autopay,
product terms, device, secured cards, stand-in limits, and the remote adapter contracts in the Pro package) with 111
scenarios and 269 native S++ tests, built and run in CI against the public
[S++ Basic SDK](https://github.com/lidonge/spp-basic) (`scripts/build-test.sh`; the Pro package is checked with `scripts/check-pro.sh`, which needs the Enterprise compiler). Cross-domain reads are
faked per domain in the tests; the card lifecycle journey is ONE real cross-domain test across the
deployment (`spp/tests/cardjourney.spptest`, see the [coverage matrix](docs/coverage-matrix.md)). Deliberate departures
from the CardDemo behaviour are in [departures](docs/departures.md).

The same 269 tests pass on three targets: S++ Community native, TypeScript (`scripts/build-test-ts.sh`, Node 22 with PostgreSQL 16)
and Spring Boot with MyBatis (`scripts/build-test-spring.sh`, H2 and PostgreSQL 16, none skipped). A cross-domain call that has
neither a fake nor a locally deployed provider fails loudly instead of passing. The S++ Enterprise deployment is planned, with no date.

| Document | What it answers |
| --- | --- |
| [Coverage matrix](docs/coverage-matrix.md) | Which issuer-side capabilities, per BIAN 14.0 service domain, and where each rule comes from |
| [Licence register](docs/licence-register.md) | Every source and dependency, its licence and whether we may use it |
| [Departures](docs/departures.md) | Where the platform deliberately differs from the public CardDemo behaviour |
| [SDK notes](docs/sdk-notes.md) | Basic SDK defects found and their repro |
| [BIAN map](docs/bian-map.md) | S++ domains and services against BIAN service domains and behaviour qualifiers, plus the quantum spaces and the transfer list |

## Scope

* **Issuer side only**: card accounts, authorization decisions, transaction
  posting, statements, interest, fees, payments, disputes, delinquency and
  rewards. Acquiring, terminals, switching and network operation are out of
  scope.
* **Architecture baseline**: BIAN 14.0. Card Transaction Tracking replaces the
  earlier Credit Card Position Keeping service domain.
* **Rule sources**:
  * [AWS CardDemo](https://github.com/aws-samples/aws-mainframe-modernization-carddemo)
    (Apache-2.0), already translated to S++ with 0 differences on 2,693
    differential cases; see
    [spp-examples/demos/carddemo](https://github.com/lidonge/spp-examples/tree/main/demos/carddemo).
  * [Apache Fineract](https://github.com/apache/fineract) (Apache-2.0):
    repayment allocation, reversal and charge-off concepts.
  * US Regulation Z (12 CFR Part 1026) and the Credit CARD Act of 2009:
    grace period, APR rules, minimum payment, payment allocation, billing
    errors. The rules are designed from the regulation text.
* **Value model**: the credit line and the money are two separate conservation
  spaces. Authorization hold, release, posting, payment, fees and interest are
  transfers in those spaces; a reversal is the reverse transfer. See the
  [BIAN map](docs/bian-map.md#quantum-spaces-and-transfers).

## Public-push gate

Every commit is scanned before it is pushed:

```sh
scripts/install-hooks.sh                         # once per clone
scripts/scan-identifiers.sh --tree               # manual run
scripts/scan-identifiers.sh --commits origin/main..HEAD
```

The scan fails on any identifier from a denylist that is kept outside this
repository (legacy table names, error codes, program and brand names that must
not appear in public material). Maintainers point the script to it with
`--denylist` or `SPP_DENYLIST`. CI runs the same scan when the denylist is
supplied as a repository secret.

## Repository layout

| Path | Content |
| --- | --- |
| `docs/` | P0 documents |
| `spp/` | S++ business sources (from P1) |
| `scripts/` | Identifier scan and the pre-push hook |
| `.github/workflows/` | CI placeholder |

## Licence

Apache License 2.0, see [LICENSE](LICENSE) and [NOTICE](NOTICE). Third-party
sources keep their own licences; see the [licence register](docs/licence-register.md).
