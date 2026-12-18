@parameter(path="FraudDiagnosis/Evaluate", method="POST", tag="BIAN FraudDiagnosis")
@payload(request = "FraudTriageRequest.evaluationRef=body.x-spp-evaluation-reference, FraudTriageRequest.triagedOn=body.x-spp-triaged-on",
         response = "x-spp-evaluation-reference=FraudTriage.evaluationRef, x-spp-triaged-on=FraudTriage.triagedOn, x-spp-priority=FraudTriage.priority, x-spp-review-due-on=FraudTriage.reviewDueOn")
{ triageFraudSignal; }
