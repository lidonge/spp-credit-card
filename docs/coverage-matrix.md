# Coverage matrix

Issuer-side capabilities of the S++ Open Credit Card Platform, per BIAN 14.0
service domain, with the source each rule comes from and its status.

BIAN names and behaviour qualifiers (BQ) are taken from the
[BIAN 14.0 OpenAPI files](https://github.com/bian-official/public/tree/main/release14.0.0/semantic-apis/oas3%20/yamls).
Card Transaction Tracking defines `CreditCardPositionLog` and
`CardTransactionEvent` in 14.0. Its operation context comes from
[Credit Card Position Keeping in 13.0](https://bian.org/servicelandscape-13-0-0/object_22.html?object=40763)
because the 14.0 `paths` section is empty.

## Legend

**Source**

| Code | Meaning |
| --- | --- |
| CD | AWS CardDemo program (upstream commit `59cc6c2`). Program names are the upstream file names. |
| FN | Apache Fineract module or class (`develop` at `de0e825`); concept and algorithm reference, re-expressed in S++. |
| RZ | Regulation Z, 12 CFR Part 1026 (as amended by the Credit CARD Act of 2009). Rules designed by us from the regulation text. |
| SD | Self-designed (no external rule text). |
| LR | Private legacy reference: business behaviour re-expressed with new names. No legacy text or identifiers are used. |

**Status**

| Status | Meaning |
| --- | --- |
| translated | S++ exists in [spp-examples/demos/carddemo](https://github.com/lidonge/spp-examples/tree/main/demos/carddemo) with 0 differences against the COBOL; it is recomposed into the platform domains with modern names |
| spec | A business-rule specification exists for the CardDemo program; S++ not written yet |
| built | S++ written in this repository with passing functional tests on the Basic SDK (see the linked notes for scope) |
| design | To be designed in S++ from the cited source |
| port | Algorithm to re-express in S++ from the cited Fineract code |
| built | S++ exists in this repository (spp/src) and its native tests pass in CI; cross-domain calls are faked per domain in those tests |
| out | Out of scope (acquirer side, network operation, or a bank-specific external system); at most an adapter interface |

**Phase** is the proposed delivery phase: P1 core account, card, authorization
and posting; P2 statement cycle, interest, minimum payment, payment allocation
and reversal; P3 fees, disputes, delinquency, rate changes and notices; P4
clearing and settlement files, general ledger, rewards; P5 collections,
charge-off, fraud and stand-in adapters.

## Phase P3 plan: the card lifecycle end to end

P1 and P2 cover the money paths. P3 closes the gaps that stop a demo from running one card from application
to dispute, chosen by value for that journey:

| Step | Gap | Domain | Status |
| --- | --- | --- | --- |
| 1 | Fees from the product terms: annual, cash-advance, balance-transfer and foreign-transaction fees under the shared first-year cap | `cardbilling` | built |
| 2 | Card renewal and replacement, retiring the old number | `carddevice` | built |
| 3 | Autopay (standing payment instruction) | `cardautopay` (new) | built |
| 4 | Lifecycle journey: open, activate, issue, annual fee, purchases, statement, short payment, late fee, replacement, dispute | `spp/tests/cardjourney.spptest` (one test, all domains) | built |
| later | Over-limit authorization consent, delinquency contact, issuer claims, cardholder agreements, product revisions and credit-limit decrease notices | `cardauth`, `carddelinquency`, `carddispute`, `cardproduct`, `cardaccount` | built |

The journey is ONE native test of the `cardplatform` deployment (account A1, limit 500000): every step requests the real scenario of
its own domain and every cross-domain read and move runs for real, with no `fake` and no seeded row (Basic fix for sdk-notes G3).
Finding: `openBillingAccount` leaves `initialLimit` to the caller, so the front end passes the credit limit (the first-year
fee cap is a share of it) and the governing `regimeCode` (departures D5); deriving it from the credit line would be a model change. The runner checks quantum
conservation after every request; the steps assert the credit line invariant (available + held + used = limit)
and that no bounded position went negative.

## Matrix

### Card Authorization (CR `CreditCardAuthorizationAssessment`)

| BQ | Capability | Source | Status | Phase |
| --- | --- | --- | --- | --- |
| Authorization | Approve or decline a purchase or cash request against open-to-buy; approval places a hold | CD COPAUA0C | built | P1 |
| CreditCheck | Open-to-buy = available credit line (limit minus posted balance minus holds); cash sub-limit | CD COPAUA0C; SD (cash sub-limit) | built | P1 |
| DeviceCheck | Card status, expiry date, card-to-account link | CD CBTRN02C (expiry, card reference), COCRDUPC (status) | built | P1 |
| DeviceCheck | Request manual review of a stored authorization's card status, expiry or account link, record the evidence reference and decision, and retrieve the review by its authorization and review identifiers | [BIAN 14.0 Card Authorization](https://github.com/bian-official/public/blob/main/release14.0.0/semantic-apis/oas3%20/yamls/CardAuthorization.yaml) | built (`requestDeviceReview`, `recordDeviceReview`, `retrieveDeviceReview`). Review results are retained separately from the authorization decision. | P1 |
| FraudCheck | Record and flag a suspected fraudulent authorization | CD COPAUS2C | built | P1 |
| FraudCheck | Fraud scoring | external scoring engine | out (typed interface `cardadapters.scoreFraud`) | P5 |
| Authorization | Merchant cancellation or partial release before presentment, expiry of the remaining hold | CD CBPAUP0C; SD (expiry days per MCC group) | built | P1 |
| Authorization | Pending-authorization inquiry (summary and detail) | CD COPAUS0C, COPAUS1C | built | P1 |
| Authorization | Over-limit authorization only with evidenced cardholder opt-in. Revocation stops new over-limit holds. Existing holds remain valid for clearing | RZ §1026.56 | built | P3 |
| StandIn | Stand-in limits when the issuer host is unavailable | SD | built (`cardstandin` purchase caps per transaction and per account/day, durable decisions by authorization identifier). External stand-in advice has a typed interface in `cardadapters`. | P5 |
| Authentication | PIN, CVV, 3-D Secure verification | HSM / ACS | out (typed interface `cardadapters.verifyCardholder`, opaque credential references) | P5 |

### Card Transaction Tracking (CR `CreditCardPositionLog`, BQ `CardTransactionEvent`)

| BQ | Capability | Source | Status | Phase |
| --- | --- | --- | --- | --- |
| CardTransactionEvent | Post a cleared transaction: card and account validation, over-limit and expiry rejects, balance and cycle totals | CD CBTRN02C | built | P1 |
| CardTransactionEvent | Daily transaction file verification against card and account | CD CBTRN01C | built | P1 |
| CardTransactionEvent | Match a posting to its authorization; release or adjust the hold | SD | built | P1 |
| CardTransactionEvent | Transaction journal: list, view, manual add | CD COTRN00C, COTRN01C, COTRN02C | built (`browseTransactions`, `viewTransaction`, operator input to `postTransaction`) | P1 |
| CardTransactionEvent | Transaction types and categories maintenance | CD COTRTLIC, COTRTUPC | built | P1 |
| CardTransactionEvent | Account-level period report of posted transaction counts and purchase and merchant-credit totals | SD | built (`reportTransactionPeriod`) | P2 |
| CardTransactionEvent | Reverse a posted transaction (exact reverse transfers) and re-run later allocations | FN `ReprocessLoanTransactionsService`, `LoanRepaymentChargebackCommandHandler`; SD | built (cardledger and cardpayment): reverse the original legs and replay later allocations in receipt order | P2 |
| CardTransactionEvent | Merchant credit (refund) | SD | built (cardledger): open then billed principal in the selected segment, with surplus to the cardholder credit balance | P2 |

### Credit Card (CR `CreditCardFacility`)

| BQ | Capability | Source | Status | Phase |
| --- | --- | --- | --- | --- |
| (CR) | Card account inquiry, credit and cash limit changes, status changes and expiry-date correction | CD COACTVWC, COACTUPC, COACCT01; [BIAN 14.0 Credit Card](https://github.com/bian-official/public/blob/main/release14.0.0/semantic-apis/oas3%20/yamls/CreditCard.yaml) | built. `correctAccountExpiry` changes the expiry that caps newly issued cards. | P1 |
| (CR) | Account lifecycle: open, activate, freeze, close (`changeAccountStatus`, `cardaccount`); reopen not built | LR; SD | built | P1 / P3 |
| (CR) | Credit limit increase and decrease, drawn from or returned to the issuer pool (`changeCreditLimit`). `recordCreditLimitNotice` records delivery and the 45-day wait for a fee caused solely by a reduction | CD COACTUPC (limit field); RZ §1026.9(c)(2)(vi), §1026.51 | built | P3 |
| CreditPlan | Balance segments (purchase, cash advance, balance transfer, promotional) each with its own APR and grace rule | CD CBACT04C (category balances, disclosure groups); RZ §1026.6(b), §1026.14 | built (cardproduct, cardledger, cardbilling and cardpayment) | P2 |
| Interest | Monthly interest per category balance and disclosure group (baseline) | CD CBACT04C | translated | P2 |
| Interest | Average daily balance method, daily periodic rate, minimum interest charge | RZ §1026.7(b)(4), §1026.14; SD | implemented (cardbilling) | P2 |
| Interest | Grace period: no interest on grace-eligible segments if the previous statement balance is paid in full by the due date; no double-cycle billing; partial-payment rule | RZ §1026.5(b)(2)(ii), §1026.54 | implemented (cardbilling) | P2 |
| Interest | APR increase limits, penalty APR after 60 days delinquent, 6-month reevaluation | RZ §1026.55, §1026.59 | built for the penalty APR status (trigger above 60 days, notice and effective date, cure after 6 on-time payments, in `carddelinquency`) and its six-monthly review (`reviewPenaltyApr`: due date, late flag, rate ended when the factors no longer justify it; the factor evaluation itself is the issuer's input); `cardbilling.closeCycle` applies the penalty rate while the status is ACTIVE (highest of the contract rate and `penaltyAprBp`); the penalty APR is a product term in `cardproduct` and a higher one in a new revision is a price increase for the change-of-terms rules; the penalty rules apply to accounts of regime `US-REGZ` only (`BillingAccount.regimeCode`, departures D5); the other limits stay design | P3 |
| Interest | Overdraft-style interest for a secured or quasi-credit variant | LR; SD | built (`cardsecured.assessOverdraftInterest` assesses negative end-of-day funding balances once per calendar month and books interest on the card balance and credit line) | P5 |
| Interest | Closed-cycle interest history and detail by statement, including effective APR, average daily balance, interest and grace for each balance bucket, penalty status at close and the minimum-interest top-up | SD | built (`listCycleInterest`, `retrieveCycleInterest` support BIAN `RetrieveInterest`) | P2 |
| Billing | Statement cycle close: cycle buckets to statement buckets, statement balance, due date | CD CBSTM03A, CBSTM03B; RZ §1026.7 | translated (layout) / implemented (cycle, cardbilling) | P2 |
| Billing | Closed statement history and account-scoped retrieval of the stored header and seven activity lines by category | SD | built (`listStatements`, `retrieveStatement` support BIAN `RetrieveBilling`) | P2 |
| Billing | Due date at least 21 days after statement delivery; same day each month; non-business-day rule | RZ §1026.5(b)(2)(ii), §1026.7(b)(11)(i)(A), §1026.10(d) | implemented (cardbilling): 21-day minimum checked in the terms; due date = statement date + grace days, or the same day of each month (`dueDayOfMonth`, short months take the last day); a due date on a weekend or a day of the operator's `NonReceivingDay` calendar is timely through the next receiving day (`Statement.timelyOn`), the disclosed date unchanged; simplifications in [D7](departures.md) (ageing uses the last timely day, no transition cycle) | P2 |
| Billing | Minimum payment: greater of a floor or interest + fees + 1% of principal, capped at balance; minimum-payment warning figures | SD; RZ §1026.7(b)(12) | implemented (cardbilling); warning figures built (`computeMinimumPaymentWarning`, departures D6: one blended APR, no promotional expiry, 30/360 months); warning text, counselling number and Sample G-18 layout not built | P2 |
| CardPayment | Bill payment of the outstanding balance (`payBalance`, domain `cardpayment`) | CD COBIL00C | built | P2 |
| Repayment | Payment allocation (`applyPayment`, domain `cardpayment`): minimum lowest APR first; excess to highest-APR balance first; billed before open cycle; overpayment to credit balance; credit line restored; returned payment reverses the transfers. Deferred-interest exception not built | RZ §1026.53; FN `LoanPaymentAllocationRule`, `AdvancedPaymentScheduleTransactionProcessor` | built | P2 |
| Repayment | Crediting on day of receipt, 5 p.m. cut-off floor | RZ §1026.10 | built (cardpayment): credited date and on-time statement tally, with an in-person branch close exception | P2 |
| Repayment | Credit balance refund on request, and automatic refund after six months (`refundCreditBalance`, domain `cardpayment`) | RZ §1026.11 | built | P2 |
| Charge | Late fee, returned-payment fee within safe-harbour limits; no fee above the amount owed | RZ §1026.52(b) | implemented (cardbilling), early in P2: late, returned-payment and over-limit fee | P3 |
| Charge | First-year fee cap (25% of the initial credit limit, `RegulatoryLimits.firstYearFeeCapBp`), applied to the annual, balance transfer, cash advance and foreign transaction fees in the first year after opening (waive the excess; US-REGZ cap configurable only up to 25%, missing or pre-opening dates rejected; see departures D3) | RZ §1026.52(a) | built (`cardbilling`, P3 step) | P3 |
| Charge | Annual (once in twelve cycles), cash-advance (share with a least fee), balance-transfer and foreign-transaction fees from the product terms (`assessFee`, fee types `ANNUAL`, `CASH_ADVANCE`, `BALANCE_TRANSFER`, `FOREIGN`) | SD; LR | built (`cardbilling`, P3 step) | P3 |
| Charge | Waive a fee charged in the open cycle, in whole or in part, once per waiver identifier: the reverse of the fee posting (`cardbilling.waiveFee`, one quantum update over the fee book, the fee bucket and the line). Fees already on a statement are not waived here; the first-year cap counter is not reduced | [BIAN 14.0 Update](https://github.com/bian-official/public/blob/main/release14.0.0/semantic-apis/oas3%20/yamls/CreditCard.yaml); SD | built | P5 |
| IssuedDevice | Card-to-account cross-reference; card list, view, update | CD COCRDLIC, COCRDSLC, COCRDUPC, CBACT02C, CBACT03C | built | P1 |

### Issued Device Administration (CR `IssuedDeviceAllocation`) and Issued Device Tracking (CR `IssuedDeviceState`)

| SD / BQ | Capability | Source | Status | Phase |
| --- | --- | --- | --- | --- |
| Administration / DeviceAssignment | Issue, renew, replace a card; PAN with Luhn check digit; expiry. `replaceCard`: new number, next sequence, link to the old number (old card retired to `REPLACED` in the same transaction through its played role, see sdk-notes G1) | SD | built | P1 / P3 |
| Administration / PasswordAssignment | PIN assignment | HSM | out (typed interface `cardadapters.assignPin`) | P5 |
| Tracking / InternalNotification | Lost, stolen, blocked, replaced status (`reportCardStatus`) and its effect on authorization (only an active card is approved) | CD COCRDUPC (status flag); SD | built | P3 |
| Tracking / ExternalReport | Card status report to network or bureau | network specific | out (typed interface `cardadapters.reportExternalCardStatus`) | P5 |
| Tracking / (CR) | Track the mailing of an unactivated card: dispatch, in transit, delivered, forward only, one record per card (`carddevice.updateCardTracking`). A carrier return closes the delivery and blocks the card until it is reissued (`carddevice.returnCardToIssuer`) | [BIAN 14.0 Update and Control](https://github.com/bian-official/public/blob/main/release14.0.0/semantic-apis/oas3%20/yamls/IssuedDeviceTracking.yaml) | built | P1 |

### Card Case (CR `CardCaseProcedure`)

| BQ | Capability | Source | Status | Phase |
| --- | --- | --- | --- | --- |
| Resolution | Billing error notice: acknowledge within 30 days, resolve within two cycles and at most 90 days; amount not collected while disputed; finance charge on a lost dispute, forfeit of up to 50.00 on a missed deadline (`carddispute`) | RZ §1026.13(b), (c), (d), (e), (f), (g) | built; every event is one quantum update over the played balance, line and income positions and the owned `DisputeSuspense` | P3 |
| Chargeback | Provisional credit and chargeback to the acquirer; re-debit of the upheld part when the dispute is lost (`carddispute`) | SD; RZ §1026.13(e), (f) | built (`DisputeSuspense.position` to `networkRecoverable` or `absorbed`); the receivable is settled with the network in `cardclearing.settleChargebackWithNetwork` (credited to the network position, or written off to `absorbed`) | P3 |
| Arbitration | Issuer-side network dispute cycle after a chargeback (`carddispute`): second presentment from the merchant side (possibly partial), issuer decision to accept or file pre-arbitration, pre-arbitration answer, arbitration filing, and the outcome (won, lost, withdrawn; or accepted, or merchant gave in). Every window is a day count in the configuration entity `NetworkDisputeTerms` (no network-specific number in the sources) and its dates are computed with date operators. On close, the part of the receivable (`networkRecoverable`, left by `resolveDispute`) that the network does not return moves to `absorbed` (the cardholder keeps the credit, the default under 1026.13(e) and (g)) or, when the terms set `reverseCreditOnLoss`, back to the cardholder's billed segment and credit line. What the network returns stays on the receivable for `cardclearing.settleChargebackWithNetwork`. Network-side fees, reason-code catalogues and the network's own scheme deadlines are not modelled | network rule summaries (public sequence: second presentment, pre-arbitration, arbitration; day counts differ by network and are configuration); RZ §1026.13(e), (g) unchanged | built (`setNetworkDisputeTerms`, `openNetworkCase`, `receiveRepresentment`, `filePreArbitration`, `answerPreArbitration`, `fileArbitration`, `closeNetworkCase`, `viewNetworkCase`) | P3 |
| Consolidation | Claims and defenses against the card issuer. Eligible balances go into suspense and count against the credit line until an evidenced finding | RZ §1026.12(c) | built (`carddispute`) | P3 |
| (CR) | Unauthorized-use liability cap (50.00 or a lower issuer cap; zero without the (b)(2) conditions or after notice) | RZ §1026.12(b) | built | P3 |

### Card Clearing (CR `CardClearingProcedure`) and Card Financial Settlement (CR `CardFinancialSettlementProcedure`)

| SD / BQ | Capability | Source | Status | Phase |
| --- | --- | --- | --- | --- |
| Clearing / Capture, Matching | Issuer intake of neutral presentments, credits and reversals; match holds with a tolerance, else forced posting; one accepted reversal per original; posting requests returned to the front end ([notes](p2-rewards-gl-clearing.md)) | SD; ISO 8583 field semantics (reference only) | built | P4 |
| Clearing / Capture | Retrieve the submitted record type, amount, merchant and references by network, file and record reference (`cardledger.viewClearingCapture`) | [BIAN 14.0 RetrieveCapture](https://github.com/bian-official/public/blob/main/release14.0.0/semantic-apis/oas3%20/yamls/CardClearing.yaml) | built | P4 |
| Clearing / Matching | Retrieve the issuer's recorded decision, reason, account and any resulting ledger posting for the selected clearing record (`cardledger.viewClearingMatching`) | [BIAN 14.0 RetrieveMatching](https://github.com/bian-official/public/blob/main/release14.0.0/semantic-apis/oas3%20/yamls/CardClearing.yaml) | built | P4 |
| Clearing / FXConversion | Convert transaction minor units at the supplied rate with half-up rounding; quote the product's foreign-transaction fee on the converted amount through `cardbilling.quoteCardholderBilling`, for posting by the front end | SD | built | P4 |
| Clearing / Reconciliation | Reconcile net cleared less cash settled to the ledger network position; verify each network's clearing file record count and gross amount, with rejected-line counts and summary by outcome ([notes](p2-rewards-gl-clearing.md)) | SD | built | P4 |
| Settlement / Payment, Consolidation | Issuer net settlement with the network in either direction, bounded by what is due; one quantum update over the played network position and issuer funding; verify settlement file count and pay/receive totals ([notes](p2-rewards-gl-clearing.md)) | SD | built | P4 |
| Settlement / (CR) | Retrieve a completed network settlement by settlement identifier, with its network, file, direction and amount (`cardclearing.viewNetworkSettlement`) | [BIAN 14.0 Retrieve](https://github.com/bian-official/public/blob/main/release14.0.0/semantic-apis/oas3%20/yamls/CardFinancialSettlement.yaml); SD | built | P4 |
| Settlement / Control | Hold and release cash settlement with one network, with a reason (`cardclearing.controlNetworkSettlement`); while held `settleWithNetwork` is rejected, and clearing, chargeback bookkeeping and sweeps continue | SD; [BIAN 14.0 Control](https://github.com/bian-official/public/blob/main/release14.0.0/semantic-apis/oas3%20/yamls/CardFinancialSettlement.yaml) | built | P4 |
| Settlement / Payment | Retrieve a cash sweep to the issuer funding account by sweep identifier (`cardclearing.viewSettlementSweep`) | SD; [BIAN 14.0 RetrievePayment](https://github.com/bian-official/public/blob/main/release14.0.0/semantic-apis/oas3%20/yamls/CardFinancialSettlement.yaml) | built | P4 |
| Clearing / Routing, Addressing | Network routing | network | out | - |

### Delinquent Account Handling (CR `DelinquentAccountProcedure`) and Card Collections (CR `CardCollectionsProcedure`)

| SD / BQ | Capability | Source | Status | Phase |
| --- | --- | --- | --- | --- |
| Delinquent / Assessment | Days past due, delinquency buckets, collection stages with a stage-change log, aging per account and day, derived from the statement history (`carddelinquency.statementsOf`) and the payments (`cardpayment.paymentsOf`), no ageing facts in the request (`carddelinquency`) | LR; SD | built | P3 |
| Delinquent / Contact | Notices at 10, 30 and 90 days past the oldest unpaid minimum. One delivery record per due date and milestone | SD | built (`carddelinquency`) | P3 |
| Delinquent / Payment | Payment arrangements while delinquent | SD | built (`openCollectionPlan`, posted installments, missed-payment default) | P5 |
| Delinquent / Contact | Retrieve delivery evidence by account, oldest unpaid due date and notice milestone (`carddelinquency.viewDelinquencyContact`) | [BIAN 14.0 RetrieveContact](https://github.com/bian-official/public/blob/main/release14.0.0/semantic-apis/oas3%20/yamls/DelinquentAccountHandling.yaml) | built | P3 |
| Delinquent / Payment | Retrieve the recorded installment amount, receipt date and due date for an account and posted payment (`carddelinquency.viewDelinquencyPayment`) | [BIAN 14.0 RetrievePayment](https://github.com/bian-official/public/blob/main/release14.0.0/semantic-apis/oas3%20/yamls/DelinquentAccountHandling.yaml) | built | P5 |
| Collections / Payment | Retrieve a post-charge-off recovery payment by account and recovery sequence (`carddelinquency.viewCollectionsPayment`) | [BIAN 14.0 RetrievePayment](https://github.com/bian-official/public/blob/main/release14.0.0/semantic-apis/oas3%20/yamls/CardCollections.yaml) | built | P5 |
| Collections / Resolution | Charge-off at 180 days past due (configurable), recoveries after charge-off; one update writes every billed bucket to the owned `ChargeOffLoss` and returns the line to the issuer pool | FN `LoanChargeOffBehaviour`; SD | built (charge-off closes the active plan and records the loss-book link for recoveries) | P5 |
| Collections / Resolution | Retrieve the charge-off resolution: the written-off principal, interest, fees and loss book with the amount recovered so far (`carddelinquency.viewChargeOffResolution`) | SD; [BIAN 14.0 RetrieveResolution](https://github.com/bian-official/public/blob/main/release14.0.0/semantic-apis/oas3%20/yamls/CardCollections.yaml) | built | P5 |
| Collections / PaymentTerms | Workout plan, re-aging | FN re-age events (`LoanReAgeBusinessEvent`); SD | built (settled installments, 365-day interval between re-agings, ageing cutoff and stage event) | P5 |
| Collections / PaymentTerms | Amend the remaining terms of an active plan (`carddelinquency.amendCollectionPlan`): new installment amount, total count (never at or below the installments already paid; workouts keep their minimum) and next due date; paid installments are untouched. Retrieve the plan terms and status by account (`viewCollectionPlan`) | SD; [BIAN 14.0 UpdatePaymentTerms and RetrievePaymentTerms](https://github.com/bian-official/public/blob/main/release14.0.0/semantic-apis/oas3%20/yamls/CardCollections.yaml) | built | P5 |
| Collections / Payment | Record a dated promise to pay on a delinquent account that is not charged off, and settle it with a posted payment of the account: kept when the payment covers the amount and arrived by the due day, broken when it is short or late, rejected when returned, earlier than the promise or from another account (`carddelinquency.recordPromiseToPay`, `settlePaymentPromise`) | SD; [BIAN 14.0 PaymentTerms Exchange and Payment Update](https://github.com/bian-official/public/blob/main/release14.0.0/semantic-apis/oas3%20/yamls/CardCollections.yaml) | built | P5 |
| Delinquent Account Handling (`DelinquentAccountHandlingProcedure`) | Record how a delinquency ended once per resolution reference: cured only for a current account with no days past due, charged off only for a charged-off account (`carddelinquency.recordDelinquencyResolution`) | SD; [BIAN 14.0 Resolution Update](https://github.com/bian-official/public/blob/main/release14.0.0/semantic-apis/oas3%20/yamls/DelinquentAccountHandling.yaml) | built | P5 |
| Collections / Assignment | Placement with an external agency | SD; agency adapter | built (issuer-side assignment record for eligible accounts, agency delivery via adapter) | P5 |
| Collections / Request | Recall an account from its agency (`carddelinquency.recallFromAgency`): one recall per placement, not before the placement day; a recalled account can be placed again. Closest BIAN fit for the issuer instruction to the agency | SD; [BIAN 14.0 Request](https://github.com/bian-official/public/blob/main/release14.0.0/semantic-apis/oas3%20/yamls/CardCollections.yaml) | built | P5 |
| Collections / Control, Delinquent / Control | Hold and release collection activity for an account with a reason (bankruptcy, military service, hardship, disputed debt), a decision day and a reference (`carddelinquency.controlCollections`). While a hold is active, agency placement (`placeWithAgency`) and delinquency notices (`recordDelinquencyContact`) are rejected; ageing, charge-off accounting and the cardholder's payments continue | 11 U.S.C. 362(a) (automatic stay); 50 U.S.C. 3901 ff. (SCRA); SD; [BIAN 14.0 Control](https://github.com/bian-official/public/blob/main/release14.0.0/semantic-apis/oas3%20/yamls/CardCollections.yaml) | built | P5 |

### Reward Points Account (CR `RewardPointsLog`) and Reward Points Awards and Redemption (CR `RewardPointsTransaction`)

| BQ | Capability | Source | Status | Phase |
| --- | --- | --- | --- | --- |
| Award | Earn points by merchant category and product, lots with expiry date, take back on refund or dispute lost ([notes](p2-rewards-gl-clearing.md)) | LR; SD | built | P4 |
| Redemption | Redeem unexpired points from oldest lots for a statement credit or a product catalogue award. Statement credit updates points, money and line together. Catalogue redemption records the award code for front-end fulfilment | LR; SD | built | P4 |
| Expiration | Points expiry by lot | LR; SD | built | P4 |
| Expiration | Retrieve remaining points for the lots of one rewards account and scheduled expiry date (`cardrewards.viewPointsExpiration`). A retained group of spent or expired lots can report zero | [BIAN 14.0 RetrieveExpiration](https://github.com/bian-official/public/blob/main/release14.0.0/semantic-apis/oas3%20/yamls/RewardPointsAccount.yaml); SD | built | P4 |
| Account / Grant | Grant a goodwill or promotional bonus without a purchase: one quantum transfer from the issuer pool to the cardholder and an expiring lot, one grant per account and bonus reference (`cardrewards.grantBonusPoints`) | [BIAN 14.0 Grant](https://github.com/bian-official/public/blob/main/release14.0.0/semantic-apis/oas3%20/yamls/RewardPointsAccount.yaml); SD | built | P4 |
| Account / Control | Freeze or unfreeze redemption of a points account; earning and expiry continue (`cardrewards.controlPointsAccount`, checked by both redemption scenarios) | [BIAN 14.0 Control](https://github.com/bian-official/public/blob/main/release14.0.0/semantic-apis/oas3%20/yamls/RewardPointsAccount.yaml); SD | built | P4 |
| Award and Redemption / Verify | Verify a statement credit redemption and price it without moving anything: the checks of `redeemPoints` (identifier unused, account not frozen, minimum, held points, unexpired lots, credit covered by the open-cycle purchases) and the credit the points earn (`cardrewards.quoteRedemption`, read-only) | [BIAN 14.0 Exchange](https://github.com/bian-official/public/blob/main/release14.0.0/semantic-apis/oas3%20/yamls/RewardPointsAwardsAndRedemption.yaml); SD | built | P4 |
| (CR) | Retrieve one recorded award or redemption by account, kind and transaction reference (`cardrewards.viewRewardTransaction`) | [BIAN 14.0 Retrieve](https://github.com/bian-official/public/blob/main/release14.0.0/semantic-apis/oas3%20/yamls/RewardPointsAwardsAndRedemption.yaml); SD | built | P4 |

### Supporting service domains

| SD (CR) | Capability | Source | Status | Phase |
| --- | --- | --- | --- | --- |
| Product Directory (`ProductDirectoryEntry`) | Card product parameters: APRs per balance segment, fees, grace days, minimum-payment rule, hold expiry | CD CBACT04C (disclosure groups); SD | built | P1 |
| Product Directory (`ProductDirectoryEntry`) | Revise the name and default credit limit of a listed product; rates, grace periods and fees stay with product revisions (`cardproduct.reviseProductListing`). Request a listing revision, one open request per product, closed by the revision (`cardproduct.requestListingRevision`) | [BIAN 14.0 Update and Request](https://github.com/bian-official/public/blob/main/release14.0.0/semantic-apis/oas3%20/yamls/ProductDirectory.yaml); SD | built | P5 |
| Product Design (`ProductorServiceSpecification`) | Immutable product revisions, 45-day change notices and recorded cardholder rejection. Billing uses the active agreement revision. Increases require a completed first year and a fresh billing cycle with no protected balances | RZ §1026.9(c), §1026.55; SD | built (`cardproduct`) | P3 |
| Product Design (`ProductorServiceSpecification`) | Retrieve the latest published revision by product code, or specify a revision number (`viewProductRevision`). List a product's published revisions in descending revision order (`viewProductRevisionHistory`) | [BIAN 14.0 Retrieve](https://github.com/bian-official/public/blob/main/release14.0.0/semantic-apis/oas3%20/yamls/ProductDesign.yaml); SD | built (`cardproduct`) | P3 |
| Sales Product Agreement (`SalesProductAgreement`) | Versioned agreement resource and billing terms, recorded opening disclosure delivery and cardholder acceptance, agreement retrieval | RZ §1026.6, §1026.58, §1026.60 | built for issuance and account servicing (`cardproduct`) | P3 |
| Party Reference Data Directory (`PartyReferenceDataDirectoryEntry`) | Register and retrieve issuer party and contact references, and update a party's contact reference (`party`) | SD | built for issuer references | |
| Party Reference Data Directory (`PartyReferenceDataDirectoryEntry`) | Restrict a registered party (deceased, fraud suspected, legal hold) once and lift the restriction on or after the restriction day; new card access and authentication clearances are refused while it stands (`party.restrictParty`, `party.liftPartyRestriction`) | [BIAN 14.0 Control](https://github.com/bian-official/public/blob/main/release14.0.0/semantic-apis/oas3%20/yamls/PartyReferenceDataDirectory.yaml); SD | built | P5 |
| Correspondence (`CorrespondenceOperatingSession`) | Statement and outbound notices. Delinquency, terms and credit-limit notices expose structured facts and delivery evidence to correspondence | CD CBSTM03A, CBSTM03B; RZ §1026.9; SD | translated (statement) / built (notice facts) / design (rendering and delivery) | P2 / P3 |
| Position Keeping (`FinancialPositionLog`), Financial Accounting (`FinancialBookingLog`) | Accrual postings for card events, exact journal reversals, daily summary and as-of trial balance, live journal-to-account validation, month-end period close with blocked postings, explicit reopen with reason and audit trail, opening/movement/closing balances per account, network settlement control-account reconciliation and chargeback postings (claim, recovery from the network, write-off to chargeback loss) ([notes](p2-rewards-gl-clearing.md)) | FN `fineract-accounting` (journal-entry rules); SD | built (accrual) | P4 |
| Payment Order Initiation (`PaymentOrderInitiationTransaction`) | Autopay from a current account (`cardautopay`). A local debit transfers the smaller of the unpaid target and available funds to the card statement. External funding creates one order per statement for `cardpayment.applyPayment`, checked against the planned account, statement, amount and status. `viewAutopayPayment` retrieves the result by account and payment ID. `recordAutopayOutcome` confirms, returns or restores by payment ID and suspends the instruction after two consecutive distinct returns. | SD | built | P3 |
| Payment Order Initiation (`PaymentOrderInitiationTransaction`) | Retrieve the standing autopay arrangement by card account number, including its active or suspended state (`cardautopay.viewAutopayArrangement`) | [BIAN 14.0 Retrieve](https://github.com/bian-official/public/blob/main/release14.0.0/semantic-apis/oas3%20/yamls/PaymentOrderInitiation.yaml); SD | built | P3 |
| Payment Order Initiation (`PaymentOrderInitiationTransaction`) | Preview the order an autopay places for the last statement (amount by mode, whether it already ran) without running it (`cardautopay.previewAutopayRun`, read-only) | [BIAN 14.0 RetrieveOrderInitiation](https://github.com/bian-official/public/blob/main/release14.0.0/semantic-apis/oas3%20/yamls/PaymentOrderInitiation.yaml); SD | built | P5 |
| Customer Credit Rating (`CustomerCreditRatingState`) | Record and retrieve the issuer's card delinquency band and assessment inputs for a registered party | SD | built for card days past due and an issuer threshold (`cardrating`) | P5 |
| Customer Credit Rating / Alerts | Capture an issuer missed-payment or limit-breach alert with its source event reference and date. Retrieve it by assessment and alert reference (`cardrating.captureCreditAlert`, `cardrating.viewCreditAlert`) | [BIAN 14.0 CaptureAlerts and RetrieveAlerts](https://github.com/bian-official/public/blob/main/release14.0.0/semantic-apis/oas3%20/yamls/CustomerCreditRating.yaml) | built | P5 |
| Customer Credit Rating / Internal Reporting | Capture a published card statement or internal analysis report reference and publication date. Retrieve the stored metadata by assessment and report reference (`cardrating.captureInternalCreditReport`, `cardrating.viewInternalCreditReport`) | [BIAN 14.0 CaptureInternalReporting and RetrieveInternalReporting](https://github.com/bian-official/public/blob/main/release14.0.0/semantic-apis/oas3%20/yamls/CustomerCreditRating.yaml) | built | P5 |
| Customer Credit Rating / Review | Request a review of an assessment with an issuer reason reference, one review per assessment (`cardrating.requestRatingReview`). Close it as confirmed or withdrawn, once (`cardrating.closeRatingReview`) | [BIAN 14.0 Request and Control](https://github.com/bian-official/public/blob/main/release14.0.0/semantic-apis/oas3%20/yamls/CustomerCreditRating.yaml); SD | built | P5 |
| Customer Credit Rating | Underwriting and the initial limit; ability-to-pay check | RZ §1026.51; bureau | out (typed interface `cardadapters.assessApplicant` returns eligibility and a proposed limit) | P5 |
| Credit Management (`CreditPricingAssessment`) | Assess and override transaction pricing against bank-wide credit policy | [BIAN 14.0 OpenAPI](https://github.com/bian-official/public/blob/main/release14.0.0/semantic-apis/oas3%20/yamls/CreditManagement.yaml) | out | |
| Customer Offer (`CustomerOfferProcedure`) | Record an issuer card offer and its terms reference, accept or decline within the offer window, and retrieve the record (`cardoffer`) | SD | built for offer records and responses | |
| Customer Offer (`CustomerOfferProcedure`) | Terminate an outstanding offer within its offer window (`cardoffer.terminateCardOffer`). The issuer termination, customer acceptance and customer decline share one terminal decision per offer | [BIAN 14.0 Control](https://github.com/bian-official/public/blob/main/release14.0.0/semantic-apis/oas3%20/yamls/CustomerOffer.yaml); SD | built | |
| Customer Offer (`CustomerOfferProcedure`) | Record that an accepted offer was fulfilled by an existing account on the offered product, once (`cardoffer.fulfilCardOffer`) | [BIAN 14.0 Execute](https://github.com/bian-official/public/blob/main/release14.0.0/semantic-apis/oas3%20/yamls/CustomerOffer.yaml); SD | built |  |
| Customer Offer (`CustomerOfferProcedure`) | Request a specialist referral of an offer that is still undecided, inside the offer window, one referral per offer (`cardoffer.requestOfferReferral`) | [BIAN 14.0 Request](https://github.com/bian-official/public/blob/main/release14.0.0/semantic-apis/oas3%20/yamls/CustomerOffer.yaml); SD | built |  |
| Customer Offer (`CustomerOfferProcedure`) | Read the account an accepted offer opened and check it is the one the caller expects (`cardoffer.viewOfferFulfilment`, read-only) | [BIAN 14.0 RetrieveProductInitialization](https://github.com/bian-official/public/blob/main/release14.0.0/semantic-apis/oas3%20/yamls/CustomerOffer.yaml); SD | built |  |
| Customer Offer (`CustomerOfferProcedure`) | Record and retrieve the customer's acknowledgment of one disclosure document of an offer within the offer window (`cardoffer.acknowledgeOfferDisclosure`, `cardoffer.viewOfferDisclosure`; 12 CFR 1026.60) | [BIAN 14.0 ExchangeDisclosures and RetrieveDisclosures](https://github.com/bian-official/public/blob/main/release14.0.0/semantic-apis/oas3%20/yamls/CustomerOffer.yaml); RZ §1026.60 | built |  |
| Customer Product and Service Eligibility (`CustomerEligibilityAssessment`) | Configure a minimum relationship duration per policy, record an assessment and retrieve its result (`cardeligibility`) | SD | built for tenure-based card eligibility | |
| Customer Product and Service Eligibility (`CustomerEligibilityAssessment`) | Record one permission grant for a positive assessment, with an inclusive validity end date (`cardeligibility.grantCardEligibility`) | [BIAN 14.0 Grant](https://github.com/bian-official/public/blob/main/release14.0.0/semantic-apis/oas3%20/yamls/CustomerProductAndServiceEligibility.yaml); SD | built | |
| Customer Product and Service Eligibility (`CustomerEligibilityAssessment`) | Exercise a granted permission once, on a day inside its inclusive validity window (`cardeligibility.exerciseCardEligibility`) | [BIAN 14.0 Execute](https://github.com/bian-official/public/blob/main/release14.0.0/semantic-apis/oas3%20/yamls/CustomerProductAndServiceEligibility.yaml); SD | built |  |
| Customer Product and Service Eligibility (`CustomerEligibilityAssessment`) | Request a specialist review of an assessment with an issuer reason reference, one review per assessment (`cardeligibility.requestEligibilityReview`). Accept or reject it, once and not before it was requested (`cardeligibility.decideEligibilityReview`) | [BIAN 14.0 Request and Exchange](https://github.com/bian-official/public/blob/main/release14.0.0/semantic-apis/oas3%20/yamls/CustomerProductAndServiceEligibility.yaml); SD | built |  |
| Fraud Evaluation (`FraudEvaluationAssessment`) | Evaluate and retrieve a local issuer assessment for a stored card authorization using the reported-fraud flag and high-value cash rule | SD | built for the single-authorization subset of RuleSetsandDecisionTrees (`cardfraudevaluation`); external scoring remains an adapter contract | P5 |
| Fraud Evaluation (`FraudEvaluationAssessment`) | Alert the cardholder once about a flagged evaluation through SMS, push or call, and record the cardholder answer (recognised or not) once (`cardfraudevaluation.requestFraudConfirmation`, `recordFraudConfirmation`) | [BIAN 14.0 Request and Exchange](https://github.com/bian-official/public/blob/main/release14.0.0/semantic-apis/oas3%20/yamls/FraudEvaluation.yaml); SD | built | P5 |
| Fraud Diagnosis (`FraudDiagnosisAnalysis`) | Record and retrieve an analyst's confirmed or cleared finding for an evaluation with a fraud signal | SD | built for the issuer analyst's finding (`cardfrauddiagnosis`); wider analysis models are out of scope | P5 |
| Fraud Diagnosis (`FraudDiagnosisAnalysis`) | Triage a flagged evaluation once: reported fraud is urgent with a review due the next day, high-value cash is standard with a review due in three days (`cardfrauddiagnosis.triageFraudSignal`) | [BIAN 14.0 Evaluate](https://github.com/bian-official/public/blob/main/release14.0.0/semantic-apis/oas3%20/yamls/FraudDiagnosis.yaml); SD | built | P5 |
| Fraud Diagnosis (`FraudDiagnosisAnalysis`) | Escalate the review of a triaged, undiagnosed evaluation once with a reason (the review moves to the next day when that is sooner); ask the cardholder for a statement, transaction records or a police report with a ten-day due day, and record what came back once, marked late after the due day (`cardfrauddiagnosis.escalateFraudTriage`, `requestFraudEvidence`, `recordFraudEvidence`) | [BIAN 14.0 Update, Request and Exchange](https://github.com/bian-official/public/blob/main/release14.0.0/semantic-apis/oas3%20/yamls/FraudDiagnosis.yaml); SD | built | P5 |
| Fraud Resolution (`FraudResolutionProcedure`) | Open a case for a confirmed finding and record or retrieve the issuer's evidenced containment or Card Case referral | SD | built for this issuer case lifecycle (`cardfraudresolution`); external case exchange remains an adapter contract | P5 |
| Fraud Resolution (`FraudResolutionProcedure`) | Determine the liability of an opened case once: the cardholder bears the observed amount up to an issuer-set cap and the issuer the rest; retrieve the determination (`cardfraudresolution.determineFraudCase`, `viewFraudCaseDetermination`) | [12 CFR 1026.12(b)](https://www.consumerfinance.gov/rules-policy/regulations/1026/12/); [BIAN 14.0 Exchange and Retrieve](https://github.com/bian-official/public/blob/main/release14.0.0/semantic-apis/oas3%20/yamls/FraudResolution.yaml) | built | P5 |
| Fraud Resolution (`FraudResolutionProcedure`) | Revise the liability cap of a determination while the case is open, and read the case analysis: open, determined or closed with the observed amount and who bears what (`cardfraudresolution.amendFraudDetermination`, `viewFraudCaseAnalysis`) | [12 CFR 1026.12(b)](https://www.consumerfinance.gov/rules-policy/regulations/1026/12/); [BIAN 14.0 Update and CaseAnalysis](https://github.com/bian-official/public/blob/main/release14.0.0/semantic-apis/oas3%20/yamls/FraudResolution.yaml) | built | P5 |
| Party Authentication (`PartyAuthenticationAssessment`) | Evaluate and retrieve a registered party's trusted identity evidence outcome by channel | SD | built for issuer evidence decisions (`partyauthentication`) | P5 |
| Party Authentication (`PartyAuthenticationAssessment`) | Grant a clearance of a set number of days from a verified assessment, once, never for a denied assessment or a restricted party (`partyauthentication.grantAuthenticationClearance`) | [BIAN 14.0 Grant](https://github.com/bian-official/public/blob/main/release14.0.0/semantic-apis/oas3%20/yamls/PartyAuthentication.yaml); SD | built | P5 |
| Party Authentication (`PartyAuthenticationAssessment`) | Open a time-limited step-up challenge with a bounded number of attempts for a registered, unrestricted party; record each attempt reported by the trusted caller: a match passes it, the last allowed miss locks it, and an expired or closed challenge takes no attempt (`partyauthentication.issueAuthenticationChallenge`, `recordChallengeAttempt`) | [BIAN 14.0 Request and Execute](https://github.com/bian-official/public/blob/main/release14.0.0/semantic-apis/oas3%20/yamls/PartyAuthentication.yaml); SD | built | P5 |
| Customer Access Entitlement (`CustomerAccessProfileAgreement`) | Grant, check and revoke party-, channel- and device-specific card servicing access | SD | built for one agreement per grant reference with an inclusive validity window (`cardentitlement`) | P5 |
| Customer Access Entitlement (`CustomerAccessProfileAgreement`) | Amend the inclusive expiry of an existing, unrevoked card servicing grant while preserving its party, channel, device and start date (`cardentitlement.amendCardAccessExpiry`) | [BIAN 14.0 Update](https://github.com/bian-official/public/blob/main/release14.0.0/semantic-apis/oas3%20/yamls/CustomerAccessEntitlement.yaml) | built | P5 |
| Customer Access Entitlement (`CustomerAccessProfileAgreement`) | Request servicing access as a pending application, then approve or decline it once; approval opens the same dated grant for the requested days and is refused for a restricted party (`cardentitlement.requestCardAccess`, `decideCardAccessRequest`) | [BIAN 14.0 Request and Exchange](https://github.com/bian-official/public/blob/main/release14.0.0/semantic-apis/oas3%20/yamls/CustomerAccessEntitlement.yaml); SD | built | P5 |
| Party Authentication, Customer Access Entitlement | Operator sign-on and user administration (back office) | CD COSGN00C, COUSR00C to COUSR03C, COADM01C, COMEN01C | translated (demo only) | P1 |

### Out of scope (acquirer side and network operation)

Card Transaction Capture, Card Transaction Switch, Card Terminal
Administration, Card Terminal Operation, Card e-Commerce Gateway, Merchant
Acquiring Facility, Card Network Participant Facility.

## CardDemo programs not mapped to a business capability

| Program | Reason |
| --- | --- |
| CBEXPORT, CBIMPORT | Data migration between environments; platform tooling |
| CBACT01C | Account extract file; replaced by APP queries |
| CODATE01 | System clock service; platform |
| PAUDBLOD, PAUDBUNL | IMS database load and unload; platform |

## Original planning inventory

| Status (first listed) | Rows |
| --- | ---: |
| translated | 15 |
| spec | 3 |
| design | 40 |
| port | 4 |
| out | 9 |
| **total** | **71** |

P1 has 19 rows: 11 already translated from CardDemo, 3 specified, 5 to
design. The bulk of the self-designed work (Regulation Z interest, grace
period, minimum payment and payment allocation) is P2.
