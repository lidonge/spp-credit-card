domain cardrating;

tables entities {
    table CREDIT_ALERT(CreditAlert) {
        primarykey(CreditAlert.assessmentRef, CreditAlert.alertRef);
    }
    table INTERNAL_CREDIT_REPORT(InternalCreditReport) {
        primarykey(InternalCreditReport.assessmentRef, InternalCreditReport.reportRef);
    }
    table RATING_REVIEW(RatingReview) {
        primarykey(RatingReview.assessmentRef);
    }
    table CUSTOMER_CREDIT_RATING(CustomerCreditRating) {
        primarykey(CustomerCreditRating.assessmentRef);
    }
}

blank CreditRatingInput.assessmentRef { read: null, "", spaces; write: ""; }
blank CreditRatingInput.partyId { read: null, "", spaces; write: ""; }

blank CreditAlertInput.assessmentRef { read: null, "", spaces; write: ""; }
blank CreditAlertInput.alertRef { read: null, "", spaces; write: ""; }
blank CreditAlertInput.sourceEventRef { read: null, "", spaces; write: ""; }
blank InternalCreditReportInput.assessmentRef { read: null, "", spaces; write: ""; }
blank InternalCreditReportInput.reportRef { read: null, "", spaces; write: ""; }
blank InternalCreditReportInput.sourceReportRef { read: null, "", spaces; write: ""; }
blank RatingReviewRequest.assessmentRef { read: null, "", spaces; write: ""; }
blank RatingReviewRequest.reasonRef { read: null, "", spaces; write: ""; }

scope {
    local {
        query creditAlert using mybatis "mappers/cardrating.xml#creditAlert" readCreditAlert;
        query internalCreditReport using mybatis "mappers/cardrating.xml#internalCreditReport" readInternalCreditReport;
    }
}
