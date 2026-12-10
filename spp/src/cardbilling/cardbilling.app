domain cardbilling;

header requestContext {
    unique String globalSerialNumber;
    String callerId;
}

header responseContext {
    String status(Default = "OK");
}

bind chargeLine to cardaccount.chargeLine;

tables entities {
    table REGULATORY_LIMITS(RegulatoryLimits) {
        primarykey(RegulatoryLimits.regimeCode);
    }
    table BILLING_TERMS(BillingTerms) {
        primarykey(BillingTerms.productCode);
    }
    table BILLING_ACCOUNT(BillingAccount) {
        primarykey(BillingAccount.accountId);
    }
    table BILLING_BALANCE(BillingBalance) {
        primarykey(BillingBalance.accountId);
    }
    table INTEREST_INCOME(InterestIncome) {
        primarykey(InterestIncome.bookId);
    }
    table FEE_INCOME(FeeIncome) {
        primarykey(FeeIncome.bookId);
    }
    table DAY_CAPTURE(DayCapture) {
        primarykey(DayCapture.captureId);
        index byAccount(DayCapture.accountId);
    }
    table STATEMENT(Statement) {
        primarykey(Statement.statementId);
        index byAccount(Statement.accountId);
    }
}

scope {
    local(in requestContext, out responseContext) {
    }
}
