domain cardpayment;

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
    billedPurchase = billedPurchase;
    billedCash = billedCash;
    billedTransfer = billedTransfer;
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
        index byAccount(Payment.accountId);
    }
    table PAYMENT_RETURN(PaymentReturn) {
        primarykey(PaymentReturn.paymentId);
    }
    table PAYMENT_ACCOUNT(PaymentAccount) {
        primarykey(PaymentAccount.accountId);
    }
    table PAYMENT_CLEARING(PaymentClearing) {
        primarykey(PaymentClearing.clearingId);
    }
}

scope {
    local(in requestContext, out responseContext) {
    }
}
