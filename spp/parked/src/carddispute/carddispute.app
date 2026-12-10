domain carddispute;

header requestContext {
    unique String globalSerialNumber;
    String callerId;
}

header responseContext {
    String status(Default = "OK");
}

bind chargeLine to cardaccount.chargeLine;
bind refundLine to cardaccount.refundLine;
bind holdDisputedPrincipal to cardbilling.holdDisputedPrincipal;
bind recoverFromNetwork to cardbilling.recoverFromNetwork;
bind absorbDisputeLoss to cardbilling.absorbDisputeLoss;
bind redebitDisputedPrincipal to cardbilling.redebitDisputedPrincipal;
bind billDisputeInterest to cardbilling.billDisputeInterest;
bind creditDisputeInterest to cardbilling.creditDisputeInterest;
bind creditDisputeFees to cardbilling.creditDisputeFees;

tables entities {
    table DISPUTE_CASE(DisputeCase) {
        primarykey(DisputeCase.disputeId);
        index byAccount(DisputeCase.accountId);
    }
    table DISPUTE_STATE(DisputeState) {
        primarykey(DisputeState.disputeId);
    }
    table DISPUTE_OUTCOME(DisputeOutcome) {
        primarykey(DisputeOutcome.disputeId);
    }
}

scope {
    local(in requestContext, out responseContext) {
    }
}
