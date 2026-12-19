# Writes and reads of the quantum-transfer scenarios

Rule (A-576): a scenario that makes quantum transfers writes the transfers and one final business journal record.
Every other ordinary insert or update needs a business or regulatory basis, or it goes. Totals that can be derived
from quantum positions or journals are queries, not counters; concurrency comes from quantum CAS and bounds, with
bounded retry (A-556) for version conflicts, not from lock rows. This page lists what each of the 38 scenarios with
`->` writes and reads, what was removed, what is kept and why, and the gaps that remain.

Legend: Q = quantum updates, J = business journal record, O = other ordinary writes (longest path), L = locked reads.

## What changed

| Change | Scenarios | Effect |
| --- | --- | --- |
| Clearing control totals are sums over the records (`sumNetworkClearing`, APP SQL); `NetworkClearing` keeps only the tolerance and the settlement hold | ingestPresentment, settleWithNetwork, settleChargebackWithNetwork, reconcileNetwork | the per-network row is no longer written or locked by clearing, cash settlement or chargeback collection: 3 O and 1 L fewer, and no global serialization point per network |
| Business journal added | changeCreditLimit, changeAccountStatus (`AccountChange`); assessFee, settleDueDate (`FeeCharge`); reverseTransaction (`TransactionReversal`); reversePayment (`PaymentReturn`); refundCreditBalance (`CreditRefund`); reversePoints (`RewardReversal`); expirePoints (`RewardExpiry`) | every scenario with `->` now ends with a journal record |
| Row cache of reference and master data (`readCache: caffeine;`) | not applied, see gap G4 | the 13 tables below were tried; the native test build fails without the optional cache module |

The journal keys come from data the scenario already has: the transaction (`TransactionReversal`), the payment
(`PaymentReturn`), the transaction and the amount refunded so far (`RewardReversal`), the expiry day (`RewardExpiry`), or a
change number on the row the scenario already updates for a kept reason (`CardAccount.changeCount`,
`BillingAccount.feeCount`, `PaymentAccount.refundCount`), so no extra read or write is needed for the key.

## Write inventory after the change

| Scenario | Q | J | O kept | Basis of each O |
| --- | --- | --- | --- | --- |
| openCardAccount | raiseLine | CardAccount | - | (CardLine insert opens the position, P) |
| changeCreditLimit | lowerToLimit / raiseToLimit | AccountChange | CardAccount | credit and cash limit are account master data; `lastLimitDecreaseOn` / `limitBeforeDecrease` feed the 1026.9(c)(2)(vi) notice rule and the reduction-only over-limit fee check |
| changeAccountStatus | closeLine (close only) | AccountChange | CardAccount | status: authorization refuses frozen and closed accounts (departures D1) |
| authorize | placeHold | PendingAuthorization | - | |
| expireHold | releaseHold | - (the hold row is the record) | PendingAuthorization.holdStatus | the expiry scan reads OPEN holds; deferred, see open items |
| recoverStandInHold | placeHold | PendingAuthorization | - | |
| waiveFee | refundFee | FeeWaiver | BillingAccount | fee totals (open item 2) |
| closeCycle | postInterest, billBuckets | Statement | BillingAccount | cycle roll: cycleNo and lastStatementOn are needed; the copied statement fields are open item 6 |
| assessFee | postFee | FeeCharge | BillingAccount | fee totals and last penalty cycles (1026.52(a), 1026.52(b), 1026.7(b)(6)), open item 2 |
| settleDueDate | postFee (fee due) | FeeCharge (fee due) | BillingAccount | grace restored and full-paid cycles (1026.7(b)(12)(v)(B)); fee totals, open item 2 |
| settleWithNetwork | settleNetwork | SettlementRecord | - (was 1) | |
| settleChargebackWithNetwork | settleChargeback | RecoveryRecord | - (was 1) | |
| sweepPaymentClearing | sweepPayments | SweepRecord | - | |
| sweepRecoveredCash | sweepRecoveries | SweepRecord | - | |
| chargeOff | writeOff | ChargeOffRecord | CollectionPlan, DelinquencyState | collections stage read by ageing and collections; open item 5 |
| recoverAfterChargeOff | recordRecovery | RecoveryEntry | DelinquencyState | recoveryCount numbers RecoveryEntry; open item 5 |
| openDispute | holdProvisional | DisputeCase | DisputeState | 1026.13 state machine; open item 5 |
| resolveDispute | settleDispute | DisputeOutcome | DisputeState | same |
| openIssuerClaim | holdIssuerClaim | IssuerClaim | - | |
| resolveIssuerClaim | restore / absorbIssuerClaim | ClaimFinding | IssuerClaim.pending | read by the protection sum and the BIAN facade; open item 5 |
| closeNetworkCase | settleNetworkLoss | NetworkClosure | NetworkCase | same |
| bookCardEvent | postJournal | GlJournal | - | |
| reverseCardEvent | postJournal | GlJournal (+ GlReversal) | - | |
| ingestPresentment | bookPosting / bookMerchantCredit / bookReversal, bookPostingFees | ClearingRecord (+ CardTransaction) | PaymentAccount, PendingAuthorization, BillingAccount (fee), replay Payment rows and CardTransaction (reversal) | was 4/5 O and 2 L, now 3/4 O and 1 L (lockBillingAccount, fees only); see open items 1-4 |
| postTransaction | bookPosting, bookFunding, bookPostingFees | CardTransaction | PaymentAccount, PendingAuthorization, BillingAccount (fee) | open items 1, 2, 4 |
| postMerchantCredit | bookMerchantCredit | CardTransaction | PaymentAccount | 1026.11(c) credit-balance clock (`holdingCredit`, `creditSince`), open item 1 |
| reverseTransaction | bookReversal, unbookFunding | TransactionReversal | replay Payment rows, PaymentAccount, PendingAuthorization, CardTransaction.status | 1026.53 reallocation record, original status read by checkReversible; open items 1, 3, 4 |
| applyPayment | receivePayment | Payment | PaymentAccount | paid-on-statement (due date run), receipt sequence (replay order), 1026.11(c) clock; open item 3 |
| reversePayment | returnPayment | PaymentReturn | Payment.returned, PaymentAccount | same |
| refundCreditBalance | payOutCredit | CreditRefund | PaymentAccount | 1026.11(c) clock reset (`holdingCredit`) |
| grantBonusPoints | earnPoints | RewardLot | - | |
| redeemRewardAward | returnPoints | RewardRedemption | RewardLot rows | expiry-ordered lot consumption; open item 7 |
| awardPoints | earnPoints | RewardLot | - | |
| reversePoints | returnPoints | RewardReversal | RewardLot rows | same |
| redeemPoints | redeemForCredit | RewardRedemption | RewardLot rows | same |
| expirePoints | returnPoints | RewardExpiry | RewardLot rows | same |
| assessOverdraftInterest | postOverdraftCharge | OverdraftCharge | - | |
| authorizeStandIn | useDailyAllowance | StandInDecision | - | (StandInBudget insert opens the day's position, P) |

O on the longest path: 36 before, 33 after. Scenarios without a journal: 9 before, 0 after (expireHold keeps the
hold row it updates as its record).

## Open items (not done in this change, with the reason)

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
2. Fee totals on BillingAccount (`cycleFees`, `ytdFees`, `firstYearFees`, `lastLateCycle`, `lastReturnedCycle`,
   `lastOverLimitCycle`, `lastAnnualCycle`) and `lockBillingAccount` on the posting path. `firstYearFees` caps the fees
   of the first year (1026.52(a)): the cap needs a guard, so it should become a quantum room position with bounds
   rather than a journal sum. The other totals can be sums over FeeCharge plus the posted fee amounts. Not done here
   because about 40 test fixtures seed these columns directly and the waiver clamp (`max(ytdFees - amount, 0)`, kept
   by the lead's decision) has to be re-expressed as "compute min(amount, ytd) first, then transfer".
3. Payment-side copies on PaymentAccount (`paidOnStatement`, `paidAfterDue`) and the rewrite of later Payment rows on
   reversal (`storeReplayPayments`). Depend on item 1.
4. `PendingAuthorization.holdStatus` MATCHED/OPEN on postings and reversals, and EXPIRED in expireHold: could be
   derived from the CardTransaction that names the hold, with a unique index as the guard. The expiry scan and the
   BIAN facade read the status, so they need a query first.
5. Dispute, collections and claim states (DisputeState, NetworkCase status, IssuerClaim.pending, DelinquencyState
   recovery totals, CollectionPlan DEFAULTED): derivable from the outcome / closure / finding / recovery / charge-off
   records, but read by the 1026.13 deadlines, ageing and the BIAN facade.
6. closeCycle copies of the last statement onto BillingAccount; reverseCardEvent writes GlReversal and GlJournal (could
   be one record).
7. Reward lots: `PointsBalance.points` (quantum) and the sum of `RewardLot.remaining` record the same fact twice.

## Reads of the quantum-transfer scenarios

Reads are the find, lock and query steps before and inside the transaction (static count, every branch counted).
"Cacheable" marks primary-key reads of reference or master tables without quantum facts that `readCache: caffeine;`
would serve (invalidated by the write set of each committed transaction). Quantum position values (CardBalance,
CardLine, NetworkSettlement, PaymentClearing, PointsBalance, the pools and suspense books) are never cached (A-213);
records read for a duplicate check and state rows that other scenarios write are not cached either.

Cacheable tables: CARD_ACCOUNT, CARD_DEVICE (Card), CARD_AGREEMENT, CARD_PRODUCT, BILLING_TERMS, REGULATORY_LIMITS,
OVER_LIMIT_CONSENT, NETWORK_CLEARING, POSTING_RULE, REWARD_PROGRAM, REWARD_AWARD, POINTS_ACCOUNT_CONTROL,
STAND_IN_ALLOWANCE. NETWORK_CLEARING became cacheable with the change above: clearing no longer writes it. The key is
not set yet because of gap G4.

| Scenario | Reads before | Reads after | Of which cacheable (G4) | Removed |
| --- | --- | --- | --- | --- |
| cardledger.postTransaction | 18 | 18 | 8 | - |
| cardledger.postMerchantCredit | 7 | 7 | 2 | - |
| cardledger.reverseTransaction | 12 | 12 | 2 | - |
| cardledger.ingestPresentment | 22 | 21 | 7 | lockNetworkClearing |
| cardauth.authorize | 7 | 7 | 3 | - |
| cardauth.expireHold | 3 | 3 | 1 | - |
| cardauth.recoverStandInHold | 5 | 5 | 2 | - |
| cardstandin.authorizeStandIn | 3 | 3 | 1 | - |
| cardaccount.openCardAccount | 4 | 4 | 2 | - |
| cardaccount.changeCreditLimit | 3 | 3 | 1 | - |
| cardaccount.changeAccountStatus | 5 | 5 | 2 | - |
| carddelinquency.chargeOff | 7 | 7 | 1 | - |
| carddelinquency.recoverAfterChargeOff | 3 | 3 | 0 | - |
| cardsecured.assessOverdraftInterest | 4 | 4 | 0 | - |
| cardbilling.closeCycle | 9 | 9 | 3 | - |
| cardbilling.assessFee | 11 | 11 | 6 | - |
| cardbilling.settleDueDate | 10 | 10 | 4 | - |
| cardbilling.waiveFee | 5 | 5 | 0 | - |
| cardgl.bookCardEvent | 5 | 5 | 1 | - |
| cardgl.reverseCardEvent | 6 | 6 | 0 | - |
| cardpayment.applyPayment | 9 | 9 | 3 | - |
| cardpayment.reversePayment | 7 | 7 | 0 | - |
| cardpayment.refundCreditBalance | 3 | 3 | 0 | - |
| cardclearing.settleWithNetwork | 4 | 4 | 1 | - |
| cardclearing.settleChargebackWithNetwork | 4 | 4 | 1 | - |
| cardclearing.sweepPaymentClearing | 3 | 3 | 0 | - |
| cardclearing.sweepRecoveredCash | 3 | 3 | 0 | - |
| cardrewards.awardPoints | 5 | 5 | 1 | - |
| cardrewards.reversePoints | 3 | 3 | 0 | - |
| cardrewards.redeemPoints | 9 | 9 | 2 | - |
| cardrewards.expirePoints | 3 | 3 | 0 | - |
| cardrewards.grantBonusPoints | 4 | 4 | 1 | - |
| cardrewards.redeemRewardAward | 7 | 7 | 3 | - |
| carddispute.openDispute | 5 | 5 | 0 | - |
| carddispute.resolveDispute | 8 | 8 | 0 | - |
| carddispute.openIssuerClaim | 5 | 5 | 0 | - |
| carddispute.resolveIssuerClaim | 4 | 4 | 0 | - |
| carddispute.closeNetworkCase | 6 | 6 | 0 | - |
| **Total** | 241 | 240 | 58 | |

| Read (entity) | Cacheable | Scenarios |
| --- | --- | --- |
| BillingAccount | no (locked read) | 2: ingestPresentment, postTransaction |
| BillingAccount | no (state written by other scenarios) | 9: applyPayment, assessFee, closeCycle, ingestPresentment, postTransaction, reversePayment, reverseTransaction, settleDueDate, waiveFee |
| BillingTerms | yes (blocked by G4) | 6: applyPayment, assessFee, closeCycle, ingestPresentment, postTransaction, settleDueDate |
| Card | yes (blocked by G4) | 4: authorize, ingestPresentment, postTransaction, recoverStandInHold |
| CardAccount | yes (blocked by G4) | 12: assessFee, authorize, changeAccountStatus, changeCreditLimit, chargeOff, expireHold, ingestPresentment, openCardAccount, postMerchantCredit, postTransaction, recoverStandInHold, reverseTransaction |
| CardAgreement | yes (blocked by G4) | 7: applyPayment, assessFee, changeAccountStatus, closeCycle, ingestPresentment, postTransaction, settleDueDate |
| CardBalance | no (quantum position) | 21: applyPayment, assessFee, assessOverdraftInterest, authorize, changeAccountStatus, chargeOff, closeCycle, closeNetworkCase, ingestPresentment, openDispute, openIssuerClaim, postMerchantCredit, postTransaction, redeemPoints, refundCreditBalance, resolveDispute, resolveIssuerClaim, reversePayment, reverseTransaction, settleDueDate, waiveFee |
| CardLine | no (quantum position) | 23: applyPayment, assessFee, assessOverdraftInterest, authorize, changeAccountStatus, changeCreditLimit, chargeOff, closeCycle, closeNetworkCase, expireHold, ingestPresentment, openDispute, openIssuerClaim, postMerchantCredit, postTransaction, recoverStandInHold, redeemPoints, resolveDispute, resolveIssuerClaim, reversePayment, reverseTransaction, settleDueDate, waiveFee |
| CardProduct | yes (blocked by G4) | 1: openCardAccount |
| CardTransaction | no (record / duplicate check, must be current) | 6: ingestPresentment, openDispute, openIssuerClaim, postMerchantCredit, postTransaction, reverseTransaction |
| ChargeOffLoss | no (quantum position) | 3: chargeOff, recoverAfterChargeOff, sweepRecoveredCash |
| ChargeOffRecord | no (record / duplicate check, must be current) | 1: recoverAfterChargeOff |
| ClearingRecord | no (record / duplicate check, must be current) | 1: ingestPresentment |
| CollectionPlan | no (state written by other scenarios) | 1: chargeOff |
| CreditLimitNotice | no (state written by other scenarios) | 1: assessFee |
| DelinquencyState | no (state written by other scenarios) | 3: chargeOff, closeCycle, recoverAfterChargeOff |
| DisputeCase | no (record / duplicate check, must be current) | 3: closeNetworkCase, openDispute, resolveDispute |
| DisputeOutcome | no (record / duplicate check, must be current) | 2: closeNetworkCase, resolveDispute |
| DisputeState | no (state written by other scenarios) | 1: resolveDispute |
| DisputeSuspense | no (quantum position) | 6: closeNetworkCase, openDispute, openIssuerClaim, resolveDispute, resolveIssuerClaim, settleChargebackWithNetwork |
| FeeBook | no (quantum position) | 2: ingestPresentment, postTransaction |
| FeeIncome | no (quantum position) | 4: assessFee, resolveDispute, settleDueDate, waiveFee |
| FeeWaiver | no (record / duplicate check, must be current) | 1: waiveFee |
| GlDayClose | no (state written by other scenarios) | 2: bookCardEvent, reverseCardEvent |
| GlJournal | no (record / duplicate check, must be current) | 2: bookCardEvent, reverseCardEvent |
| GlPeriodClose | no (state written by other scenarios) | 2: bookCardEvent, reverseCardEvent |
| GlReversal | no (record / duplicate check, must be current) | 1: reverseCardEvent |
| InterestIncome | no (quantum position) | 3: assessOverdraftInterest, closeCycle, resolveDispute |
| IssuerClaim | no (record / duplicate check, must be current) | 2: openIssuerClaim, resolveIssuerClaim |
| IssuerFunding | no (quantum position) | 3: settleWithNetwork, sweepPaymentClearing, sweepRecoveredCash |
| IssuerPool | no (quantum position) | 4: changeAccountStatus, changeCreditLimit, chargeOff, openCardAccount |
| NetworkCase | no (record / duplicate check, must be current) | 1: closeNetworkCase |
| NetworkClearing | yes (blocked by G4) | 6: ingestPresentment, postMerchantCredit, postTransaction, reverseTransaction, settleChargebackWithNetwork, settleWithNetwork |
| NetworkSettlement | no (quantum position) | 6: ingestPresentment, postMerchantCredit, postTransaction, reverseTransaction, settleChargebackWithNetwork, settleWithNetwork |
| OpeningDisclosure | no (state written by other scenarios) | 1: openCardAccount |
| OverLimitConsent | yes (blocked by G4) | 2: assessFee, authorize |
| OverdraftCharge | no (record / duplicate check, must be current) | 1: assessOverdraftInterest |
| Payment | no (record / duplicate check, must be current) | 2: applyPayment, reversePayment |
| PaymentAccount | no (state written by other scenarios) | 8: applyPayment, ingestPresentment, postMerchantCredit, postTransaction, refundCreditBalance, reversePayment, reverseTransaction, settleDueDate |
| PaymentClearing | no (quantum position) | 4: applyPayment, refundCreditBalance, reversePayment, sweepPaymentClearing |
| PendingAuthorization | no (state written by other scenarios) | 6: authorize, expireHold, ingestPresentment, postTransaction, recoverStandInHold, reverseTransaction |
| PointsAccountControl | yes (blocked by G4) | 2: redeemPoints, redeemRewardAward |
| PointsBalance | no (quantum position) | 6: awardPoints, expirePoints, grantBonusPoints, redeemPoints, redeemRewardAward, reversePoints |
| PointsPool | no (quantum position) | 6: awardPoints, expirePoints, grantBonusPoints, redeemPoints, redeemRewardAward, reversePoints |
| PostingFunding | no (quantum position) | 2: postTransaction, reverseTransaction |
| PostingRule | yes (blocked by G4) | 1: bookCardEvent |
| RecoveryRecord | no (record / duplicate check, must be current) | 1: settleChargebackWithNetwork |
| RegulatoryLimits | yes (blocked by G4) | 4: assessFee, ingestPresentment, postTransaction, settleDueDate |
| RewardAward | yes (blocked by G4) | 1: redeemRewardAward |
| RewardProgram | yes (blocked by G4) | 4: awardPoints, grantBonusPoints, redeemPoints, redeemRewardAward |
| RewardRedemption | no (record / duplicate check, must be current) | 2: redeemPoints, redeemRewardAward |
| RewardsExpense | no (quantum position) | 1: redeemPoints |
| SettlementRecord | no (record / duplicate check, must be current) | 1: settleWithNetwork |
| StandInAllowance | yes (blocked by G4) | 1: authorizeStandIn |
| StandInBudget | no (quantum position) | 1: authorizeStandIn |
| StandInDecision | no (record / duplicate check, must be current) | 3: authorizeStandIn, ingestPresentment, recoverStandInHold |
| Statement | no (record / duplicate check, must be current) | 1: settleDueDate |
| SweepRecord | no (record / duplicate check, must be current) | 2: sweepPaymentClearing, sweepRecoveredCash |
| findAllGlAccounts | no (query by a non-key column; state or G2) | 2: bookCardEvent, reverseCardEvent |
| findHoldsOfAccount | no (query by a non-key column; state or G2) | 1: authorize |
| findLotsOfAccount | no (query by a non-key column; state or G2) | 4: awardPoints, expirePoints, grantBonusPoints, reversePoints |
| findOriginalJournal | no (query by a non-key column; state or G2) | 1: reverseCardEvent |
| findRedemptionLots | no (query by a non-key column; state or G2) | 2: redeemPoints, redeemRewardAward |
| findReplayPayments | no (query by a non-key column; state or G2) | 2: ingestPresentment, reverseTransaction |
| findReversalHistory | no (query by a non-key column; state or G2) | 1: ingestPresentment |
| findRulesOfProduct | no (query by a non-key column; state or G2) | 1: awardPoints |
| nonReceivingDaysIn | no (query by a non-key column; state or G2) | 1: closeCycle |

Necessity check: every read above feeds a decision, an identity check (`identify`), a quantum endpoint or the journal.
The one read that existed only for a removed guard row, `lockNetworkClearing` in ingestPresentment, is gone. Some
checks repeat what a bound already enforces (`checkPaymentsSweepable`, `checkRecoveriesSweepable`, `checkRecoverable`,
the INSUFFICIENT_POINTS part of `checkRedemption`), but the row they read is needed anyway (its existence and its
position as a transfer endpoint), so dropping the check would save no read and would only change the rejection code;
they are kept so behaviour stays identical. The posting paths read `PaymentAccount` only for the payment watermark
(open item 1) and `BillingAccount` with a lock only for the fee totals (open item 2); both go with those items.

## SDK and technical gaps

* **G1 (concurrency, item 1).** No construct orders a calculation over a snapshot of quantum positions against a
  concurrent transfer to those positions except a version-checked ordinary row. What would remove
  `allocationRevision`: either a read-set check on quantum positions read before the transaction ("these positions
  have not moved since I read them", conflict = A-556 retry), or bounded retry of a bound violation (re-plan and rerun,
  as noted for the metering pool) so that exact bounds could be used as a compare-and-set.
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
  than a rerun. The journals added here avoid it by taking their number from a row the scenario already updates.
