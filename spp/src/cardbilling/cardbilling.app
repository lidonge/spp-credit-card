domain cardbilling;

header requestContext {
    unique String globalSerialNumber;
    String callerId;
}

header responseContext {
    String status(Default = "OK");
}

bind paymentsOf to cardpayment.paymentsOf;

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
    table NON_RECEIVING_DAY(NonReceivingDay) {
        primarykey(NonReceivingDay.regimeCode, NonReceivingDay.day);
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
    table FEE_CHARGE(FeeCharge) {
        primarykey(FeeCharge.accountId, FeeCharge.feeNo);
    }
    table FEE_WAIVER(FeeWaiver) {
        primarykey(FeeWaiver.waiverId);
        index byCycle(FeeWaiver.accountId, FeeWaiver.cycleNo);
    }
    table DAY_CAPTURE(DayCapture) {
        primarykey(DayCapture.captureId);
        unique index byAccountDay(DayCapture.accountId, DayCapture.asOf);
    }
    table STATEMENT(Statement) {
        primarykey(Statement.statementId);
        unique index byAccountCycle(Statement.accountId, Statement.cycleNo);
    }
}

scope {
    local(in requestContext, out responseContext) {
        query activePenalty using mybatis "mappers/cardbilling.xml#activePenalty" readActivePenalty;
        query priorStatement using mybatis "mappers/cardbilling.xml#prior" readPriorStatement;
        query postedDebits using mybatis "mappers/cardbilling.xml#cycleDebits" readCycleDebits;
        query feeSummary using mybatis "mappers/cardbilling.xml#fees" summarizeFees;
        repository nonReceivingDays where (regimeCode == dueCalendar.regimeCode and day >= dueCalendar.fromOn) using records nonReceivingDaysIn;
        repository statements where (accountId == billingAccount.accountId) using records statementsOf;
        query statementSummaries using mybatis "mappers/cardbilling.xml#statementHistory" readStatementHistory;
        query statement using mybatis "mappers/cardbilling.xml#statement" readStatement;
        query statementLines using mybatis "mappers/cardbilling.xml#statementLines" readStatementLines;
        query cycleInterestSummaries using mybatis "mappers/cardbilling.xml#cycleInterestHistory" readCycleInterestHistory;
        query cycleInterestDetail using mybatis "mappers/cardbilling.xml#cycleInterest" readCycleInterest;
    }
}
