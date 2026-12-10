domain cardledger;

header requestContext {
    unique String globalSerialNumber;
    String callerId;
}

header responseContext {
    String status(Default = "OK");
}

bind placeHold to cardaccount.placeHold;
bind settleHold to cardaccount.settleHold;
bind releaseHold to cardaccount.releaseHold;
bind chargeLine to cardaccount.chargeLine;
bind refundLine to cardaccount.refundLine;
bind unsettleHold to cardaccount.unsettleHold;
bind updatePendingAuthorization to cardauth.updatePendingAuthorization;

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
    table TRANSACTION_TYPE(TransactionType) {
        primarykey(TransactionType.typeCode);
    }
}

scope {
    local(in requestContext, out responseContext) {
        repository cardTransactionArray where (accountId == cardTransaction.accountId) using records findTransactionsOfAccount;
        repository transactionTypeArray using records findAllTransactionTypes;
    }
}
