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
bind lockNetworkClearing to cardclearing.lockNetworkClearing;
bind updateNetworkClearing to cardclearing.updateNetworkClearing;
bind checkFxQuote to cardbilling.checkFxQuote;
bind convertBillingAmount to cardbilling.convertBillingAmount;
bind checkConvertedAmount to cardbilling.checkConvertedAmount;
bind checkAccountTerms to cardbilling.checkAccountTerms;
bind pricePostingFees to cardbilling.pricePostingFees;
bind checkFirstYearDates to cardbilling.checkFirstYearDates;
bind capPostingFees to cardbilling.capPostingFees;
bind checkPostingFees to cardbilling.checkPostingFees;
bind lockBillingAccount to cardbilling.lockBillingAccount;
bind recordFeeTotals to cardbilling.recordFeeTotals;
bind updateBillingAccount to cardbilling.updateBillingAccount;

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
        query clearingRecords using mybatis "mappers/cardclearing.xml#reversalHistory" findReversalHistory;
        repository cardTransactionArray where (accountId == cardTransaction.accountId) using records findTransactionsOfAccount;
        repository transactionTypeArray using records findAllTransactionTypes;
        query clearingCapture using mybatis "mappers/cardledger.xml#clearingCapture" readClearingCapture;
        query clearingMatching using mybatis "mappers/cardledger.xml#clearingMatching" readClearingMatching;
        query transactionPeriodTotals using mybatis "mappers/cardledger.xml#transactionPeriodTotals" summarizeTransactionPeriod;
    }
}
