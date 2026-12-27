domain cardledger;

header requestContext {
    unique String globalSerialNumber;
    String callerId;
}

header responseContext {
    String status(Default = "OK");
}

bind findReplayPayments to cardpayment.findReplayPayments;
bind replayAllocations to cardpayment.replayAllocations;
bind storeReplayPayments to cardpayment.storeReplayPayments;
bind updatePaymentAccount to cardpayment.updatePaymentAccount;
bind checkFxQuote to cardbilling.checkFxQuote;
bind convertBillingAmount to cardbilling.convertBillingAmount;
bind checkConvertedAmount to cardbilling.checkConvertedAmount;
bind checkAccountTerms to cardbilling.checkAccountTerms;
bind pricePostingFees to cardbilling.pricePostingFees;
bind checkFirstYearDates to cardbilling.checkFirstYearDates;
bind capPostingFees to cardbilling.capPostingFees;
bind checkPostingFees to cardbilling.checkPostingFees;

play FeeAllowance by cardbilling.BillingAccount {
    accountId = accountId;
    feeRoom = feeRoom;
    feeReserve = feeReserve;
}

play FeeIncome by cardbilling.FeeIncome {
    bookId = bookId;
    total = total;
}

play CardLine by cardaccount.CardLine {
    accountId = accountId;
    available = available;
    held = held;
    used = used;
}

tables entities {
    table CLEARING_RECORD(ClearingRecord) {
        primarykey(ClearingRecord.networkId, ClearingRecord.recordRef);
        index byFile(ClearingRecord.fileId, ClearingRecord.networkId);
        index byOriginal(ClearingRecord.networkId, ClearingRecord.originalRef);
    }
    table TRANSACTION_REVERSAL(TransactionReversal) {
        primarykey(TransactionReversal.txnId);
    }
    table CARD_TRANSACTION(CardTransaction) {
        primarykey(CardTransaction.txnId);
        unique index byHold(CardTransaction.holdKey);
        index byAccount(CardTransaction.accountId);
        index byAuthorization(CardTransaction.authId, CardTransaction.status);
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
        query pendingAuthorization using mybatis "mappers/cardledger.xml#postingHold" readPostingHold;
        query clearingRecords using mybatis "mappers/cardclearing.xml#reversalHistory" findReversalHistory;
        query cardTransactionArray using mybatis "mappers/cardledger.xml#transactions" findTransactionsOfAccount;
        repository transactionTypeArray using records findAllTransactionTypes;
        query clearingCapture using mybatis "mappers/cardledger.xml#clearingCapture" readClearingCapture;
        query clearingMatching using mybatis "mappers/cardledger.xml#clearingMatching" readClearingMatching;
        query transactionPeriodTotals using mybatis "mappers/cardledger.xml#transactionPeriodTotals" summarizeTransactionPeriod;
    }
}
