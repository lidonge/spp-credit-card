# S++ sources

Five domains (`cardproduct`, `cardaccount`, `carddevice`, `cardauth`, `cardledger`); see
[the BIAN map](../docs/bian-map.md). `src` holds SPP, APP and PHY, `tests` the native `.spptest`
suites (`tests/pending` holds suites parked on an SDK defect). Build and test with
`scripts/build-test.sh` (needs JDK 25 and the Basic CLI jar, see the script header).

The quantum-bearing credit line (`CardLine`: available, held, used) is its own entity, separate from
the `CardAccount` master, as in the BIAN map. Other domains read it through a `Reference`.

Domains (see [the BIAN map](../docs/bian-map.md)): `cardproduct`, `cardaccount`,
`carddevice`, `cardauth`, `cardledger` (P1), `cardbilling` (P2, branch p2-billing)
and `cardpayment` (P2, below).

## Cross-domain value moves (all P2 domains)

All domains share one quantum store (`transactions { mode: LOCAL; }`, one `cardDb`). A domain
that moves another domain's quanta declares a field-less role and plays it in its APP:

```
// model.spp                              // domain .app
Role CardBalance;                         play CardBalance by cardledger.CardBalance {
take Payment as CardBalance { mapsame; }      accountId = accountId; fees = fees; ...
                                          }
```

The role is found with `findCardBalance by Payment;` and its quanta are ordinary endpoints of
the domain's own quantum updates, so one update moves both spaces and is conservation-checked
as a whole. Owners: `cardledger.CardBalance` (balance buckets, money space) and
`cardaccount.CardLine` (credit line). In functional tests seed the owner's row with
`given CardBalance "A1" { ... }` / `given CardLine "A1" { ... }` and fake the owner's read
(`fake cardledger.findCardBalance returns { ... }`); the journal of a request is netted per
position, so assert positions rather than single legs when one position takes several legs.

## cardpayment

Payment receipt and clearing, allocation (12 CFR 1026.53), credit line restoration, returned
payment reversal and credit balance refund (1026.11).

| Service | Kind | What it does |
| --- | --- | --- |
| `openPaymentClearing`, `openPaymentAccount` | Scenario | Issuer clearing position; per-account payment tally and credit-balance watch |
| `applyPayment` | Scenario | Receives a payment, allocates it, and in one quantum update moves each bucket to clearing, the overpayment from the credit balance and used credit back to open to buy. `paymentRequest.wholeBalance` pays the whole balance (CardDemo COBIL00C) |
| `reversePayment` | Scenario | Returned payment: the same transfers backwards; returns the minimum due before the return for the returned-payment fee (`cardbilling.assessFee`) |
| `refundCreditBalance` | Scenario | Pays back a credit balance, on request or after six months |
| `viewPayment` | Scenario (read only) | Reads one payment |
| `allocatePayment` | calculate | The allocation rule |

Allocation: the minimum still due (`lastMinimumDue` of cardbilling less the payments already
counted toward that statement) is applied lowest APR first; the rest highest APR first. Fees and
interest bear the purchase APR, so there are three segments (purchases with fees and interest,
cash, transfers); ties go in that order; inside a segment fees, interest, billed, then open cycle.
`PaymentAccount.paidOnStatement` (tagged with the statement id) is what cardbilling reads at the
due date for "paid in full" (grace) and "minimum met" (late fee).

Open: crediting on the day of receipt and the 5 p.m. cut-off (1026.10); the deferred-interest
exception of 1026.53(b). Date workarounds (`creditSinceMonth`/`Day`, append-only
`PaymentReturn`) go when the Basic Date-update fix is on Basic main.

## P2: disputes and delinquency (`carddispute`, `carddelinquency`)

Build and test with `scripts/build-test-p2.sh [--file carddispute.spptest]`. It builds `spp/src` plus the stub
domain in `spp/stubs` (a stand-in for `cardbilling`, written from the contract below) and adds the P2 domains to the
deploy list of the application block. Drop `spp/stubs/cardbilling` when the real billing domain merges.

### carddispute (Reg Z 12 CFR 1026.13, 1026.12(b))

| Service | Rule |
| --- | --- |
| `openDispute` | Notice at most 60 days after the first statement that shows the error (1026.13(b)(1)); acknowledge-by = notice + 30 days (c)(1); resolve-by = the earlier of the next statement date + 2 months (two complete cycles) and notice + 90 days (c)(2); unauthorized use leaves liability min(50.00 or the issuer cap, amount) with the cardholder, none without the (b)(2) conditions or after notice (1026.12(b)); provisional credit = disputed amount - liability, moved off the billed balance into the suspense so it is not due and earns no interest (d)(1). |
| `acknowledgeDispute` | Marks the acknowledgement late if after the 30 days. |
| `raiseChargeback` | Records the network case reference. |
| `resolveDispute` | Credit confirmed W of provisional credit P; upheld U = P - W is re-debited with the finance charge F = U x APR bp x days open / 3,650,000 (rounded down) (g)(1); a missed deadline forfeits U + F up to 50.00, principal first (f); W gives back the related interest and fees pro rata W / P (e); W goes to the network receivable if a chargeback was raised, else the issuer absorbs it; pay-by date = resolution + 10 days (g)(2). |

State is split because a row with a `Date` fails its next update in the Basic test repository
(`PERSISTENCE_VERSION_CONFLICT`: the stored JSON snapshot decodes a date as an array and is compared with the
column): `DisputeCase` (dates, insert only), `DisputeState` (status and flags, updated), `DisputeOutcome` (dates and
amounts, written once at resolution).

### carddelinquency

| Service | Rule |
| --- | --- |
| `ageAccount` (one account and day; the batch driver loops) | Days past due from the oldest unpaid minimum; buckets 1-29, 30-59, 60-89, 90-119, 120-149, 150-179, 180+; stages CURRENT, EARLY (1-29), COLLECTIONS (30-89), LATE_COLLECTIONS (90 to charge-off age), CHARGE_OFF_ELIGIBLE (180 by default, `chargeOffDays`); each change is logged in `StageEvent`. Penalty APR (1026.55(b)(4)): above 60 days (`penaltyDays`) a notice is recorded with an effective date 45 days later (1026.9(g), `noticeDays`); the status becomes ACTIVE on that date; it ends after 6 (`cureCount`) consecutive minimum payments received by their due dates; a notice is withdrawn if the account is current before it takes effect. Each statement counts once (by cycle number). |
| `chargeOff` | Needs stage CHARGE_OFF_ELIGIBLE, no holds, open cycle closed, and billed buckets = `CardAccount.used`. Writes principal, interest and fees to `ChargeOffLoss.total`, returns the line to the issuer pool, records the amounts. The front end closes the account afterwards. |
| `recoverAfterChargeOff` | Books cash against `ChargeOffLoss` (`total -> recovered`), never above the amount written off. |

### Contract required from `cardbilling` (stubbed in `spp/stubs/cardbilling`)

Entities, all in `cardbilling`, with these quantum fields: `BilledBalance` (`accountId`; `billedPrincipal`,
`interest`, `fees`), `IssuerIncome` (`incomeId`; `interestTotal`, `feeTotal`), `DisputeSuspense` (`suspenseId`;
`position`, `networkRecoverable`, `absorbed`), `ChargeOffLoss` (`lossId`; `total`, `recovered`). The name
`BilledBalance` avoids a clash with `cardledger.CardBalance`: entity names must be unique in the application.
Atomic quantum updates over them, each taking a `BookMove` (`amount`) where an amount is needed:
`holdDisputedPrincipal(BilledBalance, DisputeSuspense, BookMove)` (billed principal to suspense),
`recoverFromNetwork(DisputeSuspense, BookMove)` (position to networkRecoverable),
`absorbDisputeLoss(DisputeSuspense, BookMove)` (position to absorbed),
`redebitDisputedPrincipal(BilledBalance, DisputeSuspense, BookMove)` (position back to billed principal),
`billDisputeInterest` and `creditDisputeInterest(BilledBalance, IssuerIncome, BookMove)`,
`creditDisputeFees(BilledBalance, IssuerIncome, BookMove)`, `writeOffBalance(BilledBalance, ChargeOffLoss)`
(billed principal, interest and fees, each its whole balance, to `total`), `recordRecovery(ChargeOffLoss, BookMove)`.
Ageing query: entity `AgeingInput`, read by `accountId`: `hasDue`, `oldestUnpaidDueOn`, `overdueMinimum` (still owed
on the oldest statement whose minimum is not satisfied, 0 if none), `lastDueCycle` (number of the latest statement
whose due date has passed), `lastDuePaidOnTime` (its minimum was received by its due date). Billing and payment derive
it from statements and applied payments. Billing reads `carddelinquency.DelinquencyState.penaltyStatus` to apply the
penalty APR.
From the P1 domains: `cardledger.findCardTransaction` and `findCardBalance` (open-cycle principal must be zero),
`cardaccount.chargeLine`, `refundLine`, `closeLine`, `findCardAccount`, `findIssuerPool`.

Tests fake these providers; the dispute tests assert the amounts handed to the value legs on the reply
(`reply.resolution.*`), not the legs themselves.
