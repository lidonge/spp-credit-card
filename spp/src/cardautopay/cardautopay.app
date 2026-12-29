domain cardautopay;

header requestContext {
    unique String globalSerialNumber;
    String callerId;
}

header responseContext {
    String status(Default = "OK");
}

play DebitAccount by cardaccount.DebitAccount {
    fundingAccount = fundingAccount;
    available = available;
}

play CardStatement by cardbilling.Statement {
    statementId = statementId;
    directPaid = directPaid;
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
        query autopayPayment using mybatis "mappers/cardautopay.xml#payment" readAutopayPayment;
        query autopayInstruction using mybatis "mappers/cardautopay.xml#arrangement" readAutopayArrangement;
    }
}
