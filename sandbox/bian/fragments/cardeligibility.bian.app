@parameter(path="CustomerProductAndServiceEligibility/Evaluate", method="POST", tag="BIAN CustomerProductAndServiceEligibility")
@payload(request = "EligibilityRequest.assessmentId=body.CustomerReference.InvolvementReference, EligibilityRequest.policyId=body.CustomerProductandServiceProfile.ProductReference.ProductDescription, EligibilityRequest.partyId=body.CustomerReference.PartyReference, EligibilityRequest.relationshipMonths=body.CustomerProductandServiceTypeUsage.ProductUsageVolume",
         response = "CustomerReference.InvolvementReference=EligibilityAssessment.assessmentId, CustomerProductandServiceProfile.ProductReference.ProductDescription=EligibilityAssessment.policyId, CustomerReference.PartyReference=EligibilityAssessment.partyId, CustomerProductandServiceTypeUsage.ProductUsageVolume=EligibilityAssessment.relationshipMonths, CustomerProductandServiceTypeEligibility.ArrangementSubjectMatter.Subject=EligibilityAssessment.outcome")
{ assessCardEligibility; }

@parameter(path="CustomerProductAndServiceEligibility/{customerproductandserviceeligibilityid}/Update", method="PUT", tag="BIAN CustomerProductAndServiceEligibility")
@payload(request = "PolicyRegistration.policyId=path.customerproductandserviceeligibilityid, PolicyRegistration.productCode=body.CustomerProductandServiceProfile.ProductReference.ProductName.Name, PolicyRegistration.minimumRelationshipMonths=body.CustomerProductandServiceTypeUsage.ProductUsageVolume",
         response = "CustomerProductandServiceProfile.ProductReference.ProductDescription=EligibilityPolicy.policyId, CustomerProductandServiceProfile.ProductReference.ProductName.Name=EligibilityPolicy.productCode, CustomerProductandServiceTypeUsage.ProductUsageVolume=EligibilityPolicy.minimumRelationshipMonths")
{ registerEligibilityPolicy; }

@parameter(path="CustomerProductAndServiceEligibility/{customerproductandserviceeligibilityid}/Retrieve", method="GET", tag="BIAN CustomerProductAndServiceEligibility")
@payload(request = "AssessmentSelection.assessmentId=path.customerproductandserviceeligibilityid",
         response = "CustomerReference.InvolvementReference=EligibilityAssessment.assessmentId, CustomerProductandServiceProfile.ProductReference.ProductDescription=EligibilityAssessment.policyId, CustomerReference.PartyReference=EligibilityAssessment.partyId, CustomerProductandServiceTypeUsage.ProductUsageVolume=EligibilityAssessment.relationshipMonths, CustomerProductandServiceTypeEligibility.ArrangementSubjectMatter.Subject=EligibilityAssessment.outcome")
{ viewEligibilityAssessment; }

@parameter(path="CustomerProductAndServiceEligibility/{customerproductandserviceeligibilityid}/Grant", method="PUT", tag="BIAN CustomerProductAndServiceEligibility")
@payload(request = "EligibilityGrantRequest.assessmentId=path.customerproductandserviceeligibilityid, EligibilityGrantRequest.grantedOn=body.CustomerProductandServiceTypeEligibility.ArrangementStartDate.DateTimeContent, EligibilityGrantRequest.validThrough=body.CustomerProductandServiceTypeEligibility.ArrangementEndDate.DateTimeContent",
         response = "CustomerReference.InvolvementReference=EligibilityGrant.assessmentId, CustomerProductandServiceTypeEligibility.ArrangementStartDate.DateTimeContent=EligibilityGrant.grantedOn, CustomerProductandServiceTypeEligibility.ArrangementEndDate.DateTimeContent=EligibilityGrant.validThrough")
{ grantCardEligibility; }

@parameter(path="CustomerProductAndServiceEligibility/{customerproductandserviceeligibilityid}/Execute", method="PUT", tag="BIAN CustomerProductAndServiceEligibility")
@payload(request = "EligibilityUseRequest.assessmentId=path.customerproductandserviceeligibilityid, EligibilityUseRequest.usedOn=body.Date.DateContent",
         response = "CustomerReference.InvolvementReference=EligibilityUse.assessmentId, Date.DateContent=EligibilityUse.usedOn")
{ exerciseCardEligibility; }

@rejectionStatus(POLICY_EXISTS="409", ASSESSMENT_EXISTS="409", REVIEW_EXISTS="409", REVIEW_ALREADY_DECIDED="409", fallback="400") { }

// ---- G1 aliases and collection routes (A-571) ----

@parameter(path="CustomerProductAndServiceEligibility/{customerproductandserviceeligibilityid}/EligibilityCheck/{eligibilitycheckid}/Retrieve", method="GET", tag="BIAN CustomerProductAndServiceEligibility")
@payload(request = "AssessmentSelection.assessmentId=path.eligibilitycheckid, AssessmentSelection.assessmentId=path.customerproductandserviceeligibilityid",
         response = "CustomerReference.InvolvementReference=EligibilityAssessment.assessmentId, CustomerProductandServiceProfile.ProductReference.ProductDescription=EligibilityAssessment.policyId, CustomerReference.PartyReference=EligibilityAssessment.partyId, CustomerProductandServiceTypeUsage.ProductUsageVolume=EligibilityAssessment.relationshipMonths, CustomerProductandServiceTypeEligibility.ArrangementSubjectMatter.Subject=EligibilityAssessment.outcome")
{ viewEligibilityAssessment; }

@parameter(path="CustomerProductAndServiceEligibility/{customerproductandserviceeligibilityid}/EligibilityCheck/Evaluate", method="POST", tag="BIAN CustomerProductAndServiceEligibility")
@payload(request = "EligibilityRequest.assessmentId=path.customerproductandserviceeligibilityid, EligibilityRequest.policyId=body.CustomerProductandServiceProfile.ProductReference.ProductDescription, EligibilityRequest.partyId=body.CustomerReference.PartyReference, EligibilityRequest.relationshipMonths=body.CustomerProductandServiceTypeUsage.ProductUsageVolume",
         response = "CustomerReference.InvolvementReference=EligibilityAssessment.assessmentId, CustomerProductandServiceProfile.ProductReference.ProductDescription=EligibilityAssessment.policyId, CustomerReference.PartyReference=EligibilityAssessment.partyId, CustomerProductandServiceTypeUsage.ProductUsageVolume=EligibilityAssessment.relationshipMonths, CustomerProductandServiceTypeEligibility.ArrangementSubjectMatter.Subject=EligibilityAssessment.outcome")
{ assessCardEligibility; }

// ---- BIAN behaviour slice I ----

@parameter(path="CustomerProductAndServiceEligibility/{customerproductandserviceeligibilityid}/Request", method="PUT", tag="BIAN CustomerProductAndServiceEligibility")
@payload(request = "EligibilityReviewRequest.assessmentId=path.customerproductandserviceeligibilityid, EligibilityReviewRequest.reasonRef=body.Spp.reasonRef, EligibilityReviewRequest.requestedOn=body.Date.DateContent",
         response = "CustomerReference.InvolvementReference=EligibilityReview.assessmentId, Date.DateContent=EligibilityReview.requestedOn, Spp.reasonRef=EligibilityReview.reasonRef, Spp.reviewState=EligibilityReview.reviewState")
{ requestEligibilityReview; }

@parameter(path="CustomerProductAndServiceEligibility/{customerproductandserviceeligibilityid}/Exchange", method="PUT", tag="BIAN CustomerProductAndServiceEligibility")
@payload(request = "EligibilityReviewDecision.assessmentId=path.customerproductandserviceeligibilityid, EligibilityReviewDecision.reviewState=body.Spp.reviewState, EligibilityReviewDecision.decidedOn=body.Date.DateContent",
         response = "CustomerReference.InvolvementReference=EligibilityReview.assessmentId, Date.DateContent=EligibilityReview.decidedOn, Spp.reviewState=EligibilityReview.reviewState")
{ decideEligibilityReview; }
