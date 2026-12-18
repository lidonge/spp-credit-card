@parameter(path="CustomerAccessEntitlement/Evaluate", method="POST", tag="BIAN CustomerAccessEntitlement")
@payload(request = "CardAccessRequest.grantRef=body.CustomerAccessProfileRecord.AgreementIdentification.IdentifierValue, CardAccessRequest.partyId=body.CustomerReference.PartyReference, CardAccessRequest.channel=body.CustomerAccessProfileRecord.AgreementSubjectMatter, CardAccessRequest.deviceRef=body.CustomerAccessProfileRecord.AgreementDescription, CardAccessRequest.requestedOn=body.CustomerAccessProfileRecord.AgreementDate.DateTimeContent",
         response = "CustomerAccessProfileRecord.AgreementIdentification.IdentifierValue=CardAccessGrant.grantRef, CustomerReference.PartyReference=CardAccessGrant.partyId, CustomerAccessProfileRecord.AgreementSubjectMatter=CardAccessGrant.channel, CustomerAccessProfileRecord.AgreementDescription=CardAccessGrant.deviceRef, CustomerAccessAgreementValidFromToDate.FromDateTime.DateTimeContent=CardAccessGrant.validFrom, CustomerAccessAgreementValidFromToDate.ToDateTime.DateTimeContent=CardAccessGrant.validThrough")
{ checkCardAccess; }

@parameter(path="CustomerAccessEntitlement/{customeraccessentitlementid}/Grant", method="PUT", tag="BIAN CustomerAccessEntitlement")
@payload(request = "CardAccessTerms.grantRef=path.customeraccessentitlementid, CardAccessTerms.partyId=body.CustomerReference.PartyReference, CardAccessTerms.channel=body.CustomerAccessProfileRecord.AgreementSubjectMatter, CardAccessTerms.deviceRef=body.CustomerAccessProfileRecord.AgreementDescription, CardAccessTerms.validFrom=body.CustomerAccessAgreementValidFromToDate.FromDateTime.DateTimeContent, CardAccessTerms.validThrough=body.CustomerAccessAgreementValidFromToDate.ToDateTime.DateTimeContent",
         response = "CustomerAccessProfileRecord.AgreementIdentification.IdentifierValue=CardAccessGrant.grantRef, CustomerReference.PartyReference=CardAccessGrant.partyId, CustomerAccessProfileRecord.AgreementSubjectMatter=CardAccessGrant.channel, CustomerAccessProfileRecord.AgreementDescription=CardAccessGrant.deviceRef, CustomerAccessAgreementValidFromToDate.FromDateTime.DateTimeContent=CardAccessGrant.validFrom, CustomerAccessAgreementValidFromToDate.ToDateTime.DateTimeContent=CardAccessGrant.validThrough")
{ grantCardAccess; }

@parameter(path="CustomerAccessEntitlement/{customeraccessentitlementid}/Control", method="PUT", tag="BIAN CustomerAccessEntitlement")
@payload(request = "CardAccessLookup.grantRef=path.customeraccessentitlementid",
         response = "CustomerAccessProfileRecord.AgreementIdentification.IdentifierValue=CardAccessRevocation.grantRef")
{ revokeCardAccess; }

@parameter(path="CustomerAccessEntitlement/{customeraccessentitlementid}/Update", method="PUT", tag="BIAN CustomerAccessEntitlement")
@payload(request = "CardAccessExpiryChange.grantRef=path.customeraccessentitlementid, CardAccessExpiryChange.validThrough=body.CustomerAccessAgreementValidFromToDate.ToDateTime.DateTimeContent",
         response = "CustomerAccessProfileRecord.AgreementIdentification.IdentifierValue=CardAccessGrant.grantRef, CustomerAccessAgreementValidFromToDate.ToDateTime.DateTimeContent=CardAccessGrant.validThrough")
{ amendCardAccessExpiry; }

@rejectionStatus(UNKNOWN_PARTY="404", ACCESS_GRANT_EXISTS="409", ACCESS_GRANT_NOT_FOUND="404", ACCESS_ALREADY_REVOKED="409", ACCESS_NOT_ALLOWED="403", INVALID_ACCESS_GRANT="400", APPLICATION_NOT_FOUND="404", APPLICATION_EXISTS="409", APPLICATION_DECIDED="409", fallback="400") { }

// ---- G1 aliases and collection routes (A-571) ----

@parameter(path="CustomerAccessEntitlement/{customeraccessentitlementid}/Retrieve", method="GET", tag="BIAN CustomerAccessEntitlement")
@payload(request = "CardAccessRequest.grantRef=path.customeraccessentitlementid, CardAccessRequest.partyId=query.customerReferencePartyReference, CardAccessRequest.channel=query.customerAccessProfileRecordAgreementSubjectMatter, CardAccessRequest.deviceRef=query.customerAccessProfileRecordAgreementDescription, CardAccessRequest.requestedOn=query.agreementDateDateTimeContent",
         response = "CustomerAccessProfileRecord.AgreementIdentification.IdentifierValue=CardAccessGrant.grantRef, CustomerReference.PartyReference=CardAccessGrant.partyId, CustomerAccessProfileRecord.AgreementSubjectMatter=CardAccessGrant.channel, CustomerAccessProfileRecord.AgreementDescription=CardAccessGrant.deviceRef, CustomerAccessAgreementValidFromToDate.FromDateTime.DateTimeContent=CardAccessGrant.validFrom, CustomerAccessAgreementValidFromToDate.ToDateTime.DateTimeContent=CardAccessGrant.validThrough")
{ checkCardAccess; }

// ---- Access request and issuer decision (bianbehH) ----

@parameter(path="CustomerAccessEntitlement/{customeraccessentitlementid}/Request", method="PUT", tag="BIAN CustomerAccessEntitlement")
@payload(request = "CardAccessApplicationTerms.grantRef=path.customeraccessentitlementid, CardAccessApplicationTerms.partyId=body.CustomerReference.PartyReference, CardAccessApplicationTerms.channel=body.CustomerAccessProfileRecord.AgreementSubjectMatter, CardAccessApplicationTerms.deviceRef=body.CustomerAccessProfileRecord.AgreementDescription, CardAccessApplicationTerms.requestedOn=body.CustomerAccessProfileRecord.AgreementDate.DateTimeContent, CardAccessApplicationTerms.validDays=body.SppProfile.ValidDays",
         response = "CustomerAccessProfileRecord.AgreementIdentification.IdentifierValue=CardAccessApplication.grantRef, CustomerReference.PartyReference=CardAccessApplication.partyId, CustomerAccessProfileRecord.AgreementSubjectMatter=CardAccessApplication.channel, CustomerAccessProfileRecord.AgreementDescription=CardAccessApplication.deviceRef, CustomerAccessProfileRecord.AgreementDate.DateTimeContent=CardAccessApplication.requestedOn, SppProfile.ValidDays=CardAccessApplication.validDays, SppProfile.ApplicationStatus=CardAccessApplication.status")
{ requestCardAccess; }

@parameter(path="CustomerAccessEntitlement/{customeraccessentitlementid}/Exchange", method="PUT", tag="BIAN CustomerAccessEntitlement")
@payload(request = "CardAccessDecisionOrder.grantRef=path.customeraccessentitlementid, CardAccessDecisionOrder.decision=body.SppProfile.Decision, CardAccessDecisionOrder.decidedOn=body.CustomerAccessAgreementValidFromToDate.FromDateTime.DateTimeContent",
         response = "CustomerAccessProfileRecord.AgreementIdentification.IdentifierValue=CardAccessApplication.grantRef, SppProfile.ApplicationStatus=CardAccessApplication.status, CustomerAccessAgreementValidFromToDate.FromDateTime.DateTimeContent=CardAccessApplication.decidedOn")
{ decideCardAccessRequest; }
