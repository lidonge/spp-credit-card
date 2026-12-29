domain cardpayment;

header requestContext {
    unique String globalSerialNumber;
    String callerId;
}

header responseContext {
    String status(Default = "OK");
}

play EarlierStatement by cardbilling.Statement {
    statementId = statementId;
    cycleNo = cycleNo;
    dueOn = dueOn;
    timelyOn = timelyOn;
    minimumDue = minimumDue;
    directPaid = directPaid;
    lateDirectPaid = lateDirectPaid;
}

play PriorStatement by cardbilling.Statement {
    statementId = statementId;
    minimumDue = minimumDue;
    dueOn = dueOn;
    timelyOn = timelyOn;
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
    creditBalance = creditBalance;
}

play CardLine by cardaccount.CardLine {
    accountId = accountId;
    available = available;
    used = used;
}

tables entities {
    table PAYMENT(Payment) {
        primarykey(Payment.paymentId);
        index byAccount(Payment.accountId, Payment.returned, Payment.receiptSequence);
    }
    table PAYMENT_ACCOUNT(PaymentAccount) {
        primarykey(PaymentAccount.accountId);
    }
    table PAYMENT_CLEARING(PaymentClearing) {
        primarykey(PaymentClearing.clearingId);
    }
    table PAYMENT_RETURN(PaymentReturn) {
        primarykey(PaymentReturn.paymentId);
    }
    table CREDIT_REFUND(CreditRefund) {
        primarykey(CreditRefund.accountId, CreditRefund.refundNo);
    }
}

scope {
    local(in requestContext, out responseContext) {
        query externalOrder using mybatis "mappers/cardautopay.xml#externalOrder" readExternalOrder;
        query earlierStatement using mybatis "mappers/cardbilling.xml#earlierStatement" readEarlierStatement;
        query priorStatement using mybatis "mappers/cardbilling.xml#paymentStatement" readPriorStatement;
        repository payments where (accountId == replayBalance.accountId and returned == replayBalance.returned
            and receiptSequence > replayBalance.paymentWatermark) using records findReplayPayments;
        repository payments where (accountId == paymentAccount.accountId and returned == NOT_RETURNED) using records paymentsOf;
        persist payments update keys (paymentId) storeReplayPayments;
    }
}
