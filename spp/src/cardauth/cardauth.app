domain cardauth;

header requestContext {
    unique String globalSerialNumber;
    String callerId;
}

header responseContext {
    String status(Default = "OK");
}

bind placeHold to cardaccount.placeHold;
bind releaseHold to cardaccount.releaseHold;

play CardBalance by cardledger.CardBalance {
    accountId = accountId;
    cycleCash = cycleCash;
    billedCash = billedCash;
}

tables entities {
    table OVER_LIMIT_CONSENT(OverLimitConsent) {
        primarykey(OverLimitConsent.accountId);
    }
    table PENDING_AUTHORIZATION(PendingAuthorization) {
        primarykey(PendingAuthorization.authId);
        index byAccount(PendingAuthorization.accountId);
        index byDue(PendingAuthorization.holdStatus, PendingAuthorization.expiresOn);
    }
}

scope {
    local(in requestContext, out responseContext) {
        repository pendingAuthorizationArray where (accountId == pendingAuthorization.accountId) using records findHoldsOfAccount;
        repository pendingAuthorizationArray where (holdStatus == expiryRun.dueStatus and expiresOn <= expiryRun.today) using records findDueHolds;
    }
}
