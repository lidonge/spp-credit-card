domain cardauth;

header requestContext {
    unique String globalSerialNumber;
    String callerId;
}

header responseContext {
    String status(Default = "OK");
}

bind journalRelease to cardledger.insertCardTransaction;
bind placeHold to cardaccount.placeHold;
bind releaseHold to cardaccount.releaseHold;

play CardBalance by cardledger.CardBalance {
    accountId = accountId;
    cycleCash = cycleCash;
    billedCash = billedCash;
}

tables entities {
    table DEVICE_REVIEW(DeviceReview) {
        primarykey(DeviceReview.authId, DeviceReview.deviceCheckId);
    }
    table OVER_LIMIT_CONSENT(OverLimitConsent) {
        primarykey(OverLimitConsent.accountId);
    }
    table PENDING_AUTHORIZATION(PendingAuthorization) {
        primarykey(PendingAuthorization.authId);
        index byAccount(PendingAuthorization.accountId);
        index byDue(PendingAuthorization.expiresOn);
    }
}

scope {
    local(in requestContext, out responseContext) {
        query deviceReview using mybatis "mappers/cardauth.xml#deviceReview" readDeviceReview;
        query lineMove using mybatis "mappers/cardauth.xml#openAmount" readOpenAmount;
        query holdDisposition using mybatis "mappers/cardauth.xml#disposition" readDisposition;
        query pendingAuthorizations using mybatis "mappers/cardauth.xml#byAccount" findHoldsOfAccount;
        query pendingAuthorizations using mybatis "mappers/cardauth.xml#due" findDueHolds;
    }
}
