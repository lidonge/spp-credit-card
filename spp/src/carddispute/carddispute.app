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
    interest = interest;
    fees = fees;
}

play CardLine by cardaccount.CardLine {
    accountId = accountId;
    available = available;
    used = used;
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
    table DISPUTE_SUSPENSE(DisputeSuspense) {
        primarykey(DisputeSuspense.suspenseId);
    }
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
