domain cardautopay;

header requestContext {
    unique String globalSerialNumber;
    String callerId;
}

header responseContext {
    String status(Default = "OK");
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
        query priorStatement using mybatis "mappers/cardbilling.xml#prior" readPriorStatement;
        query autopayInstruction using mybatis "mappers/cardautopay.xml#arrangement" readAutopayArrangement;
    }
}
