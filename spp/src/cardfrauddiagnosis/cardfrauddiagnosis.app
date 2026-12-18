domain cardfrauddiagnosis;

tables entities {
    table FRAUD_FINDING(FraudFinding) {
        primarykey(FraudFinding.evaluationRef);
    }
    table FRAUD_TRIAGE(FraudTriage) {
        primarykey(FraudTriage.evaluationRef);
    }
}

scope {
    local {
    }
}
