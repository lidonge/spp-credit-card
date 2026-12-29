# cardbilling (P2)

Statement cycle close, interest, grace period and penalty fees. Domain
`spp/src/cardbilling`, tests `spp/tests/cardbilling.spptest` (functional, with
worked arithmetic in the comments). Amounts are integers in minor units, APRs
and rates are in basis points. Sources: Regulation Z (12 CFR 1026) and the CARD
Act, both public domain; no other source.

## Scenarios (BIAN: Credit Card / Billing, Interest, Charge)

| Scenario | What it does | Reg Z |
| --- | --- | --- |
| `configureRegulatoryLimits` | Stores the regime limits: safe-harbour fee amounts (first, repeat) and the least days to the due date. Data, so the annual CFPB adjustment is a data change | 1026.52(b)(1)(ii), 1026.5(b)(2)(ii)(A) |
| `configureBillingTerms` | Per-product APRs (purchase, cash, balance transfer), grace days, minimum interest, minimum payment floor and share, late / returned-payment / over-limit fee amounts. Rejected when a fee is above the safe harbour or the due date is under 21 days | 1026.52(b), 1026.5(b)(2)(ii)(A) |
| `openIncomeBooks`, `openBillingAccount` | The issuer's interest and fee income quanta; the account's billing facts and its money-space balance buckets | |
| `captureDailyBalance` | Daily batch: adds the end-of-day bucket balances into the cycle sums; one insert-only `DayCapture` per account and day makes it idempotent | 1026.7(b)(5) |
| `closeCycle` | Interest per bucket, bucket roll, statement, minimum payment, next cycle | 1026.7(b), 1026.54 |
| `settleDueDate` | At the due date: statement paid in full (grace restored for the next cycle), minimum met or late fee | 1026.5(b)(2)(ii), 1026.52(b) |
| `configureNonReceivingDay` | Adds a day the issuer does not receive payments (holiday, closure) to a regime's calendar; with the weekend term it moves the last timely day of a due date, see [D7](departures.md) | 1026.10(d) |
| `assessFee` | Returned-payment and over-limit fees | 1026.52(b), 1026.56 |

## Due date

`dueOn` is the disclosed due date: statement date plus `graceDays`, or with `dueDayOfMonth` the first such day of the month at
least `graceDays` later (a short month takes its last day, 1026.7(b)(11)(i)(A)). `timelyOn` is the last day a payment is not
late: `dueOn`, or the next day the issuer receives payments when `dueOn` is a weekend (`mailClosedOnWeekends`) or a
`NonReceivingDay` (1026.10(d)); the statement still shows `dueOn`. `settleDueDate` runs from `timelyOn`. See D7 in
[departures.md](departures.md).

## Daily captures

The first cycle starts on the opening date. Each later cycle starts the day after the last statement.
Capture each calendar day in order through the closing date. A repeated identifier or account day
returns `DAY_ALREADY_CAPTURED`. A gap returns `CAPTURE_DAY_MISSING`. Resume at the missing day
with its end-of-day balances before advancing the batch. Capture reads live balances and cannot
reconstruct a historical snapshot. A short cycle returns `CYCLE_NOT_ENDED`. A date before the
cycle or a close that excludes an already captured day returns `CAPTURE_OUTSIDE_CYCLE`.

## Interest

For each bucket, `interest = sum(daily balance) * APR bp / 3,650,000`, rounded
half up (APR / 365 per day). Only the days of the closing cycle are summed, so
there is no two-cycle averaging (1026.54(a)(1)). Interest and fees are not
compounded (they are not in the interest-bearing buckets).

* No grace (`graceRestored = false`): purchases bear interest on billed and new
  balances from the first day of the cycle.
* Grace (`graceRestored = true`, last statement paid in full by its due date):
  new purchases bear none. If the previous cycle itself revolved
  (`lastCycleRevolved`), the part still billed bears trailing interest until it
  is paid.
* Cash advances and balance transfers never have a grace period.
* A positive total below `minInterest` is raised to it; the difference is shown
  as `interestTopUp`.

`settleDueDate` restores grace when timely receipts and the statement's direct
credit cover the full statement balance. A new account starts with grace. See
[Minimum payment](#minimum-payment).

## Statement facts (`Statement`, data, no layout)

Cycle number, days in cycle, closing date, due date, previous balance, purchases,
cash advances, balance transfers, payments and credits, interest per bucket and
total, fees, new balance, minimum due, APRs, average daily balance per bucket,
grace flag, the late fee that applies if the minimum is missed, interest and fees
year to date (restart when the feed says the statement opens a new calendar year).
Activity totals (purchases, cash, transfers, payments) come from the caller, who
reads them from the ledger and the payment allocation; `closeCycle` rejects a close
where `previous + charges + fees + interest - payments` differs from the balances
(`ACTIVITY_MISMATCH`). It also checks each gross debit segment against posted
transactions for this account and cycle, even when principal is fully repaid.
A debit outside the capture window returns `ACTIVITY_OUTSIDE_CYCLE`.
See [statement reconciliation](statement-continuity.md#before-statement-close).
The statement includes postings through its balance snapshot.
Postings after that snapshot remain in the open-cycle buckets for the next statement.
Minimum payment warning (1026.7(b)(12)): `closeCycle` stores on the statement the Appendix M1 style figures (months and total cost
with minimum payments only, the 36-month payment, its total cost and the savings), or a never-pays-off flag when the minimum does not
cover the monthly interest. Exempt: no balance, a minimum that clears the balance, two straight statements paid in full. Simplifications
are in docs/departures.md D6. The warning wording and layout (Sample G-18) belong to the statement presentation, not built here.

### Read-only views

`listStatements` and `listCycleInterest` return an account's closed cycles in
descending cycle order. Both retrieval scenarios take the account and statement
identifiers. A statement outside the account produces the same rejection as an
unknown identifier.

`retrieveStatement` returns the stored statement and seven activity lines.
The lines are the saved totals for purchases, cash advances, balance transfers,
promotional charges, payments and credits, fees, and interest. Payments and
credits are deducted when reconciling the balance. Individual ledger postings
are available separately through `cardledger.browseTransactions`.

`retrieveCycleInterest` uses the statement identifier as the interest
identifier. It returns the charged total and minimum-interest top-up, plus the
effective APR in basis points, average daily balance, interest, and grace for
each balance bucket. The penalty flag and rates come from the historical
statement. The APP SQL reads the closed-cycle snapshot for all four scenarios.
These views supply the business facts for BIAN 14.0 `RetrieveBilling` and
`RetrieveInterest`. [Credit Card OpenAPI](https://github.com/bian-official/public/blob/main/release14.0.0/semantic-apis/oas3%20/yamls/CreditCard.yaml)

## Fees (1026.52(b))

`fee = min(configured amount, safe harbour, dollar amount of the violation)`:
safe harbour is the first or repeat cap (repeat = the same violation type in one
of the previous six cycles); the dollar amount is the minimum payment for a late
or returned payment, the amount over the limit for an over-limit fee. One penalty
fee per event (`sameEventFeeCharged` rejects), one over-limit fee per cycle, only
with the opt-in (1026.56).

## Minimum payment

One formula, in `computeMinimumPayment`, configured per product in `BillingTerms`:
`minPaymentPlusCharges = true` gives `pct * principal + interest + fees`, `false` gives
`pct * whole new balance`; then at least `minPaymentFloor`, at most the new balance, never
below 0. cardpayment reads `Statement.minimumDue` for the preceding cycle.

`settleDueDate` adds the statement's direct debit payments (`Statement.directPaid`) to the
timely payments in `cardpayment.PaymentAccount` for the same statement. Paid >=
statement balance restores grace, paid < minimum makes the late fee due. (Before the
integration this was derived from the remaining billed buckets, which missed payments
allocated to open-cycle buckets.)

## Postings

All in one quantum update per event, over the played `CardBalance` (cardledger) and
`CardLine` (cardaccount); see spp/README.md.

| Event | Quantum update | Transfers |
| --- | --- | --- |
| Interest I | `postInterest` | `InterestIncome.total -> CardBalance.interest : I`; `CardLine.available -> used : I` (bound lifted) |
| Fee F | `postFee` | `FeeIncome.total -> CardBalance.fees : F`; `CardLine.available -> used : F` (bound lifted) |
| Cycle close | `billBuckets` | `cycle<Segment> -> billed<Segment>` for purchase, cash, transfer |

## Penalty APR and the regime

`closeCycle` applies `penaltyAprBp` only while the account's penalty status in `carddelinquency` is ACTIVE. That status is
set only for accounts whose `BillingAccount.regimeCode` is `US-REGZ` (Reg Z 1026.55(b)(4), 1026.9(g), 1026.59; departures D5): a
notice after more than 60 days past due, the rate 45 days after the notice, the end after 6 on-time minimums, a review every six
months. The day counts come from `AgeingPolicy`. An account of another regime never leaves status NONE.

## Statement lookup

A statement is unique by account and cycle. At cycle close the account advances one cycle.
Payment allocation and autopay read the previous cycle's statement. The due run checks
that the supplied statement belongs to the account and immediately precedes the open cycle.
Tests check both the disclosed date and the last timely date, as well as early and on-time runs.

### Changes within a cycle

At daily capture, keep separate billed and open balances for the days when
the penalty is active and its notice has taken effect (1026.9(g)(2)). Run
ageing before capture on a change date. At close apply the bucket's grace
rule to both bases. Sum the ordinary and penalty products before rounding
once per bucket. The displayed APR is the higher rate used in that cycle
and the ADB covers the entire cycle. Pre-existing aggregate-only cycles
without daily rate evidence retain the former single-rate calculation.
