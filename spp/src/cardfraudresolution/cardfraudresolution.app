domain cardfraudresolution;

tables entities {
    table FRAUD_CASE_CLOSURE(FraudCaseClosure) {
        primarykey(FraudCaseClosure.evaluationRef);
    }
    table ISSUER_FRAUD_CASE(IssuerFraudCase) {
        primarykey(IssuerFraudCase.evaluationRef);
    }
}

scope {
    local {
    }
}
