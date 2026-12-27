domain cardaccount;

header requestContext {
    unique String globalSerialNumber;
    String callerId;
}

header responseContext {
    String status(Default = "OK");
}

play CardBalance by cardledger.CardBalance {
    accountId = accountId;
    creditBalance = creditBalance;
}

tables entities {
    table DEBIT_ACCOUNT(DebitAccount) {
        primarykey(DebitAccount.fundingAccount);
    }
    table CREDIT_LIMIT_NOTICE(CreditLimitNotice) {
        primarykey(CreditLimitNotice.accountId, CreditLimitNotice.reductionOn);
    }
    table CARD_ACCOUNT(CardAccount) {
        primarykey(CardAccount.accountId);
        index byCustomer(CardAccount.customerId);
    }
    table ACCOUNT_CHANGE(AccountChange) {
        primarykey(AccountChange.accountId, AccountChange.changeNo);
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
