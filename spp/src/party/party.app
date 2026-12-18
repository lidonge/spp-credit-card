domain party;

header requestContext {
    unique String globalSerialNumber;
    String callerId;
}

header responseContext {
    String status(Default = "OK");
}

tables entities {
    table PARTY_REFERENCE(PartyReference) {
        primarykey(PartyReference.partyId);
    }
    table PARTY_RESTRICTION(PartyRestriction) {
        primarykey(PartyRestriction.partyId);
    }
}

scope {
    local(in requestContext, out responseContext) {
    }
}
