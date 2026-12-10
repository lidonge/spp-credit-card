# P2 slice: rewards, general ledger, clearing

Domains `cardrewards`, `cardgl` and `cardclearing` (branch `p2-gl`). Sources in
`spp/src/<domain>/`, tests in `spp/tests/<domain>.spptest`, SQL mappers in
`spp/resources/mappers/` (copied into the generated project by
`scripts/build-test.sh`). Each domain declares its own test application
(`cardrewardsapp`, `cardglapp`, `cardclearingapp`); the platform application
`cardplatform` in `cardproduct.app` has to list the three domains when the P2 branches are
merged.

## cardrewards

Points are a separate zero-sum quantum space (unit: points):
`PointsPool.issued` (issuer, runs negative) and `PointsBalance.points` (cardholder).

| Service | What it does | Transfers |
| --- | --- | --- |
| `maintainRewardProgram`, `maintainRewardRule` | Per product: value of 100 points in minor units, expiry months, smallest redemption. Per product and merchant category: earn multiplier in percent (100 = 1 point per currency unit; category `ALL` is the product default) | none |
| `openPointsPool`, `openPointsAccount` | Open the issuer pool and a cardholder points account | none |
| `awardPoints` | Earn on a posted transaction. points = floor(amount * multiplier / 10000). One lot per transaction (idempotent by transaction id), expiry day = earn day + program months | `PointsPool.issued -> PointsBalance.points` |
| `reversePoints` | Refund or dispute lost: takes back floor(earned * refunded_total / amount) minus what was already taken back, capped by the points left in the lot; the rest is recorded as `unrecovered` | `PointsBalance.points -> PointsPool.issued` |
| `redeemPoints` | Statement credit = floor(points * value per 100 points / 100), oldest lots first. Money space: `CardBalance.cyclePrincipal -> NetworkSettlement.position` through `cardledger.bookRefund` with the counterparty `REWARDS`; credit line: `cardaccount.refundLine` | points back to the pool, plus the two cross-domain legs |
| `expirePoints` | Expires the open lots whose expiry day is on or before the given day, for one account (a batch driver loops over accounts) | `PointsBalance.points -> PointsPool.issued` |

Worked example (product GOLD, 100 points = 100 minor units, 12 months): a 123.45 dining
purchase at 300 percent earns floor(12345 * 300 / 10000) = 370 points; a refund of 50.00 takes back
floor(370 * 5000 / 12345) = 149, the remaining 73.45 the other 221.

Cross-domain calls (only through P1 services): `cardledger.bookRefund` and
`cardaccount.refundLine` (bound), reads `cardaccount.findCardAccount`,
`cardledger.findCardBalance`, `cardledger.findNetworkSettlement`.
Rewards cost is the position of the pseudo counterparty `REWARDS` in cardledger's
`NetworkSettlement`: its position rises by every statement credit. The program
must open that row with cardledger's own scenario. **Contract wished from cardledger**: a
service that credits `CardBalance.cyclePrincipal` against an issuer expense quantum
(`postStatementCredit`), so that the rewards cost is not carried on the network position.

Reg Z: none directly (points are not regulated credit terms). The statement credit is an ordinary credit to the account.

## cardgl

The general ledger is its own zero-sum quantum space: `GlAccount.balance` is debits minus
credits. A journal entry moves the amount from the credit account to the debit account
(`quantum update postJournal`, accounts chosen with `pick` from the chart), so the balances
of all accounts always sum to zero and the runtime's conservation check covers the ledger.

| Service | What it does |
| --- | --- |
| `openGlAccount`, `maintainPostingRule` | Chart of accounts; event type to debit and credit account (accounting rules after the event-to-account idea of Fineract `fineract-accounting`, re-expressed, no code copied) |
| `bookCardEvent` | Books one card event (idempotent by event id); refuses a closed day; a reversal is just the opposite rule (`PURCHASE_REVERSED`) |
| `closeGlDay` | Query `summarizeDay` (SQL: debit and credit totals per GL account, legs unpivoted with UNION ALL), stores the daily balances, refuses a day whose debits and credits differ or that has no entries |
| `viewTrialBalance` | Query (SQL): debits minus credits per account up to a day |
| `verifyGlBalanced` | Query (SQL) total of all balances must be zero, and every account's quantum balance must equal the journal's balance for it |

Worked day (test): purchase 123.45, interest 2.50, fee 35.00, payment 200.00, redemption 10.00 give
debits 37095 and credits 37095; trial balance 1100 = -4905, 1300 = 20000, 2100 = -12345, 4000 = -250,
4100 = -3500, 5000 = 1000, sum 0.

Not built: cash-basis booking, accrual reversal at cycle close, multi-currency, GL export formats.

## cardclearing

The network file is read by an adapter into neutral records (CSV or JSON; ISO 8583 and card
network layouts stay reference-only). A batch driver (front end) calls `ingestPresentment` per
record and then calls cardledger with the returned `PostingRequest`; this domain never calls
cardledger scenarios.

| Service | What it does |
| --- | --- |
| `openClearingNetwork`, `openIssuerFunding` | Network with its match tolerance; issuer funding account |
| `ingestPresentment` | Presentment: matched to an open hold of the same account when amount <= hold * (100 + tolerance) / 100, else forced (no hold). Credit: merchant credit. Reversal: cancels an earlier cleared presentment of the same amount. Unknown card, unknown original, amount mismatch: stored as REJECTED, no transfer. Idempotent by network reference. Returns `PostingRequest.kind` = POST_MATCHED, POST_FORCED, POST_CREDIT, REVERSE or NONE |
| `settleWithNetwork` | Pays what is due (in steps, never above it) or receives what the network owes |
| `reconcileNetwork` | `ClearingSuspense.position + cardledger NetworkSettlement.position` must be zero |
| `viewClearingFileSummary` | Query (SQL): record count and amount per outcome for a file |

Money-space book of the clearing side (all inside this domain):
`NetworkDue.amount -> ClearingSuspense.position` for a presentment, the opposite for a credit or
reversal, `IssuerFunding.position -> NetworkDue.amount` when the issuer pays the network.
**Reason for a separate clearing book**: Basic cannot transfer on another domain's quantum
attribute (`NetworkSettlement.position` is cardledger's), and cardledger has no settlement
payment service. **Contract wished from cardledger**: `settleNetwork(NetworkSettlement, IssuerFunding, SettlementMove)`;
with it the clearing book could be dropped and settlement would pay the real position.

Not built: foreign-currency conversion and the foreign-transaction fee (`FXConversion`), interchange,
chargeback records from the file (P3 `carddispute`).

## Basic findings met on the way

* **Date columns break updates.** An update (not an insert, not a quantum transfer) of a row that has
  a non-key `Date` column fails with `PERSISTENCE_VERSION_CONFLICT`; a `Date` in the key fails with
  `PERSISTENCE_QUERY_IDENTITY_CHANGED`. This, not the quantum, is the likely cause of the
  `changeCreditLimit` and `changeAccountStatus` conflicts noted for cardaccount (it has `openedOn` and
  `expiresOn`). The new domains keep dates in contracts and store days as `YYYYMMDD` longs
  (computed with `d.year * 10000 + d.month * 100 + d.day`) in rows that are updated.
* A read (`findX`) replaces the request's own values of the participant; to update a row, carry the new
  values in a contract and apply them after the read.
* A lone `T[]` participant has no default name: declare `Entity T short t, ts`.
* A scenario cannot call a built-in insert or update when both `T` and `T[]` are participants; write
  `insertT(t)` or `updateT(ts)`.
* Quantum attributes of another domain's Reference cannot be transferred directly (PHY `quantum`
  definitions need QService). Cross-domain value moves go through a bound quantum update of the owner.
* Reference rows can be seeded with `given`, reads are faked with `fake domain.findX returns {...}`; a
  fake `returns {}` yields an empty, not an absent, participant.
