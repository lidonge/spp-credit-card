domain cardentitlement;

tables entities {
    table CARD_ACCESS_GRANT(CardAccessGrant) {
        primarykey(CardAccessGrant.grantRef);
    }
    table CARD_ACCESS_REVOCATION(CardAccessRevocation) {
        primarykey(CardAccessRevocation.grantRef);
    }
}

blank CardAccessTerms.grantRef { read: null, "", spaces; write: ""; }
blank CardAccessTerms.partyId { read: null, "", spaces; write: ""; }
blank CardAccessTerms.deviceRef { read: null, "", spaces; write: ""; }
blank CardAccessLookup.grantRef { read: null, "", spaces; write: ""; }
blank CardAccessRequest.grantRef { read: null, "", spaces; write: ""; }
blank CardAccessRequest.partyId { read: null, "", spaces; write: ""; }
blank CardAccessRequest.deviceRef { read: null, "", spaces; write: ""; }

blank CardAccessExpiryChange.grantRef { read: null, "", spaces; write: ""; }

scope {
    local {
    }
}
