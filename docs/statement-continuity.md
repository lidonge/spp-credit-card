# Statement and repayment continuity

## Orders

* At close the issuer moves this account's open principal into the matching billed buckets and charges interest at the product rates through the last captured day.
* The holder pays the remaining target from the agreed debit account to the selected statement, at par and up to funds available for a local debit.
* For an external debit the channel pays the planned amount into clearing under the order ID. A return reverses that receipt once under the same ID.

These are the existing transfers in [Billing](billing.md#postings) and
[Autopay payments and receipts](../spp/README.md#autopay-payments-and-receipts).
Checks, ageing and receipt retrieval move no funds. No additional books, positions,
counters or ordinary writes are needed.

## Before statement close

[12 CFR 1026.7(b)(2), (3), (5), (10)](https://www.law.cornell.edu/cfr/text/12/1026.7)
distinguishes transactions, credits, interest bases and the closing balance.
The issuer's [daily capture](billing.md#daily-captures) and
[statement facts](billing.md#statement-facts-statement-data-no-layout) rules use one
ordered series per account and a separate activity total per segment.
The net equation alone loses equal and opposite errors.

Use the account and cycle stamped by cardledger.stampPosting. As in
[transactionPeriodTotals](../spp/resources/mappers/cardledger.xml), count posted
purchases only for debit totals. Check their posting dates against the inclusive
capture window and compare all four gross totals before applying payments.
A fully paid cash advance still belongs on the cash line. For balances supplied
without debit history, the open segment balances are the available evidence.
Keep the existing net reconciliation for credits, fees and interest.
A rejected close leaves the captures, balances and statement ID available for retry.

## Timely payment and collections

[Billing minimum payment](billing.md#minimum-payment) adds the statement's direct
payment to the channel shares credited to that statement. For an [overlapping window](billing.md#overlapping-payment-windows), apply only the earlier minimum first. Apply the same rule to the last timely
minimum, outstanding amount, days past due and contact milestones. Use the stored
dates per [D7](departures.md), including legacy fallback. The common calendar
for all channels is issuer policy. [12 CFR 1026.10(d)](https://www.law.cornell.edu/cfr/text/12/1026.10)
distinguishes mail from other channels. [12 CFR 1026.55(b)(4)](https://www.law.cornell.edu/cfr/text/12/1026.55)
addresses missed minimum payments. The existing penalty and cure thresholds stay in place.

## External collection and enquiry

[BIAN Payment Order Initiation 14.0](https://github.com/bian-official/public/blob/main/release14.0.0/semantic-apis/oas3%20/yamls/PaymentOrderInitiation.yaml)
defines ExchangeOrderInitiation and RetrieveConfirmation. The issuer's
[receipt contract](bian-api.md#autopay-receipts) pairs the card account with
the payment ID. The order fixes the statement and amount. Validate that link
before allocation. Look up the stored order by its own ID even when a later
cycle is open. A receipt is channel evidence. Only applyPayment and reversePayment
move external funds, with their existing duplicate guards. RESTORE resolves
a receipt and does not initiate a second collection.

The [external funding policy](../spp/README.md#autopay-payments-and-receipts)
allows one order per statement. Preview and execution check the same order
key even after a mandate change. For each new order that follows a return,
the issuer keeps the preceding return ID in the existing order record.
This preserves the evidence for two consecutive returns if a channel first
confirms the second payment and then returns it. Only the latest order changes
the mandate's failure count. The ID records the relationship at order time
so a late update on an older order cannot rewrite that decision.

## Open product questions

There is no historical balance reconstruction after the live books advance.
Channel-specific holiday calendars and transitional due-date changes need product
terms. Local transfers use the execution date supplied by the bank.
A new collection after a reversed external payment needs its own mandate and
identifier policy. These cases are outside the existing orders.

A cancellation stops future plans. Orders already issued still accept receipts
under the original account and order ID. Update the failure count only if the
current mandate names that statement as its latest run.
