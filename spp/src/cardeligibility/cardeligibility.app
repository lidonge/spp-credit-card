domain cardeligibility;

header requestContext {
    unique String globalSerialNumber;
    String callerId;
}

header responseContext {
    String status(Default = "OK");
}

tables entities {
    table ELIGIBILITY_ASSESSMENT(EligibilityAssessment) {
        primarykey(EligibilityAssessment.assessmentId);
    }
    table ELIGIBILITY_POLICY(EligibilityPolicy) {
        primarykey(EligibilityPolicy.policyId);
    }
    table ELIGIBILITY_GRANT(EligibilityGrant) {
        primarykey(EligibilityGrant.assessmentId);
    }
}

scope {
    local(in requestContext, out responseContext) {
    }
}
