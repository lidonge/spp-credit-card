@parameter(path="FraudEvaluation/Evaluate", method="POST", tag="BIAN FraudEvaluation")
@payload(request = "FraudScreening.evaluationRef=generate.uuid, FraudScreening.authId=body.x-spp-authorization-reference, FraudScreening.evaluatedOn=body.x-spp-evaluated-on, FraudScreening.cashThreshold=body.x-spp-cash-threshold-minor-units",
         response = "x-spp-evaluation-reference=FraudAssessment.evaluationRef, x-spp-authorization-reference=FraudAssessment.authId, x-spp-evaluated-on=FraudAssessment.evaluatedOn, x-spp-cash-threshold-minor-units=FraudAssessment.cashThreshold, x-spp-observed-amount-minor-units=FraudAssessment.observedAmount, x-spp-fraud-signal=FraudAssessment.signal")
{ evaluateCardFraud; }

@parameter(path="FraudEvaluation/{fraudevaluationid}/Retrieve", method="GET", tag="BIAN FraudEvaluation")
@payload(request = "FraudAssessment.evaluationRef=path.fraudevaluationid",
         response = "x-spp-evaluation-reference=FraudAssessment.evaluationRef, x-spp-authorization-reference=FraudAssessment.authId, x-spp-evaluated-on=FraudAssessment.evaluatedOn, x-spp-cash-threshold-minor-units=FraudAssessment.cashThreshold, x-spp-observed-amount-minor-units=FraudAssessment.observedAmount, x-spp-fraud-signal=FraudAssessment.signal")
{ viewFraudAssessment; }

@parameter(path="FraudEvaluation/{fraudevaluationid}/Request", method="PUT", tag="BIAN FraudEvaluation")
@payload(request = "FraudAlertRequest.evaluationRef=path.fraudevaluationid, FraudAlertRequest.alertedOn=body.x-spp-alerted-on, FraudAlertRequest.channel=body.x-spp-alert-channel",
         response = "x-spp-evaluation-reference=FraudCustomerAlert.evaluationRef, x-spp-alerted-on=FraudCustomerAlert.alertedOn, x-spp-alert-channel=FraudCustomerAlert.channel")
{ requestFraudConfirmation; }

@parameter(path="FraudEvaluation/{fraudevaluationid}/Exchange", method="PUT", tag="BIAN FraudEvaluation")
@payload(request = "FraudAlertReply.evaluationRef=path.fraudevaluationid, FraudAlertReply.respondedOn=body.x-spp-responded-on, FraudAlertReply.answer=body.x-spp-customer-answer",
         response = "x-spp-evaluation-reference=FraudCustomerResponse.evaluationRef, x-spp-responded-on=FraudCustomerResponse.respondedOn, x-spp-customer-answer=FraudCustomerResponse.answer")
{ recordFraudConfirmation; }

@rejectionStatus(AUTHORIZATION_NOT_FOUND="404", EVALUATION_EXISTS="409", fallback="400") { }

// ---- G1 aliases and collection routes (A-571) ----

@parameter(path="FraudEvaluation/{fraudevaluationid}/RuleSetsandDecisionTrees/{rulesetsanddecisiontreesid}/Retrieve", method="GET", tag="BIAN FraudEvaluation")
@payload(request = "FraudAssessment.evaluationRef=path.fraudevaluationid, FraudAssessment.evaluationRef=path.rulesetsanddecisiontreesid",
         response = "x-spp-evaluation-reference=FraudAssessment.evaluationRef, x-spp-authorization-reference=FraudAssessment.authId, x-spp-evaluated-on=FraudAssessment.evaluatedOn, x-spp-cash-threshold-minor-units=FraudAssessment.cashThreshold, x-spp-observed-amount-minor-units=FraudAssessment.observedAmount, x-spp-fraud-signal=FraudAssessment.signal")
{ viewFraudAssessment; }
