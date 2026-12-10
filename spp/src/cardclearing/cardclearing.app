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

tables entities {
    table NETWORK_CLEARING(NetworkClearing) {
        primarykey(NetworkClearing.networkId);
    }
    table ISSUER_FUNDING(IssuerFunding) {
        primarykey(IssuerFunding.fundId);
    }
    table CLEARING_RECORD(ClearingRecord) {
        primarykey(ClearingRecord.networkId, ClearingRecord.recordRef);
        index byFile(ClearingRecord.fileId);
    }
    table SETTLEMENT_RECORD(SettlementRecord) {
        primarykey(SettlementRecord.settlementId);
    }
}

scope {
    local(in requestContext, out responseContext) {
        repository clearingRecords where (networkId == reversalOf.networkId and recordRef == reversalOf.recordRef) using records findOriginalRecord;
        query fileSummaries using mybatis "mappers/cardclearing.xml#fileSummary" summarizeFile;
    }
}
