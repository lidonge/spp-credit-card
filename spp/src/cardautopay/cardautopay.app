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
}

scope {
    local(in requestContext, out responseContext) {
        query autopayInstruction using mybatis "mappers/cardautopay.xml#arrangement" readAutopayArrangement;
    }
}
