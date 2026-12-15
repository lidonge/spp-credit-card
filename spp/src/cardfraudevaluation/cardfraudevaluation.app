domain cardfraudevaluation;

tables entities {
    table FRAUD_ASSESSMENT(FraudAssessment) {
        primarykey(FraudAssessment.evaluationRef);
    }
}

scope {
    local {
    }
}
