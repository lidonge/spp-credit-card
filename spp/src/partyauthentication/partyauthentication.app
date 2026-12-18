domain partyauthentication;

tables entities {
    table PARTY_AUTHENTICATION_ASSESSMENT(PartyAuthenticationAssessment) {
        primarykey(PartyAuthenticationAssessment.assessmentRef);
    }
    table AUTHENTICATION_CLEARANCE(AuthenticationClearance) {
        primarykey(AuthenticationClearance.assessmentRef);
    }
    table AUTHENTICATION_CHALLENGE(AuthenticationChallenge) {
        primarykey(AuthenticationChallenge.challengeRef);
    }
}

blank AuthenticationInput.assessmentRef { read: null, "", spaces; write: ""; }
blank AuthenticationInput.partyId { read: null, "", spaces; write: ""; }
blank AuthenticationInput.evidenceRef { read: null, "", spaces; write: ""; }

scope {
    local {
    }
}
