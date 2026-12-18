domain cardfraudevaluation;

tables entities {
    table FRAUD_ASSESSMENT(FraudAssessment) {
        primarykey(FraudAssessment.evaluationRef);
    }
    table FRAUD_CUSTOMER_ALERT(FraudCustomerAlert) {
        primarykey(FraudCustomerAlert.evaluationRef);
    }
    table FRAUD_CUSTOMER_RESPONSE(FraudCustomerResponse) {
        primarykey(FraudCustomerResponse.evaluationRef);
    }
}

scope {
    local {
    }
}
