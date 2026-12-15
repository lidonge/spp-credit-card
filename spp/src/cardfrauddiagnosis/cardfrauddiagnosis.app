domain cardfrauddiagnosis;

tables entities {
    table FRAUD_FINDING(FraudFinding) {
        primarykey(FraudFinding.evaluationRef);
    }
}

scope {
    local {
    }
}
