domain carddispute;

header requestContext {
    unique String globalSerialNumber;
    String callerId;
}

header responseContext {
    String status(Default = "OK");
}

play CardBalance by cardledger.CardBalance {
    accountId = accountId;
    billedPurchase = billedPurchase;
    billedCash = billedCash;
    billedTransfer = billedTransfer;
    billedPromo = billedPromo;
    cyclePurchase = cyclePurchase;
    interest = interest;
    fees = fees;
    creditBalance = creditBalance;
}

play CardLine by cardaccount.CardLine {
    accountId = accountId;
    available = available;
    used = used;
    protectedCredit = protectedCredit;
}

play InterestIncome by cardbilling.InterestIncome {
    bookId = bookId;
    total = total;
}

play FeeIncome by cardbilling.FeeIncome {
    bookId = bookId;
    total = total;
}

tables entities {
    table ISSUER_CLAIM(IssuerClaim) {
        primarykey(IssuerClaim.txnId);
        index byAccount(IssuerClaim.accountId);
    }
    table CLAIM_FINDING(ClaimFinding) {
        primarykey(ClaimFinding.txnId);
    }
    table DISPUTE_SUSPENSE(DisputeSuspense) {
        primarykey(DisputeSuspense.suspenseId);
    }
    table DISPUTE_CASE(DisputeCase) {
        primarykey(DisputeCase.disputeId);
        index byAccount(DisputeCase.accountId);
    }
    table DISPUTE_ACK(DisputeAcknowledgement) {
        primarykey(DisputeAcknowledgement.disputeId);
    }
    table CHARGEBACK(Chargeback) {
        primarykey(Chargeback.disputeId);
    }
    table DISPUTE_OUTCOME(DisputeOutcome) {
        primarykey(DisputeOutcome.disputeId);
    }
    table NETWORK_DISPUTE_TERMS(NetworkDisputeTerms) {
        primarykey(NetworkDisputeTerms.termsId);
    }
    table NETWORK_CASE(NetworkCase) {
        primarykey(NetworkCase.disputeId);
    }
    table NETWORK_FILING(NetworkFiling) {
        primarykey(NetworkFiling.disputeId);
    }
    table REPRESENTMENT(Representment) {
        primarykey(Representment.disputeId);
    }
    table PRE_ARBITRATION(PreArbitration) {
        primarykey(PreArbitration.disputeId);
    }
    table PRE_ARBITRATION_RESPONSE(PreArbitrationResponse) {
        primarykey(PreArbitrationResponse.disputeId);
    }
    table ARBITRATION(Arbitration) {
        primarykey(Arbitration.disputeId);
    }
    table NETWORK_CLOSURE(NetworkClosure) {
        primarykey(NetworkClosure.disputeId);
    }
}

scope {
    local(in requestContext, out responseContext) {
        query disputeState using mybatis "mappers/carddispute.xml#dispute" readDisputeState;
        query claimStatus using mybatis "mappers/carddispute.xml#pending" readClaimStatus;
        query claimProtection using mybatis "mappers/carddispute.xml#protection" sumClaimProtection;
    }
}
