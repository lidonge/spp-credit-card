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

@rejectionStatus(DIAGNOSIS_NOT_FOUND="404", FRAUD_CASE_EXISTS="409", DETERMINATION_NOT_FOUND="404", FRAUD_CASE_NOT_FOUND="404", CASE_ALREADY_CLOSED="409", fallback="400") { }

// ---- G1 aliases and collection routes (A-571) ----

@parameter(path="FraudResolution/{fraudresolutionid}/CaseResolution/{caseresolutionid}/Retrieve", method="GET", tag="BIAN FraudResolution")
@payload(request = "IssuerFraudCase.evaluationRef=path.fraudresolutionid, IssuerFraudCase.evaluationRef=path.caseresolutionid",
         response = "x-spp-fraud-case-reference=IssuerFraudCase.evaluationRef, Date.DateTimeContent=IssuerFraudCase.openedOn, x-spp-closed-on=FraudCaseClosure.closedOn, x-spp-containment-action=FraudCaseClosure.action, x-spp-action-reference=FraudCaseClosure.actionRef")
{ viewFraudCase; }

// ---- Liability revision and case analysis (bianbehH) ----

@parameter(path="FraudResolution/{fraudresolutionid}/Update", method="PUT", tag="BIAN FraudResolution")
@payload(request = "FraudDeterminationAmendment.evaluationRef=path.fraudresolutionid, FraudDeterminationAmendment.amendedOn=body.Date.DateTimeContent, FraudDeterminationAmendment.liabilityCap=body.SppProfile.LiabilityCapMinorUnits",
         response = "SppProfile.FraudCaseReference=FraudCaseDetermination.evaluationRef, Date.DateTimeContent=FraudCaseDetermination.amendedOn, SppProfile.ObservedAmountMinorUnits=FraudCaseDetermination.observedAmount, SppProfile.CustomerLiabilityMinorUnits=FraudCaseDetermination.customerLiability, SppProfile.IssuerLiabilityMinorUnits=FraudCaseDetermination.issuerLiability")
{ amendFraudDetermination; }

@parameter(path="FraudResolution/{fraudresolutionid}/CaseAnalysis/{caseanalysisid}/Retrieve", method="GET", tag="BIAN FraudResolution")
@payload(request = "FraudCaseSelection.evaluationRef=path.fraudresolutionid, FraudCaseSelection.evaluationRef=path.caseanalysisid",
         response = "SppProfile.FraudCaseReference=FraudCaseAnalysis.evaluationRef, SppProfile.CaseStatus=FraudCaseAnalysis.status, SppProfile.OpenedOn=FraudCaseAnalysis.openedOn, SppProfile.ClosedOn=FraudCaseAnalysis.closedOn, SppProfile.ObservedAmountMinorUnits=FraudCaseAnalysis.observedAmount, SppProfile.CustomerLiabilityMinorUnits=FraudCaseAnalysis.customerLiability, SppProfile.IssuerLiabilityMinorUnits=FraudCaseAnalysis.issuerLiability")
{ viewFraudCaseAnalysis; }
