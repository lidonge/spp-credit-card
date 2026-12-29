domain carddelinquency;

header requestContext {
    unique String globalSerialNumber;
    String callerId;
}

header responseContext {
    String status(Default = "OK");
}


bind paymentsOf to cardpayment.paymentsOf;

play Statement by cardbilling.Statement {
    statementId = statementId;
    accountId = accountId;
    cycleNo = cycleNo;
    dueOn = dueOn;
    timelyOn = timelyOn;
    minimumDue = minimumDue;
    newBalance = newBalance;
    directClearing = directClearing;
    directPaid = directPaid;
    lateDirectPaid = lateDirectPaid;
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
}

play CardLine by cardaccount.CardLine {
    accountId = accountId;
    available = available;
    protectedCredit = protectedCredit;
    held = held;
    used = used;
}

play IssuerPool by cardaccount.IssuerPool {
    poolId = poolId;
    unassigned = unassigned;
}

tables entities {
    table DELINQUENCY_CONTACT(DelinquencyContact) {
        primarykey(DelinquencyContact.accountId, DelinquencyContact.oldestUnpaidDueOn, DelinquencyContact.milestoneDays);
    }
    table CHARGE_OFF_LOSS(ChargeOffLoss) {
        primarykey(ChargeOffLoss.lossId);
    }
    table DELINQUENCY_STATE(DelinquencyState) {
        primarykey(DelinquencyState.accountId);
    }
    table PENALTY_NOTICE(PenaltyNotice) {
        primarykey(PenaltyNotice.accountId, PenaltyNotice.noticeNo);
    }
    table PENALTY_REVIEW(PenaltyReview) {
        primarykey(PenaltyReview.accountId, PenaltyReview.reviewNo);
    }
    table STAGE_EVENT(StageEvent) {
        primarykey(StageEvent.accountId, StageEvent.seqNo);
    }
    table CHARGE_OFF_RECORD(ChargeOffRecord) {
        primarykey(ChargeOffRecord.accountId);
    }
    table COLLECTION_PLAN(CollectionPlan) {
        primarykey(CollectionPlan.accountId);
    }
    table PLAN_INSTALLMENT(PlanInstallment) {
        primarykey(PlanInstallment.paymentId);
    }
    table COLLECTIONS_HOLD(CollectionsHold) {
        primarykey(CollectionsHold.accountId);
    }
    table AGENCY_PLACEMENT(AgencyPlacement) {
        primarykey(AgencyPlacement.accountId);
    }
    table RECOVERY_ENTRY(RecoveryEntry) {
        primarykey(RecoveryEntry.accountId, RecoveryEntry.seqNo);
    }
    table PAYMENT_PROMISE(PaymentPromise) {
        primarykey(PaymentPromise.accountId, PaymentPromise.promiseRef);
    }
    table PROMISE_RESULT(PromiseResult) {
        primarykey(PromiseResult.accountId, PromiseResult.promiseRef);
    }
    table DELINQUENCY_RESOLUTION(DelinquencyResolution) {
        primarykey(DelinquencyResolution.accountId, DelinquencyResolution.resolutionRef);
    }
}

scope {
    local(in requestContext, out responseContext) {
        query statements using mybatis "mappers/cardbilling.xml#ageingStatements" statementsOf;
        query recoveryHistory using mybatis "mappers/carddelinquency.xml#recoveries" summarizeRecoveries;
        query delinquencyContact using mybatis "mappers/carddelinquency.xml#contact" readDelinquencyContact;
        query planInstallment using mybatis "mappers/carddelinquency.xml#installment" readDelinquencyPayment;
        query recoveryEntry using mybatis "mappers/carddelinquency.xml#recovery" readCollectionsPayment;
    }
}
