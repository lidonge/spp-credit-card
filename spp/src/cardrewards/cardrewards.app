domain cardrewards;

// Own application for the functional tests of this domain; the full platform application
// (cardplatform) lists every domain once the P2 branches are merged.
application cardrewardsapp {
    environment testing {
        deploy cardrewards;
        deploy cardproduct;
        deploy cardaccount;
        deploy carddevice;
        deploy cardauth;
        deploy cardledger;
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

bind refundLine to cardaccount.refundLine;
bind bookRefund to cardledger.bookRefund;

tables entities {
    table REWARD_PROGRAM(RewardProgram) {
        primarykey(RewardProgram.productCode);
    }
    table REWARD_RULE(RewardRule) {
        primarykey(RewardRule.productCode, RewardRule.categoryCode);
    }
    table POINTS_BALANCE(PointsBalance) {
        primarykey(PointsBalance.accountId);
    }
    table POINTS_POOL(PointsPool) {
        primarykey(PointsPool.poolId);
    }
    table REWARD_LOT(RewardLot) {
        primarykey(RewardLot.accountId, RewardLot.expiryDay, RewardLot.txnId);
    }
    table REWARD_REDEMPTION(RewardRedemption) {
        primarykey(RewardRedemption.redemptionId);
        index byAccount(RewardRedemption.accountId);
    }
}

scope {
    local(in requestContext, out responseContext) {
        repository rewardRules where (productCode == rewardRule.productCode) using records findRulesOfProduct;
        repository rewardLots where (accountId == rewardLot.accountId) using records findLotsOfAccount;
    }
}
