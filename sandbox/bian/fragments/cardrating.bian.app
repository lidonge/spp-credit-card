@parameter(path="CustomerCreditRating/Initiate", method="POST", tag="BIAN CustomerCreditRating")
@payload(request = "CreditRatingInput.assessmentRef=body.CustomerCreditRatingAssessmentRecord.AssessmentDescription, CreditRatingInput.partyId=body.CustomerReference.PartyReference, CreditRatingInput.assessedOn=body.CustomerCreditRatingAssessmentRecord.AssessmentDateTime.DateTimeContent, CreditRatingInput.daysPastDue=body.CustomerCreditRatingRecord.CustomerRatingValue, CreditRatingInput.delinquentAtDays=body.CustomerCreditRatingRecord.CustomerRatingDescription",
         response = "CustomerCreditRatingAssessmentRecord.AssessmentDescription=CustomerCreditRating.assessmentRef, CustomerReference.PartyReference=CustomerCreditRating.partyId, CustomerCreditRatingAssessmentRecord.AssessmentDateTime.DateTimeContent=CustomerCreditRating.assessedOn, CustomerCreditRatingRecord.CustomerRatingValue=CustomerCreditRating.band")
{ assessCustomerCredit; }

@parameter(path="CustomerCreditRating/{customercreditratingid}/Retrieve", method="GET", tag="BIAN CustomerCreditRating")
@payload(request = "CustomerCreditRating.assessmentRef=path.customercreditratingid",
         response = "CustomerCreditRatingAssessmentRecord.AssessmentDescription=CustomerCreditRating.assessmentRef, CustomerReference.PartyReference=CustomerCreditRating.partyId, CustomerCreditRatingAssessmentRecord.AssessmentDateTime.DateTimeContent=CustomerCreditRating.assessedOn, CustomerCreditRatingRecord.CustomerRatingValue=CustomerCreditRating.band")
{ viewCustomerCreditRating; }

@parameter(path="CustomerCreditRating/{customercreditratingid}/Alerts/{alertsid}/Capture", method="PUT", tag="BIAN CustomerCreditRating")
@payload(request = "CreditAlertInput.assessmentRef=path.customercreditratingid, CreditAlertInput.alertRef=path.alertsid, CreditAlertInput.sourceEventRef=body.CustomerCreditAlertDescription, CreditAlertInput.alertKind=body.CustomerCreditAlertType, CreditAlertInput.occurredOn=body.Date.DateTimeContent",
         response = "CustomerCreditAlertType=CreditAlert.alertKind, CustomerCreditAlertDescription=CreditAlert.sourceEventRef, Date.DateTimeContent=CreditAlert.occurredOn, SppProfile.AssessmentReference=CreditAlert.assessmentRef, SppProfile.AlertReference=CreditAlert.alertRef")
{ captureCreditAlert; }

@parameter(path="CustomerCreditRating/{customercreditratingid}/Alerts/{alertsid}/Retrieve", method="GET", tag="BIAN CustomerCreditRating")
@payload(request = "CreditAlertSelection.assessmentRef=path.customercreditratingid, CreditAlertSelection.alertRef=path.alertsid",
         response = "CustomerCreditAlertType=CreditAlert.alertKind, CustomerCreditAlertDescription=CreditAlert.sourceEventRef, Date.DateTimeContent=CreditAlert.occurredOn, SppProfile.AssessmentReference=CreditAlert.assessmentRef, SppProfile.AlertReference=CreditAlert.alertRef")
{ viewCreditAlert; }

@parameter(path="CustomerCreditRating/{customercreditratingid}/InternalReporting/{internalreportingid}/Capture", method="PUT", tag="BIAN CustomerCreditRating")
@payload(request = "InternalCreditReportInput.assessmentRef=path.customercreditratingid, InternalCreditReportInput.reportRef=path.internalreportingid, InternalCreditReportInput.sourceReportRef=body.SppProfile.SourceReportReference, InternalCreditReportInput.reportKind=body.SppProfile.ReportKind, InternalCreditReportInput.publishedOn=body.ProductandServiceActivityReport.ReportDateTime.DateTimeContent",
         response = "ProductandServiceActivityReport.ReportDateTime.DateTimeContent=InternalCreditReport.publishedOn, SppProfile.AssessmentReference=InternalCreditReport.assessmentRef, SppProfile.ReportReference=InternalCreditReport.reportRef, SppProfile.SourceReportReference=InternalCreditReport.sourceReportRef, SppProfile.ReportKind=InternalCreditReport.reportKind")
{ captureInternalCreditReport; }

@parameter(path="CustomerCreditRating/{customercreditratingid}/InternalReporting/{internalreportingid}/Retrieve", method="GET", tag="BIAN CustomerCreditRating")
@payload(request = "InternalCreditReportSelection.assessmentRef=path.customercreditratingid, InternalCreditReportSelection.reportRef=path.internalreportingid",
         response = "ProductandServiceActivityReport.ReportDateTime.DateTimeContent=InternalCreditReport.publishedOn, SppProfile.AssessmentReference=InternalCreditReport.assessmentRef, SppProfile.ReportReference=InternalCreditReport.reportRef, SppProfile.SourceReportReference=InternalCreditReport.sourceReportRef, SppProfile.ReportKind=InternalCreditReport.reportKind")
{ viewInternalCreditReport; }

@parameter(path="CustomerCreditRating/{customercreditratingid}/Request", method="PUT", tag="BIAN CustomerCreditRating")
@payload(request = "RatingReviewRequest.assessmentRef=path.customercreditratingid, RatingReviewRequest.reasonRef=body.CustomerCreditRatingNarrative, RatingReviewRequest.requestedOn=body.CustomerCreditRatingDate.DateTimeContent",
         response = "CustomerCreditRatingAssessmentRecord.AssessmentDescription=RatingReview.assessmentRef, CustomerCreditRatingNarrative=RatingReview.reasonRef, CustomerCreditRatingDate.DateTimeContent=RatingReview.requestedOn, SppProfile.ReviewState=RatingReview.reviewState, SppProfile.ClosedOn=RatingReview.closedOn")
{ requestRatingReview; }

@parameter(path="CustomerCreditRating/{customercreditratingid}/Control", method="PUT", tag="BIAN CustomerCreditRating")
@payload(request = "RatingReviewClosure.assessmentRef=path.customercreditratingid, RatingReviewClosure.reviewState=body.SppProfile.ReviewState, RatingReviewClosure.closedOn=body.SppProfile.ClosedOn",
         response = "CustomerCreditRatingAssessmentRecord.AssessmentDescription=RatingReview.assessmentRef, CustomerCreditRatingNarrative=RatingReview.reasonRef, CustomerCreditRatingDate.DateTimeContent=RatingReview.requestedOn, SppProfile.ReviewState=RatingReview.reviewState, SppProfile.ClosedOn=RatingReview.closedOn")
{ closeRatingReview; }

@rejectionStatus(UNKNOWN_PARTY="404", RATING_EXISTS="409", INVALID_RATING_INPUT="400", fallback="400") { }

// ---- G1 aliases and collection routes (A-571) ----

@parameter(path="CustomerCreditRating/{customercreditratingid}/Execute", method="PUT", tag="BIAN CustomerCreditRating")
@payload(request = "CreditRatingInput.assessmentRef=path.customercreditratingid, CreditRatingInput.partyId=body.CustomerReference.PartyReference, CreditRatingInput.assessedOn=body.CustomerCreditRatingAssessmentRecord.AssessmentDateTime.DateTimeContent, CreditRatingInput.daysPastDue=body.CustomerCreditRatingRecord.CustomerRatingValue, CreditRatingInput.delinquentAtDays=body.CustomerCreditRatingRecord.CustomerRatingDescription",
         response = "CustomerCreditRatingAssessmentRecord.AssessmentDescription=CustomerCreditRating.assessmentRef, CustomerReference.PartyReference=CustomerCreditRating.partyId, CustomerCreditRatingAssessmentRecord.AssessmentDateTime.DateTimeContent=CustomerCreditRating.assessedOn, CustomerCreditRatingRecord.CustomerRatingValue=CustomerCreditRating.band")
{ assessCustomerCredit; }
