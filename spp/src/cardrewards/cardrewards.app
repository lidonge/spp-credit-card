domain cardrewards;

header requestContext {
    unique String globalSerialNumber;
    String callerId;
}

header responseContext {
    String status(Default = "OK");
}

play CardBalance by cardledger.CardBalance {
    accountId = accountId;
    cyclePurchase = cyclePurchase;
}

play CardLine by cardaccount.CardLine {
    accountId = accountId;
    available = available;
    used = used;
}

tables entities {
    table REWARDS_EXPENSE(RewardsExpense) {
        primarykey(RewardsExpense.expenseId);
    }
    table REWARD_PROGRAM(RewardProgram) {
        primarykey(RewardProgram.productCode);
    }
    table REWARD_RULE(RewardRule) {
        primarykey(RewardRule.productCode, RewardRule.categoryCode);
    }
    table POINTS_BALANCE(PointsBalance) {
        primarykey(PointsBalance.accountId);
    }
    table POINTS_ACCOUNT_CONTROL(PointsAccountControl) {
        primarykey(PointsAccountControl.accountId);
    }
    table POINTS_POOL(PointsPool) {
        primarykey(PointsPool.poolId);
    }
    table REWARD_LOT(RewardLot) {
        primarykey(RewardLot.accountId, RewardLot.expiryDay, RewardLot.txnId);
        unique index byAccountTxn(RewardLot.accountId, RewardLot.txnId);
    }
    table REWARD_REVERSAL(RewardReversal) {
        primarykey(RewardReversal.accountId, RewardReversal.txnId, RewardReversal.priorRefund);
    }
    table REWARD_EXPIRY(RewardExpiry) {
        primarykey(RewardExpiry.accountId, RewardExpiry.txnId);
    }
    table REWARD_AWARD(RewardAward) {
        primarykey(RewardAward.productCode, RewardAward.awardCode);
    }
    table REWARD_REDEMPTION(RewardRedemption) {
        primarykey(RewardRedemption.redemptionId);
        index byAccount(RewardRedemption.accountId);
    }
}

scope {
    local(in requestContext, out responseContext) {
        repository rewardRules where (productCode == rewardRule.productCode) using records findRulesOfProduct;
        repository rewardLots where (accountId == rewardRedemption.accountId) using records findRedemptionLots;
        repository rewardLots where (accountId == rewardLot.accountId) using records findLotsOfAccount;
        repository rewardLots where (accountId == pointsBalance.accountId) using records findAccountLots;
        repository rewardLots where (accountId == pointsExpirationSelection.accountId and expiryDay == pointsExpirationSelection.expiryDay) using records findExpiringLots;
        query lotHistories using mybatis "mappers/cardrewards.xml#lotHistory" readLotHistories;
        query pointsExpirationView using mybatis "mappers/cardrewards.xml#pointsExpiration" readPointsExpiration;
        query lotHistory using mybatis "mappers/cardrewards.xml#lotHistory" readTransactionAward;
        query rewardRedemption using mybatis "mappers/cardrewards.xml#transactionRedemption" readTransactionRedemption;
    }
}
