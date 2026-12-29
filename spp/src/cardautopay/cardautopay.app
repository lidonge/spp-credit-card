domain cardautopay;

header requestContext {
    unique String globalSerialNumber;
    String callerId;
}

header responseContext {
    String status(Default = "OK");
}

bind allocateBuckets to cardpayment.allocateBuckets;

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

play DebitAccount by cardaccount.DebitAccount {
    fundingAccount = fundingAccount;
    available = available;
}

play CardStatement by cardbilling.Statement {
    statementId = statementId;
    directPaid = directPaid;
    lateDirectPaid = lateDirectPaid;
    directClearing = directClearing;
}

tables entities {
    table AUTOPAY(AutopayInstruction) {
        primarykey(AutopayInstruction.accountId);
    }
    table AUTOPAY_PAYMENT(AutopayPayment) {
        primarykey(AutopayPayment.paymentId);
    }
}

scope {
    local(in requestContext, out responseContext) {
        query previousReturn using mybatis "mappers/cardautopay.xml#previousReturn" readPreviousReturn;
        query priorStatement using mybatis "mappers/cardbilling.xml#prior" readPriorStatement;
        query autopayPayment using mybatis "mappers/cardautopay.xml#payment" readAutopayPayment;
        query autopayInstruction using mybatis "mappers/cardautopay.xml#arrangement" readAutopayArrangement;
    }
}
