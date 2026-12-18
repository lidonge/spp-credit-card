@parameter(path="FraudDiagnosis/Evaluate", method="POST", tag="BIAN FraudDiagnosis")
@payload(request = "FraudTriageRequest.evaluationRef=body.x-spp-evaluation-reference, FraudTriageRequest.triagedOn=body.x-spp-triaged-on",
         response = "x-spp-evaluation-reference=FraudTriage.evaluationRef, x-spp-triaged-on=FraudTriage.triagedOn, x-spp-priority=FraudTriage.priority, x-spp-review-due-on=FraudTriage.reviewDueOn")
{ triageFraudSignal; }

// ---- G1 aliases and collection routes (A-571) ----

@parameter(path="FraudDiagnosis/{frauddiagnosisid}/Retrieve", method="GET", tag="BIAN FraudDiagnosis")
@payload(request = "FraudFinding.evaluationRef=path.frauddiagnosisid",
         response = "SppProfile.EvaluationReference=FraudFinding.evaluationRef, SppProfile.ReviewedOn=FraudFinding.reviewedOn, SppProfile.AnalystReference=FraudFinding.analystRef, SppProfile.EvidenceReference=FraudFinding.evidenceRef, SppProfile.Verdict=FraudFinding.verdict")
{ viewFraudDiagnosis; }
