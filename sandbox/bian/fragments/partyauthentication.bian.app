@parameter(path="PartyAuthentication/Evaluate", method="POST", tag="BIAN PartyAuthentication")
@payload(request = "AuthenticationInput.assessmentRef=body.PartyReference.InvolvementReference, AuthenticationInput.partyId=body.PartyReference.PartyReference, AuthenticationInput.channel=body.CustomerReference.InvolvementReference, AuthenticationInput.assessedOn=body.AuthorisationTokenReference.TokenStatusDate.DateTimeContent, AuthenticationInput.evidenceRef=body.PartyAuthenticationConsolidationRecord, AuthenticationInput.evidenceMatched=body.PartyAuthenticationAssessmentProfile.PartyAuthenticationValue",
         response = "PartyReference.InvolvementReference=PartyAuthenticationAssessment.assessmentRef, PartyReference.PartyReference=PartyAuthenticationAssessment.partyId, CustomerReference.InvolvementReference=PartyAuthenticationAssessment.channel, AuthorisationTokenReference.TokenStatusDate.DateTimeContent=PartyAuthenticationAssessment.assessedOn, PartyAuthenticationConsolidationRecord=PartyAuthenticationAssessment.evidenceRef, PartyAuthenticationAssessmentProfile.PartyAuthenticationValue=PartyAuthenticationAssessment.verdict")
{ evaluatePartyAuthentication; }

@parameter(path="PartyAuthentication/{partyauthenticationid}/Retrieve", method="GET", tag="BIAN PartyAuthentication")
@payload(request = "PartyAuthenticationAssessment.assessmentRef=path.partyauthenticationid",
         response = "PartyReference.InvolvementReference=PartyAuthenticationAssessment.assessmentRef, PartyReference.PartyReference=PartyAuthenticationAssessment.partyId, CustomerReference.InvolvementReference=PartyAuthenticationAssessment.channel, AuthorisationTokenReference.TokenStatusDate.DateTimeContent=PartyAuthenticationAssessment.assessedOn, PartyAuthenticationConsolidationRecord=PartyAuthenticationAssessment.evidenceRef, PartyAuthenticationAssessmentProfile.PartyAuthenticationValue=PartyAuthenticationAssessment.verdict")
{ viewPartyAuthentication; }

@parameter(path="PartyAuthentication/{partyauthenticationid}/Grant", method="PUT", tag="BIAN PartyAuthentication")
@payload(request = "ClearanceRequest.assessmentRef=path.partyauthenticationid, ClearanceRequest.grantedOn=body.SppProfile.GrantedOn, ClearanceRequest.validDays=body.SppProfile.ValidDays",
         response = "PartyReference.InvolvementReference=AuthenticationClearance.assessmentRef, PartyReference.PartyReference=AuthenticationClearance.partyId, SppProfile.GrantedOn=AuthenticationClearance.grantedOn, SppProfile.ValidThrough=AuthenticationClearance.validThrough")
{ grantAuthenticationClearance; }

@rejectionStatus(UNKNOWN_PARTY="404", ASSESSMENT_EXISTS="409", INVALID_AUTHENTICATION_INPUT="400", fallback="400") { }

// ---- G1 aliases and collection routes (A-571) ----

@parameter(path="PartyAuthentication/{partyauthenticationid}/Document/{documentid}/Retrieve", method="GET", tag="BIAN PartyAuthentication")
@payload(request = "PartyAuthenticationAssessment.assessmentRef=path.partyauthenticationid, PartyAuthenticationAssessment.assessmentRef=path.documentid",
         response = "PartyReference.InvolvementReference=PartyAuthenticationAssessment.assessmentRef, PartyReference.PartyReference=PartyAuthenticationAssessment.partyId, CustomerReference.InvolvementReference=PartyAuthenticationAssessment.channel, AuthorisationTokenReference.TokenStatusDate.DateTimeContent=PartyAuthenticationAssessment.assessedOn, PartyAuthenticationConsolidationRecord=PartyAuthenticationAssessment.evidenceRef, PartyAuthenticationAssessmentProfile.PartyAuthenticationValue=PartyAuthenticationAssessment.verdict")
{ viewPartyAuthentication; }

@parameter(path="PartyAuthentication/{partyauthenticationid}/Document/Evaluate", method="POST", tag="BIAN PartyAuthentication")
@payload(request = "AuthenticationInput.assessmentRef=path.partyauthenticationid, AuthenticationInput.partyId=body.PartyReference.PartyReference, AuthenticationInput.channel=body.CustomerReference.InvolvementReference, AuthenticationInput.assessedOn=body.AuthorisationTokenReference.TokenStatusDate.DateTimeContent, AuthenticationInput.evidenceRef=body.PartyAuthenticationConsolidationRecord, AuthenticationInput.evidenceMatched=body.PartyAuthenticationAssessmentProfile.PartyAuthenticationValue",
         response = "PartyReference.InvolvementReference=PartyAuthenticationAssessment.assessmentRef, PartyReference.PartyReference=PartyAuthenticationAssessment.partyId, CustomerReference.InvolvementReference=PartyAuthenticationAssessment.channel, AuthorisationTokenReference.TokenStatusDate.DateTimeContent=PartyAuthenticationAssessment.assessedOn, PartyAuthenticationConsolidationRecord=PartyAuthenticationAssessment.evidenceRef, PartyAuthenticationAssessmentProfile.PartyAuthenticationValue=PartyAuthenticationAssessment.verdict")
{ evaluatePartyAuthentication; }
