# BIAN 14.0 mapping (self-assessment)

> **Self-assessment, not BIAN certification.** This table is a self-assessment by the authors of the S++ Open Credit Card Platform. It is not a BIAN certification, assessment or endorsement, and it implies no affiliation with or membership of BIAN. BIAN logos are not used.

"Mapped to BIAN Service Landscape 14.0" means only that our domains and services were named and scoped against the BIAN service domains, control records and behaviour qualifiers published in the public BIAN 14.0 OpenAPI files. The official definitions are at [bian.org](https://bian.org) and in the [bian-official/public](https://github.com/bian-official/public) repository (release 14.0.0). BIAN is a trademark of its owner.

Coverage is judged by us, against the issuer-side credit card scope only (acquiring, terminals, switching and network operation are out of scope), and each row cites the S++ source it rests on. Only features merged on `main` are listed.

## Coverage terms

* **full**: Every issuer-side behaviour qualifier we list for the service domain is built, with S++ source and native tests. Items marked out of scope for an external system are not counted against it.
* **partial**: S++ source exists, but part of the service domain is not built, is an adapter interface only, or is limited to one use case.
* **not covered**: No S++ implementation in this repository. An adapter interface declaration alone does not count as coverage.

## Mapping

| BIAN service domain | S++ source and services | Coverage | Notes |
| --- | --- | --- | --- |
| Card Authorization | `spp/src/cardauth/model.spp`: authorize, setOverLimitConsent, expireHold, flagFraud; `spp/src/cardstandin/cardstandin.spp`: openStandInAllowance, authorizeStandIn | partial | Authorization, credit check, device check, recording and flagging of suspected fraud, and stand-in limits are built. PIN, CVV and 3-D Secure verification and external fraud scoring are adapter contracts. Local issuer fraud checks are listed under Fraud Evaluation. |
| Card Transaction Tracking | `spp/src/cardledger/model.spp`: postTransaction, postMerchantCredit, reverseTransaction, verifyDailyTransaction, maintainTransactionType, browseTransactions, viewTransaction; `spp/src/cardledger/reporting.spp`: reportTransactionPeriod | full | The issuer's transaction journal supports list, single-transaction lookup, operator posting through `postTransaction`, and account-level period totals. Reports count currently posted transactions and give separate purchase and merchant-credit totals for an inclusive posting-date range. |
| Credit Card | `spp/src/cardaccount/model.spp`: openCardAccount, changeCreditLimit, changeAccountStatus, recordCreditLimitNotice; `spp/src/cardbilling/model.spp`: closeCycle, assessFee, settleDueDate, captureDailyBalance, configureBillingTerms; `spp/src/cardpayment/model.spp`: applyPayment, reversePayment, refundCreditBalance; `spp/src/cardsecured/cardsecured.spp`: assessOverdraftInterest; `spp/src/carddelinquency/model.spp`: reviewPenaltyApr | partial | Credit plan, interest, billing, fees, payment and repayment are built, including the penalty APR status and its six-monthly review. Not built: account reopening, the deferred-interest exception, minimum-payment warning figures, the same-day-each-month and non-business-day due date rules, and the APR increase limits beyond the penalty rate. |
| Issued Device Administration | `spp/src/carddevice/model.spp`: issueCard, replaceCard, activateCard, correctCard | partial | Device assignment is built. PIN assignment exists only as a typed adapter interface. |
| Issued Device Tracking | `spp/src/carddevice/model.spp`: reportCardStatus | partial | Internal notification of card status is built. Reporting status to a network or bureau exists only as a typed adapter interface. |
| Card Case | `spp/src/carddispute/model.spp`: openDispute, acknowledgeDispute, raiseChargeback, resolveDispute, openIssuerClaim, resolveIssuerClaim | partial | Resolution, chargeback, claims and defenses against the issuer, and the unauthorized-use liability cap are built. Network arbitration is not covered. Settling the chargeback receivable with the network is in Card Financial Settlement. |
| Card Clearing | `spp/src/cardclearing/model.spp`: ingestPresentment; `spp/src/cardclearing/file-controls.spp`: verifyClearingFile; `spp/src/cardbilling/clearing-fx.spp`: foreign-exchange conversion | partial | Issuer-side intake, matching, foreign-exchange conversion and reconciliation are built. Network routing and addressing are not covered. |
| Card Financial Settlement | `spp/src/cardclearing/model.spp`: settleWithNetwork, settleChargebackWithNetwork, openIssuerFunding, openClearingNetwork; `spp/src/cardclearing/file-controls.spp`: verifySettlementFile | full | Issuer-side net settlement with the network, settlement file verification and settlement of the chargeback receivable are built and tested. The network side is out of scope for this platform. |
| Delinquent Account Handling | `spp/src/carddelinquency/model.spp`: ageAccount, recordDelinquencyContact, openCollectionPlan, recordPlanInstallment, defaultCollectionPlan | full | Assessment (days past due derived from the statement history and payments), contact notices and payment arrangements are built. |
| Card Collections | `spp/src/carddelinquency/model.spp`: chargeOff, recoverAfterChargeOff, reageAccount, placeWithAgency, openChargeOffLoss | full | Charge-off, recovery, re-aging and placement with an external agency are built. Delivery to the agency goes through an adapter. |
| Reward Points Account | `spp/src/cardrewards/model.spp`: openPointsAccount, openPointsPool, expirePoints, maintainRewardProgram, maintainRewardRule | full | Points accounts, the points pool (a third conservation space, separate from money) and expiry by lot are built. |
| Reward Points Awards and Redemption | `spp/src/cardrewards/model.spp`: awardPoints, reversePoints, redeemPoints; `spp/src/cardrewards/catalogue.spp`: maintainRewardAward, redeemRewardAward | full | Award, take-back and redemption for a statement credit or a catalogue award are built. Fulfilment of a catalogue award is left to the front end. |
| Product Directory | `spp/src/cardproduct/model.spp`: registerCardProduct | full | Card product parameters: APR per balance segment, fees, grace days, minimum-payment rule and hold expiry. |
| Product Design | `spp/src/cardproduct/model.spp`: publishProductRevision, scheduleTermsChange, rejectTermsChange, applyTermsChange | full | Immutable product revisions, 45-day change notices and recorded cardholder rejection. |
| Sales Product Agreement | `spp/src/cardproduct/model.spp`: offerOpeningDisclosure, recordCardAgreement | partial | Only what card issuance and account servicing need: disclosure delivery, cardholder acceptance and agreement retrieval. It is not a general sales agreement domain. |
| Payment Order Initiation | `spp/src/cardautopay/model.spp`: setupAutopay, cancelAutopay, planAutopay, recordAutopayOutcome | partial | One use case only: autopay for minimum, statement balance or a fixed amount. Its output feeds `cardpayment.applyPayment`. It is not a general payment order domain. |
| Correspondence | `spp/src/cardbilling/model.spp`: statement data and statement date (closeCycle); `spp/src/carddelinquency/model.spp`: penalty notices and contact records | partial | Produces structured facts and delivery evidence for statements and notices. Rendering and delivery are not in this repository. |
| Financial Accounting | `spp/src/cardgl/model.spp`: openGlAccount, maintainPostingRule, bookCardEvent, closeGlDay; `spp/src/cardgl/reconciliation.spp`: reverseCardEvent | partial | Accrual postings for card events, chargeback postings, daily summary, trial balance, journal reversal and reconciliation with the network settlement control account. A full general ledger, multi-currency and period-end close are not covered. |
| [Party Reference Data Directory](https://github.com/bian-official/public/blob/main/release14.0.0/semantic-apis/oas3%20/yamls/PartyReferenceDataDirectory.yaml) | `spp/src/party/model.spp`: registerParty, changePartyContact, viewParty | partial | The issuer directory records a person or organization reference and an opaque contact reference. Contact details, demographics and identity verification remain outside this slice. |
| Customer Credit Rating | `spp/pro/src/cardadapters/cardadapters.spp`: assessApplicant (typed interface) | not covered | Underwriting and the initial limit are left to the issuer's external systems; only the interface contract exists. |
| Credit Management | `spp/pro/src/cardadapters/cardadapters.spp`: assessApplicant (typed interface) | not covered | As above. |
| [Customer Offer](https://github.com/bian-official/public/blob/main/release14.0.0/semantic-apis/oas3%20/yamls/CustomerOffer.yaml) | `spp/src/cardoffer/model.spp`: proposeCardOffer, respondToCardOffer, viewCardOffer | partial | Records issuer card offers with terms references and one acceptance or decline within the offer window. The caller supplies the party, product and terms references and the decision date. Underwriting, disclosure delivery and account opening are outside this slice. |
| [Customer Product and Service Eligibility](https://github.com/bian-official/public/blob/main/release14.0.0/semantic-apis/oas3%20/yamls/CustomerProductAndServiceEligibility.yaml) | `spp/src/cardeligibility/model.spp`: registerEligibilityPolicy, assessCardEligibility, viewEligibilityAssessment | partial | Evaluates and records card-product eligibility against an immutable issuer policy for minimum relationship duration. The caller supplies the tenure and party reference. Credit approval and other eligibility criteria are outside this slice. |
| [Fraud Evaluation](https://github.com/bian-official/public/blob/main/release14.0.0/semantic-apis/oas3%20/yamls/FraudEvaluation.yaml) | `spp/src/cardfraudevaluation/cardfraudevaluation.spp`: evaluateCardFraud, viewFraudAssessment | partial | Applies local rules to one stored authorization and persists the finding, observed amount and threshold. Covers a subset of RuleSetsandDecisionTrees. Portfolio scoring and statistical models are out of scope. |
| [Fraud Diagnosis](https://github.com/bian-official/public/blob/main/release14.0.0/semantic-apis/oas3%20/yamls/FraudDiagnosis.yaml) | `spp/src/cardfrauddiagnosis/cardfrauddiagnosis.spp`: recordFraudDiagnosis, viewFraudDiagnosis | partial | Records and retrieves the issuer analyst's confirmed or cleared verdict with an evidence reference. Covers a subset of AnalystReview. Economic modelling and customer behaviour analysis are out of scope. |
| [Fraud Resolution](https://github.com/bian-official/public/blob/main/release14.0.0/semantic-apis/oas3%20/yamls/FraudResolution.yaml) | `spp/src/cardfraudresolution/cardfraudresolution.spp`: openFraudCase, closeFraudCase, viewFraudCase | partial | Opens an issuer case for a confirmed finding and records one containment or Card Case referral with evidence. Covers Initiate and part of CaseResolution. Card blocking, dispute execution and external case exchange sit outside this workflow. |
| Party Authentication | None | not covered | Operator sign-on exists only in the converted CardDemo demo. |
| Customer Access Entitlement | None | not covered | User administration exists only in the converted CardDemo demo. |
| Card Transaction Capture | None | not covered | Acquirer side, out of scope. |
| Card Transaction Switch | None | not covered | Network side, out of scope. |
| Card Terminal Administration | None | not covered | Acquirer side, out of scope. |
| Card Terminal Operation | None | not covered | Acquirer side, out of scope. |
| Card e-Commerce Gateway | None | not covered | Acquirer side, out of scope. |
| Merchant Acquiring Facility | None | not covered | Acquirer side, out of scope. |
| Card Network Participant Facility | None | not covered | Network operation, out of scope. |

## Summary

Of the 35 service domains listed, 24 have S++ implementation (8 full, 16 partial). Of the 11 uncovered domains, 7 are acquirer- or network-side and 4 are outside the issuer platform or available only as adapter contracts or CardDemo scenarios.

## Notes

* Paths are relative to the repository root. Adapter contracts (`spp/pro/src/cardadapters`) are a separate package that the Community build does not include; they declare interfaces only.
* The service names in the second column are S++ scenarios (or, where marked, other services) in the cited file.
* The Card Transaction Tracking assessment uses the Card Transaction Event behaviour qualifier from Credit Card Position Keeping in BIAN 13.0. The BIAN 14.0 OpenAPI file has an empty `paths` section. [BIAN 13.0 service landscape](https://bian.org/servicelandscape-13-0-0/object_22.html?object=40763) · [BIAN 14.0 OpenAPI](https://github.com/bian-official/public/blob/main/release14.0.0/semantic-apis/oas3%20/yamls/CardTransactionTracking.yaml)

See also the [coverage matrix](coverage-matrix.md) (behaviour qualifier level) and the [BIAN map](bian-map.md).

