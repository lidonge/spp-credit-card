# Repayment and cycle controls

## Orders

* At par, debit the holder's bank account for the funded part of the agreed target and credit the selected statement once. In the same operation apply that amount to the card receivables and restore the corresponding used credit.
* For a channel receipt apply the remaining minimum at the lowest APR first and the excess at the highest APR first. Reverse a returned receipt by its identifier.
* At close charge interest on each day's eligible balances at the rates then in effect. At the timely cutoff assess a missed minimum once for that statement.
* Release an unconsumed authorization remainder to the card line at expiry.

## Same-bank settlement

[Autopay payments and receipts](../spp/README.md#autopay-payments-and-receipts)
fixes the funding leg and the one-run bound on the statement’s local clearing position.
[Payment allocation](../spp/README.md) and [billing postings](billing.md#postings)
supply the receivable and line legs. The existing mixed-payment example in
cardpayment.spptest requires external clearing to contain only the channel
receipt. Use a separate internal clearing position on the statement for the
retired receivables. This position is the counterpart to the balance buckets,
never a second receipt or an input to the amount paid.

Resolve the product or agreement rates and the live buckets before transfer.
Use cardpayment.allocateBuckets for the minimum, excess, APR ties and billed
priority. Bound the buckets and used line against overdraft. The debit, internal
clearing and credit release share one quantum update. No channel order, ordinary
write or synthetic payment is needed. The next close includes the local payment
once in payments and credits under [statement reconciliation](statement-continuity.md).

## Receipt evidence

[Timely payment and collections](statement-continuity.md#timely-payment-and-collections)
uses each surviving receipt's allocated share. In an overlap, use the
[earlier minimum first](billing.md#overlapping-payment-windows) for both
channel payments and local debits. The historical
minimum portion determines bucket allocation at receipt. A later return can
remove the payment that had filled the minimum. Count only timely amounts for
cure and all surviving amounts for current arrears.

For [12 CFR 1026.53(a)](https://www.law.cornell.edu/cfr/text/12/1026.53),
subtract the statement's direct payment from the minimum still due before
allocating the next channel receipt. Keep the channel tally separate so that
billing counts the direct payment once.

## Due processing

[Billing fees](billing.md#fees-102652b) and
[12 CFR 1026.52(b)(2)(ii)](https://www.law.cornell.edu/cfr/text/12/1026.52)
limit fees for a single event. Persist the assessed cycle with the existing
grace decision on the billing account. Reject a repeat before numbering a
charge or incrementing the consecutive full-payment count.

## Posting cutoff

[Daily captures](billing.md#daily-captures) are final for the captured day.
Use the open cycle start plus its captured day count for the first available
posting date. Reject stale debit dates before consuming a transaction ID,
including matched and forced debit presentments. The caller can resubmit
with the correct open posting date.

## Time of receipt

Like the channel receipt date in [billing minimum payment](billing.md#minimum-payment),
the bank must supply the local execution date in `autopayRun.debitedOn` when
the statement has a cutoff. It cannot precede mandate setup. On or before the
last timely date the funds go to `directPaid`, afterwards to `lateDirectPaid`.
Both reduce the debt and remaining minimum. Only the first restores grace,
avoids a late fee or counts toward timely cure. Both use the same bounded
clearing position so a second run cannot switch dates to debit twice.

## Hold journals

[Hold release](quantum-writes.md) uses the same transaction key space for
merchant reductions, postings and expiry. Reserve the `EXPIRY:` prefix for
the issuer so that a merchant cannot block release of a remaining hold.
