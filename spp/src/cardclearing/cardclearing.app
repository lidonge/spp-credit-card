domain cardclearing;

header requestContext {
    unique String globalSerialNumber;
    String callerId;
}

header responseContext {
    String status(Default = "OK");
}

play NetworkSettlement by cardledger.NetworkSettlement {
    networkId = networkId;
    position = position;
}

play PaymentClearing by cardpayment.PaymentClearing {
    clearingId = clearingId;
    position = position;
}

play ChargeOffLoss by carddelinquency.ChargeOffLoss {
    lossId = lossId;
    recovered = recovered;
}

play DisputeSuspense by carddispute.DisputeSuspense {
    suspenseId = suspenseId;
    networkRecoverable = networkRecoverable;
    absorbed = absorbed;
}

tables entities {
    table NETWORK_CLEARING(NetworkClearing) {
        primarykey(NetworkClearing.networkId);
    }
    table ISSUER_FUNDING(IssuerFunding) {
        primarykey(IssuerFunding.fundId);
    }
    table CLEARING_RECORD(ClearingRecord) {
        primarykey(ClearingRecord.networkId, ClearingRecord.recordRef);
        index byFile(ClearingRecord.fileId, ClearingRecord.networkId);
        index byOriginal(ClearingRecord.networkId, ClearingRecord.originalRef);
    }
    table SWEEP_RECORD(SweepRecord) {
        primarykey(SweepRecord.sweepId);
    }
    table RECOVERY_RECORD(RecoveryRecord) {
        primarykey(RecoveryRecord.recoveryId);
    }
    table SETTLEMENT_RECORD(SettlementRecord) {
        primarykey(SettlementRecord.settlementId);
        index settlementByFile(SettlementRecord.networkId, SettlementRecord.fileId);
    }
}

scope {
    local(in requestContext, out responseContext) {
        query clearingRecords using mybatis "mappers/cardclearing.xml#reversalHistory" findReversalHistory;
        query fileTotals using mybatis "mappers/cardclearing.xml#clearingControl" sumClearingFile;
        query fileTotals using mybatis "mappers/cardclearing.xml#settlementControl" sumSettlementFile;
        query fileSummaries using mybatis "mappers/cardclearing.xml#fileSummary" summarizeFile;
    }
}
