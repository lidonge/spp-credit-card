domain partyauthentication;

tables entities {
    table PARTY_AUTHENTICATION_ASSESSMENT(PartyAuthenticationAssessment) {
        primarykey(PartyAuthenticationAssessment.assessmentRef);
    }
}

blank AuthenticationInput.assessmentRef { read: null, "", spaces; write: ""; }
blank AuthenticationInput.partyId { read: null, "", spaces; write: ""; }
blank AuthenticationInput.evidenceRef { read: null, "", spaces; write: ""; }

scope {
    local {
    }
}
