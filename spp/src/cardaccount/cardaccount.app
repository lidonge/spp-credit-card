domain cardaccount;

header requestContext {
    unique String globalSerialNumber;
    String callerId;
}

header responseContext {
    String status(Default = "OK");
}

tables entities {
    table CARD_ACCOUNT(CardAccount) {
        primarykey(CardAccount.accountId);
        index byCustomer(CardAccount.customerId);
    }
    table CARD_LINE(CardLine) {
        primarykey(CardLine.accountId);
    }
    table ISSUER_POOL(IssuerPool) {
        primarykey(IssuerPool.poolId);
    }
}

scope {
    local(in requestContext, out responseContext) {
    }
}
