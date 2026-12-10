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
