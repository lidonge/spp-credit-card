domain cardbilling;

header requestContext {
    unique String globalSerialNumber;
    String callerId;
}

header responseContext {
    String status(Default = "OK");
}

tables entities {
    table BILLED_BALANCE(BilledBalance) {
        primarykey(BilledBalance.accountId);
    }
    table ISSUER_INCOME(IssuerIncome) {
        primarykey(IssuerIncome.incomeId);
    }
    table DISPUTE_SUSPENSE(DisputeSuspense) {
        primarykey(DisputeSuspense.suspenseId);
    }
    table CHARGE_OFF_LOSS(ChargeOffLoss) {
        primarykey(ChargeOffLoss.lossId);
    }
    table AGEING_INPUT(AgeingInput) {
        primarykey(AgeingInput.accountId);
    }
}

scope {
    local(in requestContext, out responseContext) {
    }
}

quantumStore ledger {
    attribute BilledBalance.billedPrincipal;
    attribute BilledBalance.interest;
    attribute BilledBalance.fees;
    attribute IssuerIncome.interestTotal;
    attribute IssuerIncome.feeTotal;
    attribute DisputeSuspense.position;
    attribute DisputeSuspense.networkRecoverable;
    attribute DisputeSuspense.absorbed;
    attribute ChargeOffLoss.total;
    attribute ChargeOffLoss.recovered;
}
