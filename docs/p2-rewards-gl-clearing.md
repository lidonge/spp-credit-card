# P2 slice: rewards, general ledger, clearing

Domains `cardrewards`, `cardgl` and `cardclearing` (branch `p2-gl`). Sources in
`spp/src/<domain>/`, tests in `spp/tests/<domain>.spptest`, SQL mappers in
`spp/resources/mappers/` (copied into the generated project by
`scripts/build-test.sh`). The three domains are deployed in the platform application
`cardplatform` (`cardproduct.app`); the money and credit-line positions they move are played from
cardledger and cardaccount in their APP (see spp/README.md, "Cross-domain value moves").

## cardrewards

Points are a separate zero-sum quantum space (unit: points):
`PointsPool.issued` (issuer, runs negative) and `RewardLot.remaining` (cardholder).

| Service | What it does | Transfers |
| --- | --- | --- |
| `maintainRewardProgram`, `maintainRewardRule` | Per product: value of 100 points in minor units, expiry months, smallest redemption. Per product and merchant category: earn multiplier in percent (100 = 1 point per currency unit; category `ALL` is the product default) | none |
| `openPointsPool`, `openPointsAccount` | Open the issuer pool and a cardholder points account | none |
| `awardPoints` | Earn on a posted transaction. points = floor(amount * multiplier / 10000). One lot per transaction (idempotent by transaction id), expiry day = earn day + program months | `PointsPool.issued -> RewardLot.remaining` |
| `reversePoints` | Refund or dispute lost: takes back floor(earned * refunded_total / amount) minus what was already taken back, capped by the points left in the lot; the view reports the rest as `unrecovered` | `RewardLot.remaining -> PointsPool.issued` |
| `redeemPoints` | Statement credit = floor(points * value per 100 points / 100), oldest lots first | one transaction (`returnPoints` and `redeemForCredit`): points back to the pool; `CardBalance.cyclePurchase -> RewardsExpense.position` (money); `CardLine.used -> CardLine.available` (line) |
| `expirePoints` | Expires the open lots whose expiry day is on or before the given day, for one account (a batch driver loops over accounts) | `RewardLot.remaining -> PointsPool.issued` |

Worked example (product GOLD, 100 points = 100 minor units, 12 months): a 123.45 dining
purchase at 300 percent earns floor(12345 * 300 / 10000) = 370 points; a refund of 50.00 takes back
floor(370 * 5000 / 12345) = 149, the remaining 73.45 the other 221.

Cross-domain: `CardBalance` (cardledger) and `CardLine` (cardaccount) are played in the APP; their reads are
`cardledger.findCardBalance` and `cardaccount.findCardLine`. The rewards cost is the issuer position
`RewardsExpense.position` (opened by `openRewardsExpense`), not a pseudo counterparty on the network position.
The credit must not exceed the open-cycle purchases.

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
| `closeGlPeriod` | Closes a calendar month (YYYYMM, from any date in it). Needs at least one business day with entries, every such day closed by `closeGlDay`, and the month to balance (debits = credits, closing balances sum to zero); stores the totals in `GlPeriodClose` and appends a `GlPeriodAudit` row. Refuses a period that is already closed |
| `reopenGlPeriod` | The only way back: needs a reason and a user and a closed period; sets the status to `REOPENED` and appends an audit row. Days closed by `closeGlDay` stay closed, so only new days can be posted, and each must be closed before the next `closeGlPeriod` |
| `viewPeriodBalances` | Query (SQL): opening, debits, credits and closing balance per account for the month of the date, live from the journal, with the period's close record when there is one |
| `viewPeriodAudit` | The closes and reopens of a period in order |
| `viewTrialBalance` | Query (SQL): debits minus credits per account up to a day |
| `verifyGlBalanced` | Query (SQL) total of all balances must be zero, and every account's quantum balance must equal the journal's balance for it |

Chargeback postings (accrual). Three posting rules cover the receivable that `carddispute` raises and
`cardclearing.settleChargebackWithNetwork` settles; each journal amount equals the quantum moved by the matching update:

| Event type | Debit | Credit | Mirrors |
| --- | --- | --- | --- |
| `CHARGEBACK_CLAIMED` | 1400 Chargeback receivable from network | 1100 Card receivable | `DisputeSuspense.position -> networkRecoverable` (credit confirmed to the cardholder, claimed from the network) |
| `CHARGEBACK_RECOVERED` | 2100 Payable to network | 1400 | `settleChargeback`: `networkRecoverable -> NetworkSettlement.position` (the network owes less; 2100 is the control account that `reconcileSettlementGl` compares with the position) |
| `CHARGEBACK_WRITTEN_OFF` | 5100 Chargeback loss | 1400 | `settleChargeback`: `networkRecoverable -> absorbed` (the issuer's loss) |

Two accounts are added to the chart: 1400 (asset) and 5100 (expense). Rules are data (`maintainPostingRule`), so the
platform needs no code change; tests declare them in the `chart` fixture. Recoveries and write-offs of one claim sum to
the claim, so 1400 returns to zero.

Worked day (test): purchase 123.45, interest 2.50, fee 35.00, payment 200.00, redemption 10.00 give
debits 37095 and credits 37095; trial balance 1100 = -4905, 1300 = 20000, 2100 = -12345, 4000 = -250,
4100 = -3500, 5000 = 1000, sum 0.

Period-end close rule: `bookCardEvent` and `reverseCardEvent` reject (`GL_PERIOD_CLOSED`) any entry whose business date lies in a closed month, whether or not that particular day was closed. Nothing is moved to the open period: the date is a business fact, so the source system resubmits with a date in an open period if the business wants the entry there, or the period is reopened. Earlier open months stay postable while a later month is closed (no forced sequence between periods). The period is the calendar month; fiscal calendars, year-end income-to-equity closing entries and multi-currency revaluation are not built.

Not built: cash-basis booking, accrual reversal at cycle close, multi-currency, GL export formats.

## cardclearing

The network file is read by an adapter into neutral records (CSV or JSON; ISO 8583 and card
network layouts stay reference-only). A batch driver calls `cardledger.ingestPresentment` once per
record, with the posting date for a debit or credit. Clearing acceptance and the ledger effect commit
together. The response describes the applied operation and ledger transaction identifier.

| Service | What it does |
| --- | --- |
| `openClearingNetwork`, `openIssuerFunding` | Network with its match tolerance; issuer funding account |
| `ingestPresentment` | Presentment: matched to an open hold of the same account when amount <= hold * (100 + tolerance) / 100, else forced (no hold). Credit: merchant credit. Reversal: cancels an earlier cleared presentment of the same amount. Unknown card, unknown original, amount mismatch: stored as REJECTED, no transfer. Idempotent by network and record reference. Booking failure rolls back acceptance and permits a retry. Returns `PostingRequest.kind` = POST_MATCHED, POST_FORCED, POST_CREDIT, REVERSE or NONE |
| `settleWithNetwork` | Pays what is due (in steps, never above it) or receives what the network owes |
| `settleChargebackWithNetwork` | The network's answer to a chargeback raised by `carddispute`, one record per answer (idempotent by recovery id), never above `DisputeSuspense.networkRecoverable`. `RECOVERED`: one update (`settleChargeback`) `DisputeSuspense.networkRecoverable -> NetworkSettlement.position`, so the credit is part of what the network owes and is paid out by `settleWithNetwork`. `WRITTEN_OFF`: `networkRecoverable -> absorbed` (the issuer's loss) |
| `reconcileNetwork` | `cleared + cardledger NetworkSettlement.position` must equal `settled + recovered` (`ClearingTotals`, summed from the records by `sumNetworkClearing`; `recovered` = chargeback credits taken into the network position). `viewClearingTotals` returns the three sums |
| `viewClearingFileSummary` | Query (SQL): record count and amount per outcome for a file |

Money: what the issuer owes the network is cardledger's `NetworkSettlement.position`, played here, which the
ledger postings move (negative: the issuer owes). `settleWithNetwork` is one update, `settleNetwork`:
`IssuerFunding.position -> NetworkSettlement.position` when the issuer pays, the opposite when the network pays;
the leg that does not apply moves zero. `NetworkClearing` (no Date, so it can be updated) holds the match tolerance and
the settlement hold. The three control totals are not kept as counters (A-576): `sumNetworkClearing` (APP SQL) sums them
from the records, `cleared` (accepted presentments less credits and reversals, `ClearingRecord`), `settled` (paid less
received, `SettlementRecord`) and `recovered` (chargeback credits from the network, `RecoveryRecord`). No clearing,
settlement or chargeback writes the `NetworkClearing` row, so nothing serializes on it.
Reconciliation: `cleared + position == settled + recovered`.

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
* Quantum attributes of another domain's `Reference` cannot be transferred. Cross-domain value moves use a played
  role (`Role X; take Own as X { mapsame; }`, APP `play X by owner.X { ... }`), see spp/README.md.
* Reference rows can be seeded with `given`, reads are faked with `fake domain.findX returns {...}`; a
  fake `returns {}` yields an empty, not an absent, participant.
