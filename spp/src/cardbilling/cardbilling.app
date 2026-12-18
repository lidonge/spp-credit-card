domain cardbilling;

header requestContext {
    unique String globalSerialNumber;
    String callerId;
}

header responseContext {
    String status(Default = "OK");
}

play CardBalance by cardledger.CardBalance {
    accountId = accountId;
    cyclePurchase = cyclePurchase;
    cycleCash = cycleCash;
    cycleTransfer = cycleTransfer;
    cyclePromo = cyclePromo;
    billedPurchase = billedPurchase;
    billedCash = billedCash;
    billedTransfer = billedTransfer;
    billedPromo = billedPromo;
    interest = interest;
    fees = fees;
    creditBalance = creditBalance;
}

play CardLine by cardaccount.CardLine {
    accountId = accountId;
    available = available;
    used = used;
}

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
        repository billingAccount where (accountId == billingAccount.accountId) using records for update lockBillingAccount;
        repository statements where (accountId == billingAccount.accountId) using records statementsOf;
    }
}
