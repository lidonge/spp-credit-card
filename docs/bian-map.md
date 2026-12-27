# BIAN map (P0)

How the S++ domains and services of the platform line up with BIAN 14.0
service domains (SD), control records (CR) and behaviour qualifiers (BQ), and
which value transfers each business event makes.

Conventions used below:

* One S++ `domain` per row group. Names are proposals for P1 to P5.
* `Scenario` = a business operation called by a front end or a batch driver;
  only front ends call scenarios.
* `calculate` = pure decision or computation; `query` / `update` = data
  access; `quantum update` = the only place where value moves (`a -> b : x`).
* The BIAN action term (Initiate, Update, Execute, Retrieve, Evaluate, Notify,
  Request, Control) is the operation the scenario realises on the CR or BQ.
* Amounts are integers in minor units of the account currency.

## Domains

| S++ domain | BIAN SD | CR | Main BQs | Phase |
| --- | --- | --- | --- | --- |
| `cardproduct` | Product Directory, Product Design | ProductDirectoryEntry, ProductorServiceSpecification | Servicing, Production | P1 |
| `party` | Party Reference Data Directory | PartyReferenceDataDirectoryEntry | Issuer party and contact references | |
| `cardoffer` | Customer Offer | CustomerOfferProcedure | Card offer and customer response | |
| `cardeligibility` | Customer Product and Service Eligibility | CustomerEligibilityAssessment | Eligibility Check (relationship duration) | |
| `cardaccount` | Credit Card | CreditCardFacility | CreditPlan, IssuedDevice | P1 |
| `carddevice` | Issued Device Administration, Issued Device Tracking | IssuedDeviceAllocation, IssuedDeviceState | DeviceAssignment, InternalNotification | P1 / P3 |
| `cardauth` | Card Authorization | CreditCardAuthorizationAssessment | Authorization, CreditCheck, DeviceCheck, FraudCheck, StandIn | P1 |
| `cardledger` | Card Transaction Tracking | CreditCardPositionLog | CardTransactionEvent | P1 / P2 |
| `cardbilling` | Credit Card; Correspondence | CreditCardFacility; CorrespondenceOperatingSession | Billing, Interest, Charge; Outbound | P2 / P3 |
| `cardpayment` | Credit Card; Payment Order Initiation | CreditCardFacility; PaymentOrderInitiationTransaction | CardPayment, Repayment; OrderInitiation | P2 |
| `carddispute` | Card Case | CardCaseProcedure | Resolution, Chargeback, Arbitration, Consolidation | P3 |
| `carddelinquency` | Delinquent Account Handling, Card Collections | DelinquentAccountProcedure, CardCollectionsProcedure | Assessment, Contact, Resolution, PaymentTerms | P3 / P5 |
| `cardclearing` | Card Clearing, Card Financial Settlement | CardClearingProcedure, CardFinancialSettlementProcedure | Capture, Matching, Reconciliation, FXConversion; Payment, Consolidation | P4 |
| `cardautopay` | Payment Order Initiation | PaymentOrderInitiationTransaction | OrderInitiation | P3 |
| `cardrewards` | Reward Points Account, Reward Points Awards and Redemption | RewardPointsLog, RewardPointsTransaction | Capture, Expiration; Award, Redemption | P4 |
| `cardgl` | Financial Accounting | FinancialBookingLog | LedgerPosting | P4 |
| `cardfraudevaluation` | Fraud Evaluation | FraudEvaluationAssessment | RuleSetsandDecisionTrees | P5 |
| `cardfrauddiagnosis` | Fraud Diagnosis | FraudDiagnosisAnalysis | AnalystReview | P5 |
| `cardfraudresolution` | Fraud Resolution | FraudResolutionProcedure | CaseResolution | P5 |

All domains share one quantum store in the single-process deployment, so a
transfer between two domains is a local transfer.

## Services

| S++ domain | Service (kind) | BIAN SD / CR or BQ / action | Rule source |
| --- | --- | --- | --- |
| cardproduct | `registerCardProduct` (Scenario) | Product Directory / CR / Initiate | SD |
| cardproduct | `resolvePricing` (calculate): APR, fees, grace days, minimum-payment rule for a segment | Product Directory / Servicing / Retrieve | CD CBACT04C disclosure groups |
| party | `registerParty`, `changePartyContact`, `viewParty` (Scenario) | Party Reference Data Directory / CR / Register, Update, Retrieve | SD |
| cardoffer | `proposeCardOffer`, `respondToCardOffer`, `viewCardOffer` (Scenario) | Customer Offer / CR / Initiate, record response, Retrieve | SD |
| cardeligibility | `registerEligibilityPolicy`, `assessCardEligibility`, `viewEligibilityAssessment` (Scenario) | Customer Product and Service Eligibility / CR and Eligibility Check / configure issuer policy, Evaluate, Retrieve | SD |
| cardaccount | `openCardAccount` (Scenario) | Credit Card / CR / Initiate | LR, SD |
| cardaccount | `viewCardAccount`, `correctAccountExpiry` (Scenario) | Credit Card / CR / Retrieve, Update | CD COACTVWC, COACTUPC, COACCT01 |
| cardaccount | `changeCreditLimit` (Scenario) | Credit Card / CreditPlan / Update | RZ §1026.9(c) |
| cardaccount | `changeAccountStatus` (Scenario): activate, freeze, close | Credit Card / CR / Control | LR, SD |
| carddevice | `issueCard`, `replaceCard`, `activateCard` (Scenario) | Issued Device Administration / DeviceAssignment / Execute | SD |
| carddevice | `listCards`, `viewCard`, `updateCard` (Scenario) | Credit Card / IssuedDevice / Retrieve, Update | CD COCRDLIC, COCRDSLC, COCRDUPC |
| carddevice | `reportCardStatus` (Scenario): lost, stolen, blocked | Issued Device Tracking / InternalNotification / Notify | SD |
| cardauth | `authorize` (Scenario) | Card Authorization / Authorization / Execute | CD COPAUA0C |
| cardauth | `assessDevice` (calculate) | Card Authorization / DeviceCheck / Evaluate | CD CBTRN02C, COCRDUPC |
| cardauth | `requestDeviceReview`, `recordDeviceReview`, `retrieveDeviceReview` (Scenario) | Card Authorization / CR / Request, DeviceCheck / Update and Retrieve | [BIAN 14.0 Card Authorization](https://github.com/bian-official/public/blob/main/release14.0.0/semantic-apis/oas3%20/yamls/CardAuthorization.yaml) |
| cardauth | `assessCredit` (calculate) | Card Authorization / CreditCheck / Evaluate | CD COPAUA0C |
| cardauth | `flagFraud` (Scenario) | Card Authorization / FraudCheck / Update | CD COPAUS2C |
| cardauth | `releaseAuthorization` (Scenario) | Card Authorization / Authorization / Control | Merchant cancellation or partial release before presentment |
| cardauth | `expireHolds` (Scenario, batch) | Card Authorization / Authorization / Control | CD CBPAUP0C |
| cardauth | `listPendingAuthorizations` (Scenario) | Card Authorization / Authorization / Retrieve | CD COPAUS0C, COPAUS1C |
| cardledger | `postTransaction` (Scenario, including operator entry) | Card Transaction Tracking / CardTransactionEvent / Initiate | CD CBTRN02C, COTRN02C |
| cardledger | `verifyDailyTransaction` (Scenario, called by the batch driver) | Card Transaction Tracking / CardTransactionEvent / Evaluate | CD CBTRN01C |
| cardledger | `reverseTransaction` (Scenario) | Card Transaction Tracking / CardTransactionEvent / Control | FN reverse-replay; SD |
| cardledger | `postMerchantCredit` (Scenario) | Card Transaction Tracking / CardTransactionEvent / Initiate | SD |
| cardledger | `browseTransactions`, `viewTransaction` (Scenario) | Card Transaction Tracking / CardTransactionEvent / Retrieve | CD COTRN00C, COTRN01C |
| cardledger | `reportTransactionPeriod` (Scenario) | Card Transaction Tracking / CardTransactionEvent / report posted totals by account and period | SD |
| cardledger | `maintainTransactionType` (Scenario) | Card Transaction Tracking / CardTransactionEvent / maintain transaction types | CD COTRTLIC, COTRTUPC |
| cardfraudevaluation | `evaluateCardFraud`, `viewFraudAssessment` (Scenario) | Fraud Evaluation / CR and RuleSetsandDecisionTrees / Evaluate, Retrieve | SD |
| cardfrauddiagnosis | `recordFraudDiagnosis`, `viewFraudDiagnosis` (Scenario) | Fraud Diagnosis / AnalystReview / record and retrieve an analyst finding | SD |
| cardfraudresolution | `openFraudCase`, `closeFraudCase`, `viewFraudCase` (Scenario) | Fraud Resolution / CR and CaseResolution / Initiate, record and retrieve a resolution | SD |
| cardbilling | `closeCycle` (Scenario, batch) | Credit Card / Billing / Execute | CD CBSTM03A, CBSTM03B; RZ §1026.7 |
| cardbilling | `accrueInterest` (Scenario, batch), `computeInterest` (calculate) | Credit Card / Interest / Execute | CD CBACT04C; RZ §1026.54, §1026.14 |
| cardbilling | `computeMinimumPayment` (calculate) | Credit Card / Billing / Evaluate | SD; RZ §1026.7(b)(12) |
| cardbilling | `assessFee` (Scenario), `computeFee` (calculate; penalty fees by safe harbour, service fees ANNUAL, CASH_ADVANCE, BALANCE_TRANSFER, FOREIGN from the product terms, first-year cap) | Credit Card / Charge / Execute | RZ §1026.52 |
| cardbilling | `renderStatement` (Scenario) | Correspondence / Outbound / Execute | CD CBSTM03A, CBSTM03B |
| cardpayment | `applyPayment` (Scenario), `allocatePayment` (calculate) | Credit Card / Repayment / Execute | RZ §1026.53, §1026.10; FN allocation rules |
| cardpayment | `payBalance` (Scenario) | Credit Card / CardPayment / Initiate | CD COBIL00C |
| cardpayment | `reversePayment` (Scenario): returned payment | Credit Card / Repayment / Control | FN reverse-replay |
| cardautopay | `setupAutopay`, `cancelAutopay` (Scenario) | Payment Order Initiation / OrderInitiation / Initiate, Control | SD |
| cardautopay | `planAutopay` (Scenario), `recordAutopayOutcome` (Scenario) | Payment Order Initiation / OrderInitiation / Execute, Exchange by payment ID | SD |
| carddispute | `openDispute`, `resolveDispute` (Scenario) | Card Case / Resolution / Initiate, Update | RZ §1026.13 |
| carddispute | `raiseChargeback` (Scenario) | Card Case / Chargeback / Execute | SD |
| carddispute | `openNetworkCase`, `receiveRepresentment`, `filePreArbitration`, `answerPreArbitration`, `fileArbitration`, `closeNetworkCase` (Scenario) | Card Case / Arbitration / Initiate, Update, Execute | network rule summaries |
| carddelinquency | `ageAccounts` (Scenario, batch) | Delinquent Account Handling / Assessment / Execute | LR, SD |
| carddelinquency | `chargeOff`, `recoverAfterChargeOff` (Scenario) | Card Collections / Resolution / Execute | FN charge-off |
| cardledger | `ingestPresentment` (Scenario) | Card Clearing / Capture, Matching / Execute | SD |
| cardclearing | `settleWithNetwork` (Scenario) | Card Financial Settlement / Payment / Execute | SD |
| cardrewards | `awardPoints`, `redeemPoints`, `expirePoints` (Scenario) | Reward Points Awards and Redemption / Award, Redemption; Reward Points Account / Expiration | LR, SD |
| cardgl | `bookCardEvents` (Scenario, batch) | Financial Accounting / LedgerPosting / Execute | FN accounting rules |

Source codes (CD, FN, RZ, SD, LR) are defined in the
[coverage matrix](coverage-matrix.md#legend).

## Quantum spaces and transfers

Value is conserved in separate spaces: credit line and money (below), reward
points and the general ledger (end of this section). A transfer moves an amount
from one quantum to another inside one space; the sum of a space never changes.
A business event that touches several spaces makes its transfers in each,
inside one transaction. A reversal is the same transfers in the opposite direction: there
is no undo log and no pending credit.

### Credit-line space (unit: minor units of credit)

| Quantum | Owner | Meaning |
| --- | --- | --- |
| `IssuerPool.unassigned` | issuer (`cardaccount`) | Minus the credit the issuer has extended |
| `CardLine.available` | card account | Open-to-buy |
| `CardLine.held` | card account | Reserved by approved, not yet posted authorizations |
| `CardLine.used` | card account | Consumed by posted, unpaid balance (principal, interest, fees) |
| `CardLine.protectedCredit` | card account | Credit reserved for unresolved cardholder claims |

Invariant per account: `available + held + used + protectedCredit = credit limit`.
`CardLine.available` has bound `[0, null]`, so an authorization that would
overdraw it fails the transfer and is declined. The bound is lifted for an
account with an over-limit opt-in (RZ §1026.56), for a posting the network has
already cleared (force post, below), for interest, fees, the secured-card
overdraft charge and a dispute re-debit, for a posting or release that draws
nothing from `available`, and for a credit-limit decrease with notice.

The cash advance sub-limit (`CardAccount.cashLimit`) is not a quantum: `assessCredit`
checks unpaid cash (`cycleCash + billedCash`) plus the open cash holds plus the
request against it before the hold is placed.

### Money space (unit: minor units of currency)

| Quantum | Owner | Meaning |
| --- | --- | --- |
| `NetworkSettlement.position` | issuer | Net amount owed to (negative) or by the card network |
| `PaymentClearing.position` | issuer | Funds received from (or refunded to) cardholders, not yet swept |
| `IssuerFunding.position` | issuer | Issuer's own funding account used to settle with the network |
| `PostingFunding.position` | issuer (`cardledger`) | Counterpart of postings not cleared by a network: `BALANCE_TRANSFER` (payout to the other creditor) and `MANUAL_ENTRY` (operator adjustment suspense) |
| `CardBalance.cycle<Segment>` (`cyclePurchase`, `cycleCash`, `cycleTransfer`, `cyclePromo`) | card account | Principal posted in the open cycle, per balance segment |
| `CardBalance.billed<Segment>` (`billedPurchase`, `billedCash`, `billedTransfer`, `billedPromo`) | card account | Principal on the last statement, per segment |
| `CardBalance.interest` | card account | Billed and unbilled interest |
| `CardBalance.fees` | card account | Billed and unbilled fees |
| `CardBalance.creditBalance` | card account | Overpayment owed to the cardholder, held as a negative amount |

`CardBalance` is defined once, in `cardledger`. Every other domain that moves a
bucket (cardbilling, cardpayment, carddispute, carddelinquency, cardrewards)
declares a field-less `Role CardBalance;` and plays it in its APP
(`play CardBalance by cardledger.CardBalance { ... }`); the credit line is played the
same way from `cardaccount.CardLine`. With the one quantum store, a business event
is then one quantum update in the consumer domain that moves its own quanta and the
played ones together, for example a payment:

```spp
quantum update receivePayment(Payment, PaymentClearing, CardBalance, CardLine) {
    cardBalance.fees -> paymentClearing.position : payment.toFees;
    // ... one line per bucket, then the overpayment
    cardBalance.creditBalance -> paymentClearing.position : payment.toCredit;
    cardLine.used -> cardLine.available : payment.amount - payment.toCredit;
}
```
| `InterestIncome.total`, `FeeIncome.total` | issuer | Earned interest and fees |
| `DisputeSuspense.position` | issuer | Provisional credits given during a dispute, and purchase claims held under §1026.12(c) |
| `DisputeSuspense.networkRecoverable` | issuer | Credit confirmed to the cardholder and claimed from the network by chargeback, until `cardclearing.settleChargebackWithNetwork` settles it |
| `DisputeSuspense.absorbed` | issuer | Dispute losses the issuer bears: chargebacks not raised or not recovered, and amounts forfeited under 1026.13(f) |
| `ChargeOffLoss.total` | issuer | Principal, interest and fees written off, less recoveries |
| `ChargeOffLoss.recovered` | issuer | Cash recovered after charge-off, until `cardclearing.sweepRecoveredCash` moves it to `IssuerFunding` |
| `RewardsExpense.position` | issuer (`cardrewards`) | Statement credits given for redeemed points |

The space is zero-sum, so signs are a convention: a positive card-account
quantum is owed by the cardholder, and issuer income quanta (`InterestIncome`,
`FeeIncome`) run negative as income is earned. `CardBalance.*` receivable
quanta are bounded `[0, null]`, `CardBalance.creditBalance` is bounded
`[null, 0]`, and issuer positions are unbounded except where a check needs the
funds: `PaymentClearing.position` and `ChargeOffLoss.recovered` are bounded
`[0, null]` when swept, `DisputeSuspense.position` when a dispute settles.

### Transfer list

| Event | Credit-line space | Money space | Notes |
| --- | --- | --- | --- |
| Open account / raise limit by L | `IssuerPool.unassigned -> CardLine.available : L` | none | Lower limit: reverse, bounded by `available` (bound lifted when the decrease follows a notice) |
| Authorization hold, amount A | `CardLine.available -> CardLine.held : A` | none | Decline = bound violation on `available` |
| Hold release (expiry, cancel, decline after hold), A | `CardLine.held -> CardLine.available : A` | none | |
| Posting matched to a hold, hold H, posted P | `CardLine.held -> CardLine.used : min(H,P)`; if P < H `CardLine.held -> CardLine.available : H-P`; if P > H `CardLine.available -> CardLine.used : P-H` | `NetworkSettlement.position -> CardBalance.cycle<Segment> : P` | Tolerance above H set per network (`NetworkClearing.tolerancePct`) |
| Posting without a hold (force post), P | `CardLine.available -> CardLine.used : P` | `NetworkSettlement.position -> CardBalance.cycle<Segment> : P` | A posting the network cleared (`source` CLEARING, forced or matched above the hold) is booked with the bound of `available` lifted, so the account may go over limit and `cleared + position = settled + recovered` holds; other origins are rejected OVER_LIMIT |
| Operator entry, P | as a posting | `PostingFunding "MANUAL_ENTRY".position -> CardBalance.cycle<Segment> : P` | Not a network posting: stays out of `reconcileNetwork` |
| Balance transfer, P | as a posting | `PostingFunding "BALANCE_TRANSFER".position -> CardBalance.cycleTransfer : P` | The payout to the other creditor; not a network posting |
| Posting to a frozen or closed account | none | none | Rejected ACCOUNT_NOT_OPEN, except a posting the network cleared |
| Merchant credit (refund), R | `CardLine.used -> CardLine.available : r` (r = part applied to principal) | `CardBalance.cycle<Segment> -> NetworkSettlement.position`, then `CardBalance.billed<Segment> -> NetworkSettlement.position` (together r); remainder `CardBalance.creditBalance -> NetworkSettlement.position : R-r` | Segment chosen by the credit |
| Cycle close | none | `CardBalance.cycle<Segment> -> CardBalance.billed<Segment> : x` for purchase, cash, transfer, promo | Bucket move with the amounts captured before the update; keeps grace and allocation exact |
| Interest charge I | `CardLine.available -> CardLine.used : I` | `InterestIncome.total -> CardBalance.interest : I` | Bound lifted: interest may take the account over limit |
| Fee charge F | `CardLine.available -> CardLine.used : F` | `FeeIncome.total -> CardBalance.fees : F` | Fee caps checked in `computeFee` before the transfer |
| Secured-card overdraft interest I (`cardsecured`) | `CardLine.available -> CardLine.used : I` | `InterestIncome.total -> CardBalance.interest : I` | Bound lifted; once a month on the negative daily funding balance |
| Payment received, amount M, allocated a1..an to buckets | `CardLine.used -> CardLine.available : sum(ai)` | `CardBalance.<bucket i> -> PaymentClearing.position : ai` for each bucket; overpayment `CardBalance.creditBalance -> PaymentClearing.position : M - sum(ai)` | Allocation computed by `allocatePayment` (RZ §1026.53) |
| Credit balance refund E | none | `PaymentClearing.position -> CardBalance.creditBalance : E` | RZ §1026.11 |
| Returned payment | reverse of the payment transfers | reverse of the payment transfers | Then a returned-payment fee, if any |
| Dispute provisional credit D = b + c | `CardLine.used -> CardLine.available : b` | `CardBalance.billed<Segment> -> DisputeSuspense.position : b`; `CardBalance.creditBalance -> DisputeSuspense.position : c` | RZ §1026.13(d)(1). Segment of the disputed transaction; b = min(D, billed balance of the segment), c = the part already repaid, credited to the cardholder |
| Dispute won by cardholder, credit W confirmed | related interest and fees given back: `CardLine.used -> CardLine.available` | chargeback raised: `DisputeSuspense.position -> DisputeSuspense.networkRecoverable : W`; not raised: `DisputeSuspense.position -> DisputeSuspense.absorbed : W`; related charges: `CardBalance.interest -> InterestIncome.total`, `CardBalance.fees -> FeeIncome.total` | Settled by `cardclearing.settleChargebackWithNetwork`: `DisputeSuspense.networkRecoverable -> NetworkSettlement.position` (network credit) or `-> DisputeSuspense.absorbed` (written off) |
| Dispute lost by cardholder (upheld part U, finance charge F) | `CardLine.available -> CardLine.used : U + F` (bound lifted) | `DisputeSuspense.position -> CardBalance.billed<Segment> : U` (segment of the disputed transaction); `InterestIncome.total -> CardBalance.interest : F` | Re-debit after notice; a missed deadline moves up to 50.00 of U + F to `DisputeSuspense.absorbed` instead (1026.13(f)) |
| Purchase claim asserted (§1026.12(c)), protected amount C | `CardLine.used -> CardLine.protectedCredit : C` | `CardBalance.cyclePurchase`, `.billedPurchase`, `.interest`, `.fees -> DisputeSuspense.position` (together C) | `holdIssuerClaim`: the amount stays within the limit but out of collection and interest |
| Purchase claim denied | `CardLine.protectedCredit -> CardLine.used : C` | the same four legs back from `DisputeSuspense.position` | `restoreIssuerClaim` |
| Purchase claim upheld | `CardLine.protectedCredit -> CardLine.available : C` | `DisputeSuspense.position -> DisputeSuspense.absorbed : C` | `absorbIssuerClaim` |
| Transaction reversal | reverse of the posting transfers | reverse of the posting transfers | Later payment allocations re-run (FN reverse-replay) |
| Charge-off of balance B | authorization holds released and claims resolved; `CardLine.used -> IssuerPool.unassigned : used`, `CardLine.available -> IssuerPool.unassigned : max(0, available)`; over limit: `IssuerPool.unassigned -> CardLine.available : max(0, -available)` | every billed bucket (`billedPurchase`, `billedCash`, `billedTransfer`, `billedPromo`) and `.interest`, `.fees` `-> ChargeOffLoss.total` (one update) | The account must be frozen first (A-546 class C: freeze, then compute, then transfer); open-cycle buckets must be zero (cycle closed first); amounts are captured before the update; the front end closes the account afterwards |
| Recovery after charge-off, r | none | `ChargeOffLoss.total -> ChargeOffLoss.recovered : r` | Bounded by the net loss; the cash is held in `recovered` until swept |
| Recovery sweep r | none | `ChargeOffLoss.recovered -> IssuerFunding.position : r` | `cardclearing.sweepRecoveredCash`; at most what was recovered |
| Close account (zero balance) | `CardLine.available -> IssuerPool.unassigned : L` | none | Needs `held = used = 0` and no credit balance (CREDIT_BALANCE_OUTSTANDING); refund the credit balance first |
| Network settlement S (issuer pays the net amount owed) | none | `IssuerFunding.position -> NetworkSettlement.position : S`; receiving: the reverse | `cardclearing.settleWithNetwork` |
| Chargeback answered by the network | none | recovered: `DisputeSuspense.networkRecoverable -> NetworkSettlement.position`; given up: `-> DisputeSuspense.absorbed` | `cardclearing.settleChargebackWithNetwork` |
| Payment sweep W | none | `PaymentClearing.position -> IssuerFunding.position : W` | `cardclearing.sweepPaymentClearing`; at most the funds received |

Every row is a list of plain two-party transfers; there is no multi-leg
operator. When a posting or a payment touches both spaces, all its transfers
run in one transaction, so either both spaces move or neither does.

Reward points are a third space (`PointsPool.issued`, `RewardLot.remaining`). It is not
mixed with money: a statement-credit redemption is one transaction with transfers
(lots to pool) and, in the money space, `CardBalance.cyclePurchase -> RewardsExpense.position`
with `CardLine.used -> CardLine.available` for the same amount.

The general ledger is a fourth space (`GlAccount.balance`, debits minus credits, domain
`cardgl`): every journal is one transfer `credit.balance -> debit.balance : amount`, the
accounts picked by the posting rule of the event (`postJournal`).

### Sketch: hold, release and posting in S++

Illustrative only; names and bounds syntax follow the Basic SDK, the code is
not compiled in P0.

```spp
domain cardauth;

Role CardLine {
    business("Card account") String accountId;
    quantum long available;
    quantum long held;
    quantum long used;
}
Contract AuthDecision {
    AuthOutcome outcome;
    long holdAmount;
}

quantum update placeHold(CardLine, AuthDecision) {
    CardLine.available -> CardLine.held : AuthDecision.holdAmount;
}

quantum update releaseHold(CardLine, AuthDecision) {
    CardLine.held -> CardLine.available : AuthDecision.holdAmount;
}

Scenario serial authorize(AuthRequest, CardLine, AuthDecision) {
    assessDevice;
    assessCredit;
    if (AuthDecision.outcome == AuthOutcome.Approved) {
        transaction {
            placeHold bounds { CardLine.available: [0, null]; };
        }
    }
}
```

`assessCredit` computes the decision only; the bound on
`CardLine.available` makes the hold itself the final credit check, so two
concurrent authorizations cannot both spend the same open-to-buy.

### P2 dispute, delinquency, rewards and clearing: where the legs live

Every P2 domain plays the positions it moves and owns the issuer positions of its own business, so each event is one
quantum update in the owning domain (see the section on `CardBalance` above):

| Domain | Owns | Plays | Update |
| --- | --- | --- | --- |
| `carddispute` | `DisputeSuspense` (`position`, `networkRecoverable`, `absorbed`) | `CardBalance`, `CardLine`, `InterestIncome`, `FeeIncome` | `holdProvisional`, `settleDispute`, `settleNetworkLoss`, `holdIssuerClaim`, `restoreIssuerClaim`, `absorbIssuerClaim` |
| `carddelinquency` | `ChargeOffLoss` (`total`, `recovered`) | `CardBalance`, `CardLine`, `IssuerPool` | `writeOff`, `recordRecovery` |
| `cardledger` | `NetworkSettlement`, `PostingFunding`, `CardBalance` | `CardLine` | `bookPosting`, `bookFunding`, `unbookFunding`, `bookReversal`, `bookMerchantCredit` |
| `cardrewards` | `PointsPool`, `RewardLot` (points space), `RewardsExpense` | `CardBalance`, `CardLine` | `returnPoints`, `redeemForCredit` |
| `cardclearing` | `IssuerFunding` | `NetworkSettlement` (cardledger), `DisputeSuspense` (carddispute), `PaymentClearing` (cardpayment), `ChargeOffLoss` (carddelinquency) | `settleNetwork`, `settleChargeback`, `sweepPayments`, `sweepRecoveries` |
| `cardsecured` | none | `CardBalance`, `CardLine`, `InterestIncome` | `postOverdraftCharge` |

`cardledger` plays `CardLine` from `cardaccount`; a posting, a merchant credit and a reversal are one update over the
network position, the balance and the line. Details per domain in [spp/README.md](../spp/README.md).
