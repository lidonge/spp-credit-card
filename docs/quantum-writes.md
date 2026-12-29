# Writes and reads of the quantum-transfer scenarios

Rule (A-576): a scenario that makes quantum transfers writes the transfers and one final business journal record.
Every other ordinary insert or update needs a business or regulatory basis, or it goes. Totals that can be derived
from quantum positions or journals are queries, not counters; concurrency comes from quantum CAS and bounds, with
bounded retry for version conflicts, not from lock rows. This page lists what each of the 41 scenarios with
`->` writes and reads, what was removed, what is kept and why, and the gaps that remain.

Legend: Q = quantum updates, J = business journal record, O = other ordinary writes (longest path), L = locked reads.

## What changed

| Change | Scenarios | Effect |
| --- | --- | --- |
| Clearing control totals are sums over the records (`sumNetworkClearing`, APP SQL); `NetworkClearing` keeps only the tolerance and the settlement hold | ingestPresentment, settleWithNetwork, settleChargebackWithNetwork, reconcileNetwork | the per-network row is no longer written or locked by clearing, cash settlement or chargeback collection: 3 O and 1 L fewer, and no global serialization point per network |
| Business journal added | changeCreditLimit, changeAccountStatus (`AccountChange`); assessFee, settleDueDate (`FeeCharge`); reverseTransaction (`TransactionReversal`); reversePayment (`PaymentReturn`); refundCreditBalance (`CreditRefund`); reversePoints (`RewardReversal`); expirePoints (`RewardExpiry`) | the listed scenarios end with a journal record |
| Row cache of reference and master data (`readCache: caffeine;`) | not applied, see gap G4 | the 13 tables below were tried; the native test build fails without the optional cache module |

The journal keys come from data the scenario already has: the transaction (`TransactionReversal`), the payment
(`PaymentReturn`), the lot and the amount previously refunded (`RewardReversal`), the lot (`RewardExpiry`), the next FeeCharge number from the journal (unique per account), or a
change number on the row the scenario already updates for a kept reason (`CardAccount.changeCount`,
`PaymentAccount.refundCount`).

## Write inventory after the change

| Scenario | Q | J | O kept | Basis of each O |
| --- | --- | --- | --- | --- |
| openBillingAccount | openFeeRoom | BillingAccount | - | first-year allowance created with the account |
| openCardAccount | raiseLine | CardAccount | - | (CardLine insert opens the position, P) |
| changeCreditLimit | lowerToLimit / raiseToLimit | AccountChange | CardAccount | credit and cash limit are account master data; `lastLimitDecreaseOn` / `limitBeforeDecrease` feed the 1026.9(c)(2)(vi) notice rule and the reduction-only over-limit fee check |
| changeAccountStatus | closeLine (close only) | AccountChange | CardAccount | status: authorization refuses frozen and closed accounts (departures D1) |
| authorize | placeHold | PendingAuthorization | - | |
| expireHold | releaseHold | CardTransaction (expiry) | - | claims the remaining hold |
| releaseAuthorization | releaseHold | CardTransaction (merchant release) | - | claims all or part of the remaining hold |
| recoverStandInHold | placeHold | PendingAuthorization | - | |
| waiveFee | refundFee | FeeWaiver | - | waiver leaves the opening allowance consumed |
| closeCycle | postInterest, billBuckets | Statement | BillingAccount | cycle number, last close date and daily accumulator reset |
| assessFee | postFee | FeeCharge | - | first-year room bounded at zero |
| settleDueDate | postFee (fee due) | FeeCharge (fee due) | BillingAccount | grace and full-paid streak, 1026.7(b)(12)(v)(B) |
| settleWithNetwork | settleNetwork | SettlementRecord | - (was 1) | |
| settleChargebackWithNetwork | settleChargeback | RecoveryRecord | - (was 1) | |
| sweepPaymentClearing | sweepPayments | SweepRecord | - | |
| sweepRecoveredCash | sweepRecoveries | SweepRecord | - | |
| chargeOff | writeOff | ChargeOffRecord | - | the record ends ageing and defaults an active plan |
| recoverAfterChargeOff | recordRecovery | RecoveryEntry | - | loss book and per-account recovery bound |
| openDispute | holdProvisional | DisputeCase | - | |
| resolveDispute | settleDispute | DisputeOutcome | - | |
| openIssuerClaim | holdIssuerClaim | IssuerClaim | - | |
| resolveIssuerClaim | restore / absorbIssuerClaim | ClaimFinding | - | |
| closeNetworkCase | settleNetworkLoss | NetworkClosure | - | |
| bookCardEvent | postJournal | GlJournal | - | |
| reverseCardEvent | postJournal | GlJournal | - | unique original event on reversals |
| ingestPresentment | bookPosting / bookMerchantCredit / bookReversal, bookPostingFees | ClearingRecord (+ CardTransaction) | PaymentAccount, replay Payment rows and CardTransaction (reversal) | no billing lock, see items 1, 3 |
| postTransaction | bookPosting, bookFunding, bookPostingFees | CardTransaction | PaymentAccount | open item 1 |
| postMerchantCredit | bookMerchantCredit | CardTransaction | PaymentAccount | 1026.11(c) credit-balance clock (`holdingCredit`, `creditSince`), open item 1 |
| reverseTransaction | bookReversal, unbookFunding | TransactionReversal | replay Payment rows, PaymentAccount, CardTransaction.status | 1026.53 reallocation record, original status read by checkReversible; open items 1, 3 |
| planAutopay (same bank) | payDirectly | - | - | the transfer credits the statement, clears the receivables locally and restores the line |
| applyPayment | receivePayment | Payment | PaymentAccount | paid-on-statement (due date run), receipt sequence (replay order), 1026.11(c) clock; open item 3 |
| reversePayment | returnPayment | PaymentReturn | Payment.returned, PaymentAccount | same |
| refundCreditBalance | payOutCredit | CreditRefund | PaymentAccount | 1026.11(c) clock reset (`holdingCredit`) |
| grantBonusPoints | earnPoints | RewardLot | - | |
| redeemRewardAward | returnPoints | RewardRedemption | - | debit unexpired lots in expiry order |
| awardPoints | earnPoints | RewardLot | - | |
| reversePoints | returnPoints | RewardReversal | - | one refund per prior amount |
| redeemPoints | returnPoints, redeemForCredit | RewardRedemption | - | lot debits and statement credit commit together |
| expirePoints | returnPoints | RewardExpiry | - | one journal line per expired lot |
| assessOverdraftInterest | postOverdraftCharge | OverdraftCharge | - | |
| authorizeStandIn | useDailyAllowance | StandInDecision | - | (StandInBudget insert opens the day's position, P) |

### Fees (item 2)

Opening funds the first-year room from its account reserve. Annual, transfer, cash and foreign fees
consume it with a zero floor in the same transaction as the charge. The posting stores its fee on
CardTransaction. The APP query behind `viewFeeSummary` combines these charges with FeeCharge and
FeeWaiver for the open cycle and carries forward the previous statement's year total. Closing counts
each charge once and resets to the open cycle on a new year. Waivers calculate the smaller of
the refund and year-to-date fees before transferring the refund. The last penalty and annual cycles
come from FeeCharge, whose next number is guarded by its primary key.

### Authorization holds (item 4)

The authorization records the original decision. Before expiry a merchant can call
`releaseAuthorization` with the original `pendingAuthorization.authId`, a unique
`cardTransaction.txnId`, the amount to release in `cardTransaction.amount` and the business
date in `expiryRun.today`. The amount must be positive and at most the remaining hold.
A full release cancels the hold. A subsequent posting draws on available credit under
the usual unmatched posting rules.

The authorization list, cash-limit check, posting lookup and expiry scan deduct releases
from the original reservation. Each release, matched posting or expiry claims the same
unique `A:` key for the amount still held and the authorization. A partial release leaves
a smaller amount for the next claim. An unmatched, rejected or reversed posting uses
its own `T:` transaction key. Reversal therefore frees the match for reuse. Releases and
expiries are excluded from purchase browsing and totals.

### Disputes and collections (item 5)

DisputeState is a query over the case, acknowledgement, chargeback and resolution. A finding
ends claim protection. NetworkClosure supplies the terminal stage and the recovery split. These
views also feed subsequent checks and the facade. ChargeOffRecord overrides ageing, ends the
penalty rate and defaults an active plan. The loss book is shared, so the account's quantum
recovery position also has its own upper bound, the amount written off. The next recovery
number comes from RecoveryEntry.

### Statements and journal reversals (item 6)

The previous statement is unique by account and cycle. Closing reads its grace flags, balance
and year-to-date interest. Payment and autopay use that same statement for the minimum, balance
and last timely date. A local autopay debits the funding account in one quantum update. The
debit balance has a zero floor and the local clearing position has the planned amount as a ceiling.
A second transfer planned against the same opening balance would exceed that ceiling.
An overlapping window splits the debit's destination between the two statements.
The newer statement's clearing leg still covers the full amount. A channel payment
stores both allocations in a single journal entry and the account tally tracks the
newer share. A return removes that share and excludes the returned journal entry
from the older statement's receipts.
A due run checks ownership and cycle, including the following close for an overlapping window.
Ordinary GL entries have a null original event. A reversal names its original in GlJournal
under a unique index, so both the duplicate check and the audit trail use the posting itself.

### Reward lots (item 7)

An award funds the new lot from PointsPool. Each lot has one spendable quantum position with a
zero floor. The account balance and the amount expiring on a given date are sums over hydrated
lot positions. The account table keeps the product and opening date. Neither redemption path
rewrites the lot. Both plan the debits in expiry order, then return points from each selected lot
to the pool. Statement credits move money and restore the line in that same transaction.

The APP reads refunds, points clawed back, the last refund reason and expiry from the journals.
The lot view combines this history with the current position to distinguish spent, expired and
fully reversed lots. A second refund planned from the same prior total conflicts on the journal key.

## Open items

1. `PaymentAccount.allocationRevision` (postings). It is never read, but its write is what orders a posting against a
   concurrent receipt: `stampPosting` stamps the receipt count as the posting's `paymentWatermark`, and a reversal
   replays exactly the receipts after the mark (test "A reversal replays only the receipts after the posting's
   payment watermark"). The replay subtracts the reversed amount from each later receipt's balance snapshot, so it
   is right only if every receipt after the mark saw the posting and none before it did. Two interleavings break
   that once the write goes: the posting reads the count, a receipt commits, then the posting commits (the receipt
   is after the mark but never saw the posting); or a receipt reads the balances, the posting commits, then the
   receipt commits. Today both end in a version conflict on the PaymentAccount row and a retry. A quantum bound
   cannot express this (it limits a position's value, not "nothing moved since I read it"), and a journal unique key
   does not help because the posting and the receipt write different journals. Kept; SDK gap G1 below.
3. Payment-side copies on PaymentAccount (`paidOnStatement`, `paidAfterDue`) and the rewrite of later Payment rows on
   reversal (`storeReplayPayments`). Depend on item 1.

## Reads of the quantum-transfer scenarios

The baseline is the previous inventory after the clearing lock was removed. Opening a billing
account now funds a quantum position, so its reads enter this inventory for the first time.
Reads are the find, lock and query steps before and inside the transaction (static count, every branch counted).
"Cacheable" marks primary-key reads of reference or master tables without quantum facts that `readCache: caffeine;`
would serve (invalidated by the write set of each committed transaction). Quantum position values (CardBalance,
CardLine, NetworkSettlement, PaymentClearing, RewardLot, the pools and suspense books) are never cached (A-213);
records read for a duplicate check and state rows that other scenarios write are not cached either.

Cacheable tables: CARD_ACCOUNT, CARD_DEVICE (Card), CARD_AGREEMENT, CARD_PRODUCT, BILLING_TERMS, REGULATORY_LIMITS,
OVER_LIMIT_CONSENT, NETWORK_CLEARING, POSTING_RULE, REWARD_PROGRAM, REWARD_AWARD, POINTS_ACCOUNT_CONTROL,
STAND_IN_ALLOWANCE. NETWORK_CLEARING became cacheable with the change above: clearing no longer writes it. The key is
not set yet because of gap G4.

| Scenario | Baseline | Current | Cacheable (G4) |
| --- | --- | --- | --- |
| cardledger.postTransaction | 18 | 18 | 8 |
| cardledger.postMerchantCredit | 7 | 7 | 2 |
| cardledger.reverseTransaction | 12 | 12 | 2 |
| cardledger.ingestPresentment | 21 | 21 | 7 |
| cardauth.authorize | 7 | 7 | 3 |
| cardauth.expireHold | 3 | 4 | 1 |
| cardauth.recoverStandInHold | 5 | 6 | 2 |
| cardstandin.authorizeStandIn | 3 | 3 | 1 |
| cardaccount.openCardAccount | 4 | 4 | 2 |
| cardaccount.changeCreditLimit | 3 | 3 | 1 |
| cardaccount.changeAccountStatus | 5 | 5 | 2 |
| carddelinquency.chargeOff | 7 | 7 | 1 |
| carddelinquency.recoverAfterChargeOff | 3 | 4 | 0 |
| cardsecured.assessOverdraftInterest | 4 | 4 | 0 |
| cardbilling.closeCycle | 9 | 13 | 3 |
| cardbilling.assessFee | 11 | 12 | 6 |
| cardbilling.settleDueDate | 10 | 13 | 4 |
| cardbilling.waiveFee | 5 | 6 | 0 |
| cardgl.bookCardEvent | 5 | 5 | 1 |
| cardgl.reverseCardEvent | 6 | 5 | 0 |
| cardpayment.applyPayment | 9 | 13 | 3 |
| cardpayment.reversePayment | 7 | 8 | 0 |
| cardpayment.refundCreditBalance | 3 | 3 | 0 |
| cardclearing.settleWithNetwork | 4 | 4 | 1 |
| cardclearing.settleChargebackWithNetwork | 4 | 4 | 1 |
| cardclearing.sweepPaymentClearing | 3 | 3 | 0 |
| cardclearing.sweepRecoveredCash | 3 | 3 | 0 |
| cardrewards.awardPoints | 5 | 5 | 1 |
| cardrewards.reversePoints | 3 | 4 | 0 |
| cardrewards.redeemPoints | 9 | 9 | 2 |
| cardrewards.expirePoints | 3 | 3 | 0 |
| cardrewards.grantBonusPoints | 4 | 4 | 1 |
| cardrewards.redeemRewardAward | 7 | 7 | 3 |
| carddispute.openDispute | 5 | 5 | 0 |
| carddispute.resolveDispute | 8 | 8 | 0 |
| carddispute.openIssuerClaim | 5 | 5 | 0 |
| carddispute.resolveIssuerClaim | 4 | 5 | 0 |
| carddispute.closeNetworkCase | 6 | 7 | 0 |
| cardbilling.openBillingAccount | 0 | 5 | 4 |
| cardautopay.planAutopay | - | 9 | 0 |
| **Total** | 240 | 267 | 62 |

| Entity or query | Cacheable | Scenarios |
| --- | --- | --- |
| AutopayInstruction | no (current arrangement) | 1 — planAutopay |
| AutopayPayment | no (check for a previous order even after a funding change) | 1 — planAutopay |
| BillingAccount | no (quantum position) | 11 — planAutopay, applyPayment, assessFee, closeCycle, ingestPresentment, openBillingAccount, postTransaction, reversePayment, reverseTransaction, settleDueDate, waiveFee |
| BillingTerms | yes (blocked by G4) | 7 — applyPayment, assessFee, closeCycle, ingestPresentment, openBillingAccount, postTransaction, settleDueDate |
| Card | yes (blocked by G4) | 4 — authorize, ingestPresentment, postTransaction, recoverStandInHold |
| CardAccount | yes (blocked by G4) | 12 — assessFee, authorize, changeAccountStatus, changeCreditLimit, chargeOff, expireHold, ingestPresentment, openCardAccount, postMerchantCredit, postTransaction, recoverStandInHold, reverseTransaction |
| CardAgreement | yes (blocked by G4) | 8 — applyPayment, assessFee, changeAccountStatus, closeCycle, ingestPresentment, openBillingAccount, postTransaction, settleDueDate |
| CardBalance | no (quantum position) | 21 — applyPayment, assessFee, assessOverdraftInterest, authorize, changeAccountStatus, chargeOff, closeCycle, closeNetworkCase, ingestPresentment, openDispute, openIssuerClaim, postMerchantCredit, postTransaction, redeemPoints, refundCreditBalance, resolveDispute, resolveIssuerClaim, reversePayment, reverseTransaction, settleDueDate, waiveFee |
| CardLine | no (quantum position) | 23 — applyPayment, assessFee, assessOverdraftInterest, authorize, changeAccountStatus, changeCreditLimit, chargeOff, closeCycle, closeNetworkCase, expireHold, ingestPresentment, openDispute, openIssuerClaim, postMerchantCredit, postTransaction, recoverStandInHold, redeemPoints, resolveDispute, resolveIssuerClaim, reversePayment, reverseTransaction, settleDueDate, waiveFee |
| CardProduct | yes (blocked by G4) | 1 — openCardAccount |
| CardTransaction | no (record / duplicate check, must be current) | 6 — ingestPresentment, openDispute, openIssuerClaim, postMerchantCredit, postTransaction, reverseTransaction |
| ChargeOffLoss | no (quantum position) | 3 — chargeOff, recoverAfterChargeOff, sweepRecoveredCash |
| ChargeOffRecord | no (quantum position) | 3 — chargeOff, closeCycle, recoverAfterChargeOff |
| ClearingRecord | no (record / duplicate check, must be current) | 1 — ingestPresentment |
| CreditLimitNotice | no (state written by other scenarios) | 1 — assessFee |
| DebitAccount | no (quantum position) | 1 — planAutopay |
| DelinquencyState | no (state written by other scenarios) | 3 — chargeOff, closeCycle, recoverAfterChargeOff |
| DisputeCase | no (record / duplicate check, must be current) | 3 — closeNetworkCase, openDispute, resolveDispute |
| DisputeOutcome | no (record / duplicate check, must be current) | 2 — closeNetworkCase, resolveDispute |
| DisputeSuspense | no (quantum position) | 6 — closeNetworkCase, openDispute, openIssuerClaim, resolveDispute, resolveIssuerClaim, settleChargebackWithNetwork |
| FeeAllowance | no (quantum position) | 2 — ingestPresentment, postTransaction |
| FeeBook | no (quantum position) | 2 — ingestPresentment, postTransaction |
| FeeIncome | no (quantum position) | 4 — assessFee, resolveDispute, settleDueDate, waiveFee |
| FeeWaiver | no (record / duplicate check, must be current) | 1 — waiveFee |
| GlDayClose | no (state written by other scenarios) | 2 — bookCardEvent, reverseCardEvent |
| GlJournal | no (record / duplicate check, must be current) | 2 — bookCardEvent, reverseCardEvent |
| GlPeriodClose | no (state written by other scenarios) | 2 — bookCardEvent, reverseCardEvent |
| InterestIncome | no (quantum position) | 3 — assessOverdraftInterest, closeCycle, resolveDispute |
| IssuerClaim | no (record / duplicate check, must be current) | 2 — openIssuerClaim, resolveIssuerClaim |
| IssuerFunding | no (quantum position) | 3 — settleWithNetwork, sweepPaymentClearing, sweepRecoveredCash |
| IssuerPool | no (quantum position) | 4 — changeAccountStatus, changeCreditLimit, chargeOff, openCardAccount |
| NetworkCase | no (record / duplicate check, must be current) | 1 — closeNetworkCase |
| NetworkClearing | yes (blocked by G4) | 6 — ingestPresentment, postMerchantCredit, postTransaction, reverseTransaction, settleChargebackWithNetwork, settleWithNetwork |
| NetworkClosure | no (closure record) | 1 — closeNetworkCase |
| NetworkSettlement | no (quantum position) | 6 — ingestPresentment, postMerchantCredit, postTransaction, reverseTransaction, settleChargebackWithNetwork, settleWithNetwork |
| OpeningDisclosure | no (state written by other scenarios) | 1 — openCardAccount |
| OverLimitConsent | yes (blocked by G4) | 2 — assessFee, authorize |
| OverdraftCharge | no (record / duplicate check, must be current) | 1 — assessOverdraftInterest |
| Payment | no (record / duplicate check, must be current) | 2 — applyPayment, reversePayment |
| PaymentAccount | no (state written by other scenarios) | 9 — planAutopay, applyPayment, ingestPresentment, postMerchantCredit, postTransaction, refundCreditBalance, reversePayment, reverseTransaction, settleDueDate |
| PaymentClearing | no (quantum position) | 4 — applyPayment, refundCreditBalance, reversePayment, sweepPaymentClearing |
| PendingAuthorization | no (authorization record) | 3 — authorize, expireHold, recoverStandInHold |
| PointsAccountControl | yes (blocked by G4) | 2 — redeemPoints, redeemRewardAward |
| PointsBalance | no (account identity) | 6 — awardPoints, expirePoints, grantBonusPoints, redeemPoints, redeemRewardAward, reversePoints |
| PointsPool | no (quantum position) | 6 — awardPoints, expirePoints, grantBonusPoints, redeemPoints, redeemRewardAward, reversePoints |
| PostingFunding | no (quantum position) | 2 — postTransaction, reverseTransaction |
| PostingRule | yes (blocked by G4) | 1 — bookCardEvent |
| RecoveryRecord | no (record / duplicate check, must be current) | 1 — settleChargebackWithNetwork |
| RegulatoryLimits | yes (blocked by G4) | 5 — assessFee, ingestPresentment, openBillingAccount, postTransaction, settleDueDate |
| RewardAward | yes (blocked by G4) | 1 — redeemRewardAward |
| RewardProgram | yes (blocked by G4) | 4 — awardPoints, grantBonusPoints, redeemPoints, redeemRewardAward |
| RewardRedemption | no (record / duplicate check, must be current) | 2 — redeemPoints, redeemRewardAward |
| RewardsExpense | no (quantum position) | 1 — redeemPoints |
| SettlementRecord | no (record / duplicate check, must be current) | 1 — settleWithNetwork |
| StandInAllowance | yes (blocked by G4) | 1 — authorizeStandIn |
| StandInBudget | no (quantum position) | 1 — authorizeStandIn |
| StandInDecision | no (record / duplicate check, must be current) | 3 — authorizeStandIn, ingestPresentment, recoverStandInHold |
| Statement | no (quantum position) | 2 — planAutopay, settleDueDate |
| SweepRecord | no (record / duplicate check, must be current) | 2 — sweepPaymentClearing, sweepRecoveredCash |
| findAllGlAccounts | no (query by a non-key column; state or G2) | 2 — bookCardEvent, reverseCardEvent |
| findHoldsOfAccount | no (query by a non-key column; state or G2) | 1 — authorize |
| findLotsOfAccount | no (quantum position) | 4 — awardPoints, expirePoints, grantBonusPoints, reversePoints |
| findOriginalJournal | no (query by a non-key column; state or G2) | 1 — reverseCardEvent |
| findRedemptionLots | no (quantum position) | 2 — redeemPoints, redeemRewardAward |
| findReplayPayments | no (query by a non-key column; state or G2) | 2 — ingestPresentment, reverseTransaction |
| findReversalHistory | no (query by a non-key column; state or G2) | 1 — ingestPresentment |
| findRulesOfProduct | no (query by a non-key column; state or G2) | 1 — awardPoints |
| nonReceivingDaysIn | no (query by a non-key column; state or G2) | 1 — closeCycle |
| readClaimStatus | no (current journal query) | 1 — resolveIssuerClaim |
| readDisposition | no (current journal query) | 2 — expireHold, recoverStandInHold |
| readDisputeState | no (current journal query) | 1 — resolveDispute |
| readLotHistories | no (current journal query) | 1 — reversePoints |
| readPostingHold | no (current journal query) | 3 — ingestPresentment, postTransaction, reverseTransaction |
| readCycleDebits | no (current posted debits by account and cycle) | 1 — closeCycle |
| readExternalOrder | no (current order and receipt status) | 1 — applyPayment |
| readEarlierStatement | no (overlapping minimum) | 2 — applyPayment, planAutopay |
| statementsOf | no (adjacent close dates) | 1 — settleDueDate |
| paymentsOf | no (surviving receipts) | 3 — applyPayment, planAutopay, settleDueDate |
| readPriorStatement | no (current statement) | 4 — applyPayment, closeCycle, planAutopay, reversePayment |
| summarizeFees | no (current journal query) | 4 — assessFee, closeCycle, settleDueDate, waiveFee |
| summarizeRecoveries | no (current journal query) | 1 — recoverAfterChargeOff |

The posting paths still read PaymentAccount for the watermark in item 1. A posting with fees
reads the account allowance through FeeAllowance. No path takes the old billing lock.
The journal queries and the quantum reads serve different purposes. For example, a refund
uses prior refunds to calculate what is due and the lot position to limit what can be taken.

## SDK and technical gaps

* **G1 (concurrency, items 1 and 3).** No construct orders a calculation over a snapshot of quantum positions against a
  concurrent transfer to those positions except a version-checked ordinary row. What would remove
  `allocationRevision`: either a read-set check on quantum positions read before the transaction ("these positions
  have not moved since I read them", conflict = A-556 retry), or bounded retry of a bound violation (re-plan and rerun)
  so that exact bounds could be used as a compare-and-set.
* **G2 (read cache, non-key reads).** `readCache` serves primary-key reads only. Reference reads by another key stay
  uncached: `findRulesOfProduct` (RewardRule by product, awardPoints), `nonReceivingDaysIn` (holiday calendar by regime and
  date range, closeCycle), `findAllGlAccounts` (bookCardEvent, reverseCardEvent; GlAccount also holds quantum balances),
  Their tables are small and rarely written, so a cached list query would be the next step if it matters.
* **G4 (read cache, provider module).** With `readCache: caffeine;` on the 13 tables above, the native suite
  (`scripts/build-test.sh`) ran 328 passed and 302 failed: every write to such a table is rejected with
  `PERSISTENCE_SHARED_CACHE_PROVIDER_MISSING: APP key readCache: caffeine needs the appframe-cache module on the
  classpath`, because the generated project does not depend on `com.servpp:appframe-cache` when the APP names a
  shared cache. The BIAN facade build (sandbox emit) passed 221 of 221 with the same key. Fix needed in Basic: the
  generator adds the module when any table names `caffeine` or `valkey` (as the docs ask the user to do by hand for
  `appframe-cache-agreed`). Until then the key stays off here.
* **G3 (journal key on unique-key race).** A journal keyed by a business key turns the rare concurrent duplicate into
  a duplicate-key error; A-556 retries version conflicts only, so this race surfaces as a technical error rather
  than a rerun. This applies to competing postings and expiries of one hold, concurrent refunds from one prior amount, and competing journal sequence numbers. A losing transaction rolls back its transfers.
