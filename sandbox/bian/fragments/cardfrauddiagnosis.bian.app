@parameter(path="FraudDiagnosis/Evaluate", method="POST", tag="BIAN FraudDiagnosis")
@payload(request = "FraudTriageRequest.evaluationRef=body.x-spp-evaluation-reference, FraudTriageRequest.triagedOn=body.x-spp-triaged-on",
         response = "x-spp-evaluation-reference=FraudTriage.evaluationRef, x-spp-triaged-on=FraudTriage.triagedOn, x-spp-priority=FraudTriage.priority, x-spp-review-due-on=FraudTriage.reviewDueOn")
{ triageFraudSignal; }

// ---- G1 aliases and collection routes (A-571) ----

@parameter(path="FraudDiagnosis/{frauddiagnosisid}/Retrieve", method="GET", tag="BIAN FraudDiagnosis")
@payload(request = "FraudFinding.evaluationRef=path.frauddiagnosisid",
         response = "SppProfile.EvaluationReference=FraudFinding.evaluationRef, SppProfile.ReviewedOn=FraudFinding.reviewedOn, SppProfile.AnalystReference=FraudFinding.analystRef, SppProfile.EvidenceReference=FraudFinding.evidenceRef, SppProfile.Verdict=FraudFinding.verdict")
{ viewFraudDiagnosis; }

// ---- Analyst handling before the verdict (bianbehH) ----

@parameter(path="FraudDiagnosis/{frauddiagnosisid}/Update", method="PUT", tag="BIAN FraudDiagnosis")
@payload(request = "TriageEscalationRequest.evaluationRef=path.frauddiagnosisid, TriageEscalationRequest.escalatedOn=body.ProductProductionSessionReference.SessionDateAndTime.DateTimeContent, TriageEscalationRequest.reason=body.ProductProductionSessionReference.SessionStatus.StatusReason",
         response = "ProductProductionSessionReference.SessionIdentification.IdentifierValue=TriageEscalation.evaluationRef, ProductProductionSessionReference.SessionDateAndTime.DateTimeContent=TriageEscalation.escalatedOn, ProductProductionSessionReference.SessionStatus.StatusReason=TriageEscalation.reason, SppProfile.ReviewDueOn=TriageEscalation.reviewDueOn")
{ escalateFraudTriage; }

@parameter(path="FraudDiagnosis/{frauddiagnosisid}/Request", method="PUT", tag="BIAN FraudDiagnosis")
@payload(request = "EvidenceRequestOrder.evaluationRef=path.frauddiagnosisid, EvidenceRequestOrder.requestedOn=body.ProductProductionSessionReference.SessionDateAndTime.DateTimeContent, EvidenceRequestOrder.kind=body.FraudDiagnosisEvaluationProfile.Profile",
         response = "ProductProductionSessionReference.SessionIdentification.IdentifierValue=FraudEvidenceRequest.evaluationRef, ProductProductionSessionReference.SessionDateAndTime.DateTimeContent=FraudEvidenceRequest.requestedOn, FraudDiagnosisEvaluationProfile.Profile=FraudEvidenceRequest.kind, SppProfile.EvidenceDueOn=FraudEvidenceRequest.dueOn")
{ requestFraudEvidence; }

@parameter(path="FraudDiagnosis/{frauddiagnosisid}/Exchange", method="PUT", tag="BIAN FraudDiagnosis")
@payload(request = "EvidenceReceiptNote.evaluationRef=path.frauddiagnosisid, EvidenceReceiptNote.receivedOn=body.ProductProductionSessionReference.SessionDateAndTime.DateTimeContent, EvidenceReceiptNote.evidenceRef=body.FraudDiagnosisTransactionConsolidationRecord",
         response = "ProductProductionSessionReference.SessionIdentification.IdentifierValue=FraudEvidenceReceipt.evaluationRef, ProductProductionSessionReference.SessionDateAndTime.DateTimeContent=FraudEvidenceReceipt.receivedOn, FraudDiagnosisTransactionConsolidationRecord=FraudEvidenceReceipt.evidenceRef, SppProfile.Late=FraudEvidenceReceipt.late")
{ recordFraudEvidence; }

@rejectionStatus(TRIAGE_NOT_FOUND="404", EVIDENCE_REQUEST_NOT_FOUND="404", ASSESSMENT_NOT_FOUND="404", ESCALATION_EXISTS="409", EVIDENCE_REQUEST_EXISTS="409", EVIDENCE_ALREADY_RECEIVED="409", ALREADY_DIAGNOSED="409", fallback="400") { }
