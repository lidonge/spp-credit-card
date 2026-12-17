domain cardledger;

header requestContext {
    unique String globalSerialNumber;
    String callerId;
}

header responseContext {
    String status(Default = "OK");
}

bind updatePendingAuthorization to cardauth.updatePendingAuthorization;
bind findReplayPayments to cardpayment.findReplayPayments;
bind replayAllocations to cardpayment.replayAllocations;
bind storeReplayPayments to cardpayment.storeReplayPayments;
bind updatePaymentAccount to cardpayment.updatePaymentAccount;

play CardLine by cardaccount.CardLine {
    accountId = accountId;
    available = available;
    held = held;
    used = used;
}

tables entities {
    table CARD_TRANSACTION(CardTransaction) {
        primarykey(CardTransaction.txnId);
        index byAccount(CardTransaction.accountId);
    }
    table CARD_BALANCE(CardBalance) {
        primarykey(CardBalance.accountId);
    }
    table NETWORK_SETTLEMENT(NetworkSettlement) {
        primarykey(NetworkSettlement.networkId);
    }
    table POSTING_FUNDING(PostingFunding) {
        primarykey(PostingFunding.fundingId);
    }
    table TRANSACTION_TYPE(TransactionType) {
        primarykey(TransactionType.typeCode);
    }
}

scope {
    local(in requestContext, out responseContext) {
        repository cardTransactionArray where (accountId == cardTransaction.accountId) using records findTransactionsOfAccount;
        repository transactionTypeArray using records findAllTransactionTypes;
        query transactionPeriodTotals using mybatis "mappers/cardledger.xml#transactionPeriodTotals" summarizeTransactionPeriod;
    }
}
