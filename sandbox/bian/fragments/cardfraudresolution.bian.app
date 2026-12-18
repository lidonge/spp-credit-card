@parameter(path="FraudResolution/Initiate", method="POST", tag="BIAN FraudResolution")
@payload(request = "FraudCaseOpening.evaluationRef=body.x-spp-evaluation-reference, FraudCaseOpening.openedOn=body.Date.DateTimeContent",
         response = "x-spp-fraud-case-reference=IssuerFraudCase.evaluationRef, Date.DateTimeContent=IssuerFraudCase.openedOn")
{ openFraudCase; }

@parameter(path="FraudResolution/{fraudresolutionid}/Retrieve", method="GET", tag="BIAN FraudResolution")
@payload(request = "IssuerFraudCase.evaluationRef=path.fraudresolutionid",
         response = "x-spp-fraud-case-reference=IssuerFraudCase.evaluationRef, Date.DateTimeContent=IssuerFraudCase.openedOn, x-spp-closed-on=FraudCaseClosure.closedOn, x-spp-containment-action=FraudCaseClosure.action, x-spp-action-reference=FraudCaseClosure.actionRef")
{ viewFraudCase; }

@parameter(path="FraudResolution/{fraudresolutionid}/CaseDetermination/{casedeterminationid}/Exchange", method="PUT", tag="BIAN FraudResolution")
@payload(request = "FraudDeterminationRequest.evaluationRef=path.casedeterminationid, FraudDeterminationRequest.evaluationRef=path.fraudresolutionid, FraudDeterminationRequest.determinedOn=body.x-spp-determined-on, FraudDeterminationRequest.liabilityCap=body.x-spp-liability-cap-minor-units",
         response = "x-spp-fraud-case-reference=FraudCaseDetermination.evaluationRef, x-spp-determined-on=FraudCaseDetermination.determinedOn, x-spp-observed-amount-minor-units=FraudCaseDetermination.observedAmount, x-spp-customer-liability-minor-units=FraudCaseDetermination.customerLiability, x-spp-issuer-liability-minor-units=FraudCaseDetermination.issuerLiability")
{ determineFraudCase; }

@parameter(path="FraudResolution/{fraudresolutionid}/CaseDetermination/{casedeterminationid}/Retrieve", method="GET", tag="BIAN FraudResolution")
@payload(request = "FraudCaseDetermination.evaluationRef=path.casedeterminationid, FraudCaseDetermination.evaluationRef=path.fraudresolutionid",
         response = "x-spp-fraud-case-reference=FraudCaseDetermination.evaluationRef, x-spp-determined-on=FraudCaseDetermination.determinedOn, x-spp-observed-amount-minor-units=FraudCaseDetermination.observedAmount, x-spp-customer-liability-minor-units=FraudCaseDetermination.customerLiability, x-spp-issuer-liability-minor-units=FraudCaseDetermination.issuerLiability")
{ viewFraudCaseDetermination; }

@rejectionStatus(DIAGNOSIS_NOT_FOUND="404", FRAUD_CASE_EXISTS="409", fallback="400") { }

// ---- G1 aliases and collection routes (A-571) ----

@parameter(path="FraudResolution/{fraudresolutionid}/CaseResolution/{caseresolutionid}/Retrieve", method="GET", tag="BIAN FraudResolution")
@payload(request = "IssuerFraudCase.evaluationRef=path.fraudresolutionid, IssuerFraudCase.evaluationRef=path.caseresolutionid",
         response = "x-spp-fraud-case-reference=IssuerFraudCase.evaluationRef, Date.DateTimeContent=IssuerFraudCase.openedOn, x-spp-closed-on=FraudCaseClosure.closedOn, x-spp-containment-action=FraudCaseClosure.action, x-spp-action-reference=FraudCaseClosure.actionRef")
{ viewFraudCase; }
