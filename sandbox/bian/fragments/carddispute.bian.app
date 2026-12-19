@parameter(path="CardCase/{cardcaseid}/Update", method="PUT", tag="BIAN CardCase")
@payload(request = "DisputeCase.disputeId=path.cardcaseid, DisputeState.disputeId=path.cardcaseid, Acknowledgement.acknowledgedOn=body.x-spp-acknowledged-on",
         response = "CardTransactionReference.TransactionIdentification.IdentifierValue=DisputeCase.txnId, x-spp-case-reference=DisputeState.disputeId, x-spp-dispute-status=DisputeState.status, x-spp-acknowledged-late=DisputeState.acknowledgedLate")
{ acknowledgeDispute; }

@parameter(path="CardCase/Initiate", method="POST", tag="BIAN CardCase")
@payload(request = "DisputeCase.disputeId=generate.uuid, DisputeCase.accountId=body.ProductInstanceReference.ProductAgreementIdentification.IdentifierValue, DisputeCase.txnId=body.CardTransactionReference.TransactionIdentification.IdentifierValue, CardTransaction.txnId=body.CardTransactionReference.TransactionIdentification.IdentifierValue, DisputeCase.noticeReceivedOn=body.Date.TimeIndication, DisputeCase.statementOn=body.x-spp-statement-on, DisputeCase.nextStatementOn=body.x-spp-next-statement-on, DisputeCase.kind=body.x-spp-dispute-kind, DisputeCase.reason=body.x-spp-dispute-reason, DisputeCase.disputedAmount=body.x-spp-disputed-amount-minor-units, DisputeCase.relatedInterest=body.x-spp-related-interest-minor-units, DisputeCase.relatedFees=body.x-spp-related-fees-minor-units, DisputeSuspense.suspenseId=body.x-spp-suspense-reference, LiabilityTerms.conditionsMet=body.x-spp-liability-conditions-met, LiabilityTerms.usedAfterNotice=body.x-spp-used-after-notice, LiabilityTerms.cap=body.x-spp-liability-cap-minor-units",
         response = "ProductInstanceReference.ProductAgreementIdentification.IdentifierValue=DisputeCase.accountId, CardTransactionReference.TransactionIdentification.IdentifierValue=DisputeCase.txnId, Date.TimeIndication=DisputeCase.noticeReceivedOn, x-spp-case-reference=DisputeCase.disputeId, x-spp-dispute-status=DisputeState.status, x-spp-disputed-amount-minor-units=DisputeCase.disputedAmount, x-spp-provisional-credit-minor-units=DisputeCase.provisionalAmount, x-spp-acknowledge-by=DisputeCase.acknowledgeBy, x-spp-resolve-by=DisputeCase.resolveBy")
{ openDispute; }

@parameter(path="CardCase/{cardcaseid}/Control", method="PUT", tag="BIAN CardCase")
@payload(request = "NetworkCase.disputeId=path.cardcaseid, NetworkClosing.closedOn=body.x-spp-network-closed-on, NetworkClosing.outcome=body.x-spp-network-outcome, DisputeSuspense.suspenseId=body.x-spp-suspense-reference",
         response = "CardTransactionReference.TransactionIdentification.IdentifierValue=DisputeCase.txnId, x-spp-case-reference=NetworkCase.disputeId, x-spp-network-stage=NetworkCase.stage, x-spp-network-closed-on=NetworkClosure.closedOn, x-spp-network-outcome=NetworkClosure.outcome, x-spp-network-recovered-minor-units=NetworkClosure.recoveredAmount, x-spp-network-lost-minor-units=NetworkClosure.lostAmount")
{ closeNetworkCase; }

// Issuer claims use the posted transaction reference as the case reference.
@parameter(path="CardCase/{cardcaseid}/Execute", method="PUT", tag="BIAN CardCase")
@payload(request = "IssuerClaim.txnId=path.cardcaseid, ClaimReview.decidedOn=body.x-spp-decided-on, ClaimFinding.decision=body.x-spp-claim-decision, ClaimFinding.evidenceReference=body.x-spp-investigation-reference, ClaimFinding.explanationDeliveredOn=body.x-spp-explanation-delivered-on, ClaimFinding.deliveryReference=body.x-spp-delivery-reference, DisputeSuspense.suspenseId=body.x-spp-suspense-reference",
         response = "CardTransactionReference.TransactionIdentification.IdentifierValue=ClaimFinding.txnId, x-spp-case-reference=ClaimFinding.txnId, x-spp-claim-pending=ClaimStatus.pending, x-spp-claim-decision=ClaimFinding.decision, x-spp-decided-on=ClaimFinding.decidedOn, x-spp-investigation-reference=ClaimFinding.evidenceReference")
{ resolveIssuerClaim; }

@parameter(path="CardCase/{cardcaseid}/Retrieve", method="GET", tag="BIAN CardCase")
@payload(request = "DisputeCase.disputeId=path.cardcaseid, DisputeState.disputeId=path.cardcaseid",
         response = "ProductInstanceReference.ProductAgreementIdentification.IdentifierValue=DisputeCase.accountId, CardTransactionReference.TransactionIdentification.IdentifierValue=DisputeCase.txnId, Date.TimeIndication=DisputeCase.noticeReceivedOn, x-spp-case-reference=DisputeCase.disputeId, x-spp-dispute-status=DisputeState.status, x-spp-disputed-amount-minor-units=DisputeCase.disputedAmount, x-spp-provisional-credit-minor-units=DisputeCase.provisionalAmount, x-spp-acknowledge-by=DisputeCase.acknowledgeBy, x-spp-resolve-by=DisputeCase.resolveBy, x-spp-chargeback-reference=DisputeState.chargebackCaseId")
{ viewDispute; }

@parameter(path="CardCase/{cardcaseid}/Request", method="PUT", tag="BIAN CardCase")
@payload(request = "IssuerClaim.txnId=path.cardcaseid, IssuerClaim.accountId=body.ProductInstanceReference.ProductAgreementIdentification.IdentifierValue, IssuerClaim.receivedOn=body.Date.TimeIndication, IssuerClaim.cyclePrincipal=body.x-spp-cycle-principal-minor-units, IssuerClaim.billedPrincipal=body.x-spp-billed-principal-minor-units, IssuerClaim.relatedInterest=body.x-spp-related-interest-minor-units, IssuerClaim.relatedFees=body.x-spp-related-fees-minor-units, ClaimEligibility.merchantResolutionAttempted=body.x-spp-merchant-resolution-attempted, ClaimEligibility.sameState=body.x-spp-same-state, ClaimEligibility.distanceVerified=body.x-spp-distance-verified, ClaimEligibility.distanceMiles=body.x-spp-distance-miles, ClaimEligibility.verifiedException=body.x-spp-verified-exception, DisputeSuspense.suspenseId=body.x-spp-suspense-reference",
         response = "ProductInstanceReference.ProductAgreementIdentification.IdentifierValue=IssuerClaim.accountId, CardTransactionReference.TransactionIdentification.IdentifierValue=IssuerClaim.txnId, Date.TimeIndication=IssuerClaim.receivedOn, x-spp-case-reference=IssuerClaim.txnId, x-spp-claim-pending=ClaimStatus.pending, x-spp-protected-amount-minor-units=IssuerClaim.protectedAmount")
{ openIssuerClaim; }

@parameter(path="CardCase/{cardcaseid}/Chargeback/{chargebackid}/Update", method="PUT", tag="BIAN CardCase")
@payload(request = "DisputeState.disputeId=path.cardcaseid, ChargebackFiling.networkCaseId=path.chargebackid",
         response = "x-spp-case-reference=DisputeState.disputeId, x-spp-chargeback-reference=DisputeState.chargebackCaseId, x-spp-chargeback-raised=DisputeState.chargebackRaised")
{ raiseChargeback; }

@rejectionStatus(TRANSACTION_NOT_FOUND="404", DISPUTE_EXISTS="409", DISPUTE_NOT_OPEN="409", CHARGEBACK_ALREADY_RAISED="409", CLAIM_EXISTS="409", CLAIM_NOT_PENDING="409", NETWORK_STAGE_INVALID="409", RESOLUTION_REQUIRED="409", fallback="400") { }

// ---- G1 aliases and collection routes (A-571) ----

@parameter(path="CardCase/{cardcaseid}/Chargeback/{chargebackid}/Retrieve", method="GET", tag="BIAN CardCase")
@payload(request = "DisputeCase.disputeId=path.cardcaseid, DisputeState.disputeId=path.cardcaseid, DisputeCase.disputeId=path.chargebackid",
         response = "ProductInstanceReference.ProductAgreementIdentification.IdentifierValue=DisputeCase.accountId, CardTransactionReference.TransactionIdentification.IdentifierValue=DisputeCase.txnId, Date.TimeIndication=DisputeCase.noticeReceivedOn, x-spp-case-reference=DisputeCase.disputeId, x-spp-dispute-status=DisputeState.status, x-spp-disputed-amount-minor-units=DisputeCase.disputedAmount, x-spp-provisional-credit-minor-units=DisputeCase.provisionalAmount, x-spp-acknowledge-by=DisputeCase.acknowledgeBy, x-spp-resolve-by=DisputeCase.resolveBy, x-spp-chargeback-reference=DisputeState.chargebackCaseId")
{ viewDispute; }

@parameter(path="CardCase/{cardcaseid}/Resolution/{resolutionid}/Retrieve", method="GET", tag="BIAN CardCase")
@payload(request = "DisputeCase.disputeId=path.cardcaseid, DisputeState.disputeId=path.cardcaseid, DisputeCase.disputeId=path.resolutionid",
         response = "ProductInstanceReference.ProductAgreementIdentification.IdentifierValue=DisputeCase.accountId, CardTransactionReference.TransactionIdentification.IdentifierValue=DisputeCase.txnId, Date.TimeIndication=DisputeCase.noticeReceivedOn, x-spp-case-reference=DisputeCase.disputeId, x-spp-dispute-status=DisputeState.status, x-spp-disputed-amount-minor-units=DisputeCase.disputedAmount, x-spp-provisional-credit-minor-units=DisputeCase.provisionalAmount, x-spp-acknowledge-by=DisputeCase.acknowledgeBy, x-spp-resolve-by=DisputeCase.resolveBy, x-spp-chargeback-reference=DisputeState.chargebackCaseId")
{ viewDispute; }
