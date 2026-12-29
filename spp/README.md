# S++ sources

The domains of the platform (P1 `cardproduct`, `cardaccount`, `carddevice`, `cardauth`, `cardledger`; P2 `cardbilling`,
`cardpayment`, `cardgl`, `cardclearing`, `carddispute`, `carddelinquency`, `cardrewards`; P3 `cardautopay`), all deployed in the
application `cardplatform`; see [the BIAN map](../docs/bian-map.md). `src` holds SPP, APP and PHY, `tests` the native `.spptest`
suites. Build and test with
`scripts/build-test.sh` (needs JDK 25 and the Basic CLI jar, see the script header).

The quantum-bearing credit line (`CardLine`: available, held, used) is its own entity, separate from
the `CardAccount` master, as in the BIAN map. Other domains read it through a `Reference`.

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

Allocation: the minimum still due (`Statement.minimumDue` in cardbilling less the payments already
counted toward that statement) is applied lowest APR first; the rest highest APR first. Fees and
interest bear the purchase APR, so there are three segments (purchases with fees and interest,
cash, transfers); ties go in that order; inside a segment fees, interest, billed, then open cycle.
`PaymentAccount.paidOnStatement` tracks the channel amount allocated to its
named statement. Billing reads surviving receipts for earlier statements.
See [overlapping payment windows](../docs/billing.md#overlapping-payment-windows)
for minimum priority and the treatment of the carried balance.

Open: crediting on the day of receipt and the 5 p.m. cut-off (1026.10); the deferred-interest
exception of 1026.53(b).

## P2: disputes and delinquency (`carddispute`, `carddelinquency`)

Both play the balance buckets (`cardledger.CardBalance`) and the credit line (`cardaccount.CardLine`) as described above and
own the issuer positions of their business, so each event is one quantum update: `DisputeSuspense` in `carddispute`,
`ChargeOffLoss` in `carddelinquency`. Build and test with `scripts/build-test.sh [--file carddispute.spptest]`.

### carddispute (Reg Z 12 CFR 1026.13, 1026.12(b))

| Service | Rule |
| --- | --- |
| `openDispute` | Notice at most 60 days after the first statement that shows the error (1026.13(b)(1)); acknowledge-by = notice + 30 days (c)(1); resolve-by = the earlier of the next statement date + 2 months (two complete cycles) and notice + 90 days (c)(2); unauthorized use leaves liability min(50.00 or the issuer cap, amount) with the cardholder, none without the (b)(2) conditions or after notice (1026.12(b)); provisional credit = disputed amount - liability, moved off the billed balance of the disputed transaction's segment (purchase, cash, balance transfer, promotional) into the suspense (`holdProvisional`, with the line given back) so it is not due and earns no interest (d)(1); a part the cardholder has already repaid is credited to the credit balance instead. |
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
| `reviewPenaltyApr`, `planPenaltyReview` (readonly) | Reg Z 1026.59: an ACTIVE penalty APR is reviewed at least every six months. `DelinquencyState.nextReviewOn` is set when the rate takes effect (effective date + 6 months). `reviewPenaltyApr` records the review (`PenaltyReview`: due date, review date, `late`, `justified`, evaluation reference): if the factors still justify the rate the next review is due 6 months after this one, otherwise the penalty APR ends at once (the rule allows 45 days) and billing stops applying it. The evaluation of the factors is the issuer's decision and comes with the request; `planPenaltyReview` says whether a review is due on a day. |
| `chargeOff` | Needs stage CHARGE_OFF_ELIGIBLE, a frozen account (freeze, then compute, then transfer), no holds, open cycle closed, and billed buckets = `CardLine.used`. Writes principal, interest and fees to `ChargeOffLoss.total`, returns the line to the issuer pool, records the amounts. The front end closes the account afterwards. |
| `recoverAfterChargeOff` | Books cash against `ChargeOffLoss` (`total -> recovered`), never above the amount written off; `cardclearing.sweepRecoveredCash` moves the recovered cash to `IssuerFunding`. |

### Played positions and what the front end passes

| Domain | Owns | Plays | Updates |
| --- | --- | --- | --- |
| `carddispute` | `DisputeSuspense` (`position`, `networkRecoverable`, `absorbed`; opened by `openDisputeSuspense`) | `CardBalance`, `CardLine`, `InterestIncome`, `FeeIncome` (cardbilling) | `holdProvisional`: billed balance of the segment (and, for a repaid part, the credit balance) to the suspense, line used back to available. `settleDispute`: suspense to network recoverable, absorbed or back to the billed balance of the segment; finance charge from the income book to `interest`; related interest and fees back to the income books; the line follows |
| `carddelinquency` | `ChargeOffLoss` (`total`, `recovered`; opened by `openChargeOffLoss`) | `CardBalance`, `CardLine`, `IssuerPool` | `writeOff`: every billed bucket whole to `total`, the line in use and open to buy to `IssuerPool.unassigned`. `recordRecovery`: `total -> recovered` |

The ageing facts (`AgeingInput`: `hasDue`, `oldestUnpaidDueOn`, `overdueMinimum`, `lastDueCycle`, `lastDuePaidOnTime`) are
derived inside `ageAccount`, `planDelinquencyContact` and `recordDelinquencyContact` by `deriveAgeing`; the request carries
only the run day (`AgeingRun.asOf`). The statement query reads the account's closed cycles and their
direct credits through the billing role. `cardpayment.paymentsOf` supplies receipts that have not been returned.
Ageing adds direct debits and surviving channel shares for each statement.
The amount allocated to the earlier statement reduces the newer share.
Ageing starts after the last timely day, with the disclosed due date as the fallback on older statements.
A later satisfied minimum also settles earlier arrears. Re-ageing excludes statements already due at that point.
For penalty cure, count the direct credit and only receipts with `creditedAfterDue = false`.
The [mixed-payment tests](tests/cardageing.spptest) exercise the real billing and collections queries.

`cardbilling.closeCycle` reads `DelinquencyState.penaltyStatus`. While it is ACTIVE and the terms carry `penaltyAprBp`
(0 = none), each bucket bears the higher of its own APR and the penalty APR; the statement records the rates used and
`penaltyApplied` (1026.7(b)(7)). A notice that has not taken effect changes nothing. The payment allocation order in
`cardpayment` still uses the contract rates. `cardproduct` carries the penalty APR: `CardProduct.penaltyAprBp` (0 = none, range checked, returned by `priceCardProduct`), and a product revision carries it through its billing terms: `scheduleTermsChange` counts a higher `penaltyAprBp` as a price increase (45-day notice, rejection right, first-year and protected-balance rules). The billing terms stay the single source `closeCycle` reads, so an account keeps the penalty APR of its agreement revision.

Tests seed the played rows with `given` and fake the owners' reads; the legs are asserted on the resulting positions.

## P2: rewards and clearing

* `cardrewards` plays `CardBalance` and `CardLine`, owns `RewardsExpense`. `redeemPoints` is one update over three
  spaces (`redeemForCredit`): points back to the pool, the statement credit from the open-cycle purchases to the rewards
  expense, the line back to open to buy. The pseudo counterparty `REWARDS` on the network position is gone.
* `cardclearing` has no money book of its own. What the issuer owes a network is `cardledger.NetworkSettlement.position`,
  played; `settleWithNetwork` is one update (`settleNetwork`) between it and `IssuerFunding`. `NetworkClearing` keeps the
  match tolerance and the settlement hold; the control totals (`cleared`, `settled`, `recovered`) are summed from the
  clearing, settlement and recovery records (`sumNetworkClearing`, APP SQL); reconciliation:
  `cleared + position == settled + recovered`. A posting the network cleared is booked even over the limit, so the
  reconciliation holds; operator entries and balance transfers book against `cardledger.PostingFunding`
  (`MANUAL_ENTRY`, `BALANCE_TRANSFER`, opened by `openFundingPosition`), not the network position.
  `sweepPaymentClearing` moves cardholder funds from `cardpayment.PaymentClearing` to `IssuerFunding` (`sweepPayments`),
  `sweepRecoveredCash` moves recovered cash from `carddelinquency.ChargeOffLoss.recovered` to it (`sweepRecoveries`).

## P3: fees, card replacement, autopay and the lifecycle journey

`cardbilling.assessFee` also charges the service fees of the product terms: `ANNUAL` (once in twelve cycles) and `BALANCE_TRANSFER` (share of
`feeRequest.baseAmount`); `CASH_ADVANCE` (share with a least fee) and `FOREIGN` are charged by the posting flow. All four share the cap of 25 percent
of the initial limit in the first year after opening (departures D3). `carddevice.replaceCard` issues the successor (next sequence, `replacesCard`) and retires the
old card to `REPLACED` in the same transaction (`updateOldCard`, a played role written back to its player).

### Autopay payments and receipts

`cardautopay.planAutopay` looks up the standing arrangement's `fundingAccount` in the bank's
debit accounts. It returns `autopayRun.sameBank`, `statementId` and `amount`. The read-only
`previewAutopayRun` uses the same lookup and calculation. Both count only payments on the
selected statement. The preview shows zero when there is nothing to transfer. Planning
then rejects `NOTHING_DUE` and leaves the statement eligible for a later run.

**Same bank.** The bank opens a `DebitAccount` with `cardaccount.openDebitAccount`.
The account's `available` position holds the funds supplied by the bank. The minimum,
statement balance or fixed target (capped at the statement balance) is reduced by
`PaymentAccount.paidOnStatement` for this statement. The smaller of this remainder
and the available funds moves once from `DebitAccount.available`. In an overlap,
the debit first covers the unpaid earlier minimum, then credits the selected
statement. The target still comes from the selected statement.
A minimum of 7000 with 2000 already credited and 3000 available
transfers 3000. The statement records the transfer for the due date and prevents a
second run. In the same operation the allocated balances move to the statement’s local
clearing position and used credit returns to the line. See [repayment controls](../docs/repayment-controls.md).
The plan returns a blank `paymentId` and finishes without an order or receipt.

**External account.** When the funding account is outside the bank, planning creates one
`AutopayPayment` per statement. Minimum and statement modes deduct the same-statement
credits. Fixed mode caps the requested amount at the remaining balance. The
`autopayRun.paymentId` is `AUTO-` followed by the statement ID. Use it as `payment.paymentId`
when posting with `cardpayment.applyPayment` and reversing with `cardpayment.reversePayment`.
The issuer uses the `AUTO-` prefix for these orders. The `AUTOPAY` channel or an ID
with that prefix triggers the order check. The mandate and billing account must agree. An existing order also prevents another
collection if the customer replaces the mandate with a local account. The issuer
checks the planned card account, statement, amount and open or confirmed status
before posting. A stale order cannot be allocated to the next statement.

`viewAutopayPayment` takes `paymentSelection.accountId` and `paymentSelection.paymentId`.
It returns the external order with its latest receipt status even after cancellation.
The same rejection covers unknown IDs and orders belonging to other accounts.
This is the issuer scenario for [BIAN confirmation retrieval](../docs/statement-continuity.md#external-collection-and-enquiry).
The sandbox HTTP route remains unavailable.

Send the account and the planned ID to `recordAutopayOutcome`. For example, to report a return:

```json
{
  "autopayInstruction": {"accountId": "A1"},
  "autopayOutcome": {"paymentId": "AUTO-S1", "action": "RETURN"}
}
```

`CONFIRM` confirms a planned payment. `RETURN` reports a failed debit or a returned confirmation.
`RESTORE` resolves a return. Callers using `paid` can send `true` for confirmation or `false` for
return. Restoration requires the explicit action so a replayed confirmation cannot undo a return.
Repeated receipts have no effect. A late receipt updates its payment only. For the latest planned
statement, a confirmation or restoration clears the failure count and two consecutive distinct
returns suspend the instruction. A confirmation that is subsequently returned
counts as a return. The new order records the preceding return ID at planning
time so that a provisional confirmation cannot erase that link. An upgrade
needs a nullable `precedingReturnId` string on `AUTOPAY_PAYMENT`. Review in-flight
orders for preceding returns before switching. Receipt restoration changes the
order status without moving money. The cross-domain example is in `tests/cardjourney.spptest`.
