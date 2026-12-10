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

## cardpayment

Payment receipt and clearing, allocation (12 CFR 1026.53), credit line
restoration, returned payment reversal and credit balance refund (1026.11).

| Service | Kind | What it does |
| --- | --- | --- |
| `openPaymentClearing` | Scenario | Opens the issuer clearing position and the bank channel position |
| `openPaymentAccount` | Scenario | Opens the credit balance quantum and its six-month watch for an account |
| `applyPayment` | Scenario | Receives a payment, allocates it, clears it and restores the credit line |
| `payBalance` | Scenario | Same, with the amount set to the whole balance (CardDemo COBIL00C) |
| `reversePayment` | Scenario | Returned payment: the same transfers in the opposite direction; returns the minimum due before the return for the returned-payment fee |
| `refundCreditBalance` | Scenario | Pays back a credit balance, on request or after six months |
| `viewPayment` | Scenario (read only) | Reads one payment |
| `allocatePayment` | calculate | The allocation rule |

Allocation rule. The minimum still due (last statement minimum less what the
statement balance already fell by) is the minimum portion; it is applied lowest
APR first, which 1026.53 leaves to the issuer. The rest is applied highest APR
first (1026.53(a)). Fees and interest bear the purchase APR; equal APRs go in the
order fees, interest, purchases, cash advances, balance transfers; inside a
segment billed balance is paid before open-cycle balance. What no bucket can
take becomes a credit balance (owed to the cardholder).

Two money spaces meet in a payment. This domain owns the funds side: the transfers
are `PaymentChannel.position -> PaymentClearing.position : amount` and
`PaymentClearing.position -> PaymentCredit.balance : overpayment`; a returned payment and a
refund run them backwards. The receivable side (the buckets of `cardbilling.BillingBalance`)
is moved by the provider services `remitBuckets` and `restoreBuckets`, because a transfer
needs both quanta in one domain. Money invariants: `PaymentClearing.position` equals the
sum remitted from the buckets, and `PaymentChannel.position + PaymentClearing.position +
PaymentCredit.balance = 0`. The credit line moves with `cardaccount.refundLine` (payment) and
`chargeLine` (return, bound lifted: the account may end over limit).

### Contract needed from other domains

`cardbilling` (branch p2-billing) must add the hooks in
[docs/contracts/cardbilling-payment-hooks.spp](../docs/contracts/cardbilling-payment-hooks.spp)
(`RemittedBook`, `Remittance`, quantum updates `remitBuckets`, `restoreBuckets`) and a table for
`RemittedBook`. `cardbilling.BillingAccount`, `BillingTerms` and `BillingBalance` fields as read by
`cardpayment` are in its Reference declarations. The minimum payment, the due-date check and every
fee (the returned-payment fee, 1026.52(b)) stay in `cardbilling`: after `reversePayment` the front
end calls `cardbilling.assessFee` with the returned `minimumDueBeforeReturn`. Without the hooks the
domain does not compile; the functional tests need them too.

### Open questions

* Basic: an entity with a Date column cannot be updated after its insert in an earlier request
  (`PERSISTENCE_VERSION_CONFLICT`; same as the cardaccount limit change). `cardpayment` avoids
  updating dated rows (returned payments are an append-only `PaymentReturn`; the credit watch keeps
  year * 12 + month and day as integers).
* Faked quantum providers in functional tests need at least one transfer (amount 0 is enough), and
  the journal of a request is netted, so an intermediate leg cannot be asserted.
* Credit balance sign: owed to the cardholder is positive in `PaymentCredit.balance`, not negative as
  in the BIAN map (it sits in the funds space, not in the receivable space).
* `cardbilling` does not yet charge interest and fees to the credit line (`used`); a payment
  restores the line for every bucket, so those charges must reach `cardaccount.chargeLine`.
* Crediting on the day of receipt and the 5 p.m. cut-off (1026.10) are not built.

Empty in P0. P1 adds the first domains (`cardproduct`, `cardaccount`,
`carddevice`, `cardauth`, `cardledger`); see [the BIAN map](../docs/bian-map.md).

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
