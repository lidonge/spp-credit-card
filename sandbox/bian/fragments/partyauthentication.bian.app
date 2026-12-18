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

@rejectionStatus(UNKNOWN_PARTY="404", ASSESSMENT_EXISTS="409", INVALID_AUTHENTICATION_INPUT="400", CHALLENGE_NOT_FOUND="404", CHALLENGE_EXISTS="409", CHALLENGE_NOT_OPEN="409", CHALLENGE_EXPIRED="409", PARTY_RESTRICTED="403", fallback="400") { }

// ---- G1 aliases and collection routes (A-571) ----

@parameter(path="PartyAuthentication/{partyauthenticationid}/Document/{documentid}/Retrieve", method="GET", tag="BIAN PartyAuthentication")
@payload(request = "PartyAuthenticationAssessment.assessmentRef=path.partyauthenticationid, PartyAuthenticationAssessment.assessmentRef=path.documentid",
         response = "PartyReference.InvolvementReference=PartyAuthenticationAssessment.assessmentRef, PartyReference.PartyReference=PartyAuthenticationAssessment.partyId, CustomerReference.InvolvementReference=PartyAuthenticationAssessment.channel, AuthorisationTokenReference.TokenStatusDate.DateTimeContent=PartyAuthenticationAssessment.assessedOn, PartyAuthenticationConsolidationRecord=PartyAuthenticationAssessment.evidenceRef, PartyAuthenticationAssessmentProfile.PartyAuthenticationValue=PartyAuthenticationAssessment.verdict")
{ viewPartyAuthentication; }

@parameter(path="PartyAuthentication/{partyauthenticationid}/Document/Evaluate", method="POST", tag="BIAN PartyAuthentication")
@payload(request = "AuthenticationInput.assessmentRef=path.partyauthenticationid, AuthenticationInput.partyId=body.PartyReference.PartyReference, AuthenticationInput.channel=body.CustomerReference.InvolvementReference, AuthenticationInput.assessedOn=body.AuthorisationTokenReference.TokenStatusDate.DateTimeContent, AuthenticationInput.evidenceRef=body.PartyAuthenticationConsolidationRecord, AuthenticationInput.evidenceMatched=body.PartyAuthenticationAssessmentProfile.PartyAuthenticationValue",
         response = "PartyReference.InvolvementReference=PartyAuthenticationAssessment.assessmentRef, PartyReference.PartyReference=PartyAuthenticationAssessment.partyId, CustomerReference.InvolvementReference=PartyAuthenticationAssessment.channel, AuthorisationTokenReference.TokenStatusDate.DateTimeContent=PartyAuthenticationAssessment.assessedOn, PartyAuthenticationConsolidationRecord=PartyAuthenticationAssessment.evidenceRef, PartyAuthenticationAssessmentProfile.PartyAuthenticationValue=PartyAuthenticationAssessment.verdict")
{ evaluatePartyAuthentication; }

// ---- Step-up challenge lifecycle (bianbehH) ----

@parameter(path="PartyAuthentication/{partyauthenticationid}/Request", method="PUT", tag="BIAN PartyAuthentication")
@payload(request = "ChallengeOrder.challengeRef=path.partyauthenticationid, ChallengeOrder.partyId=body.PartyReference.PartyReference, ChallengeOrder.channel=body.CustomerReference.InvolvementReference, ChallengeOrder.issuedOn=body.AuthorisationTokenReference.TokenStatusDate.DateTimeContent, ChallengeOrder.validDays=body.SppProfile.ValidDays, ChallengeOrder.maxAttempts=body.SppProfile.MaxAttempts",
         response = "PartyReference.InvolvementReference=AuthenticationChallenge.challengeRef, PartyReference.PartyReference=AuthenticationChallenge.partyId, CustomerReference.InvolvementReference=AuthenticationChallenge.channel, AuthorisationTokenReference.TokenStatusDate.DateTimeContent=AuthenticationChallenge.issuedOn, PartyAuthenticationAssessmentProfile.PartyAuthenticationValue=AuthenticationChallenge.status, SppProfile.ExpiresOn=AuthenticationChallenge.expiresOn, SppProfile.MaxAttempts=AuthenticationChallenge.maxAttempts")
{ issueAuthenticationChallenge; }

@parameter(path="PartyAuthentication/{partyauthenticationid}/Execute", method="PUT", tag="BIAN PartyAuthentication")
@payload(request = "ChallengeAttempt.challengeRef=path.partyauthenticationid, ChallengeAttempt.attemptedOn=body.AuthorisationTokenReference.TokenStatusDate.DateTimeContent, ChallengeAttempt.evidenceMatched=body.PartyAuthenticationAssessmentProfile.PartyAuthenticationValue",
         response = "PartyReference.InvolvementReference=AuthenticationChallenge.challengeRef, PartyReference.PartyReference=AuthenticationChallenge.partyId, AuthorisationTokenReference.TokenStatusDate.DateTimeContent=AuthenticationChallenge.lastAttemptOn, PartyAuthenticationAssessmentProfile.PartyAuthenticationValue=AuthenticationChallenge.status, SppProfile.Attempts=AuthenticationChallenge.attempts, SppProfile.MaxAttempts=AuthenticationChallenge.maxAttempts")
{ recordChallengeAttempt; }
