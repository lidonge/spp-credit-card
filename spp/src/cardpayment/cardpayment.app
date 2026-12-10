domain cardpayment;

header requestContext {
    unique String globalSerialNumber;
    String callerId;
}

header responseContext {
    String status(Default = "OK");
}

bind refundLine to cardaccount.refundLine;
bind chargeLine to cardaccount.chargeLine;
bind remitBuckets to cardbilling.remitBuckets;
bind restoreBuckets to cardbilling.restoreBuckets;

tables entities {
    table PAYMENT(Payment) {
        primarykey(Payment.paymentId);
        index byAccount(Payment.accountId);
    }
    table PAYMENT_RETURN(PaymentReturn) {
        primarykey(PaymentReturn.paymentId);
    }
    table PAYMENT_CREDIT(PaymentCredit) {
        primarykey(PaymentCredit.accountId);
    }
    table CREDIT_WATCH(CreditWatch) {
        primarykey(CreditWatch.accountId);
    }
    table PAYMENT_CHANNEL(PaymentChannel) {
        primarykey(PaymentChannel.channelId);
    }
    table PAYMENT_CLEARING(PaymentClearing) {
        primarykey(PaymentClearing.clearingId);
    }
}

scope {
    local(in requestContext, out responseContext) {
    }
}
