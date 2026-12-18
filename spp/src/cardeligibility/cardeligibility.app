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
    table ELIGIBILITY_REVIEW(EligibilityReview) {
        primarykey(EligibilityReview.assessmentId);
    }
    table ELIGIBILITY_USE(EligibilityUse) {
        primarykey(EligibilityUse.assessmentId);
    }
}

scope {
    local(in requestContext, out responseContext) {
    }
}
