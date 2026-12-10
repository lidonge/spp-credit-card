domain cardclearing;

// Own application for the functional tests of this domain; the full platform application
// (cardplatform) lists every domain once the P2 branches are merged.
application cardclearingapp {
    environment testing {
        deploy cardproduct;
        deploy cardaccount;
        deploy carddevice;
        deploy cardauth;
        deploy cardledger;
        deploy cardclearing;
        transactions {
            mode: LOCAL;
            resource: cardDb;
        }
    }
}

header requestContext {
    unique String globalSerialNumber;
    String callerId;
}

header responseContext {
    String status(Default = "OK");
}

tables entities {
    table NETWORK_DUE(NetworkDue) {
        primarykey(NetworkDue.networkId);
    }
    table CLEARING_SUSPENSE(ClearingSuspense) {
        primarykey(ClearingSuspense.networkId);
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
