domain cardfrauddiagnosis;

tables entities {
    table FRAUD_FINDING(FraudFinding) {
        primarykey(FraudFinding.evaluationRef);
    }
    table FRAUD_TRIAGE(FraudTriage) {
        primarykey(FraudTriage.evaluationRef);
    }
    table TRIAGE_ESCALATION(TriageEscalation) {
        primarykey(TriageEscalation.evaluationRef);
    }
    table FRAUD_EVIDENCE_REQUEST(FraudEvidenceRequest) {
        primarykey(FraudEvidenceRequest.evaluationRef);
    }
    table FRAUD_EVIDENCE_RECEIPT(FraudEvidenceReceipt) {
        primarykey(FraudEvidenceReceipt.evaluationRef);
    }
}

scope {
    local {
    }
}
