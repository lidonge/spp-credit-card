@parameter(path="RewardPointsAccount/Initiate", method="POST", tag="BIAN RewardPointsAccount")
@payload(request = "PointsBalance.accountId=body.RewardPointsLogReference.LogIdentification.IdentifierValue, PointsBalance.productCode=body.Spp.productCode, PoolOpening.openedOn=body.RewardPointsLogReference.LogDate.DateTimeContent",
         response = "RewardPointsLogReference.LogIdentification.IdentifierValue=PointsBalance.accountId, RewardPointsLogReference.LogDate.DateTimeContent=PointsBalance.openedOn, RewardPointsLogPosition.PositionValue=PointsBalance.points, Spp.productCode=PointsBalance.productCode")
{ openPointsAccount; }

@parameter(path="RewardPointsAccount/{rewardpointsaccountid}/Retrieve", method="GET", tag="BIAN RewardPointsAccount")
@payload(request = "PointsBalance.accountId=path.rewardpointsaccountid",
         response = "RewardPointsLogReference.LogIdentification.IdentifierValue=PointsBalance.accountId, RewardPointsLogReference.LogDate.DateTimeContent=PointsBalance.openedOn, RewardPointsLogPosition.PositionValue=PointsBalance.points, Spp.productCode=PointsBalance.productCode")
{ viewPointsBalance; }

@parameter(path="RewardPointsAccount/{rewardpointsaccountid}/Update", method="PUT", tag="BIAN RewardPointsAccount")
@payload(request = "RewardProgram.productCode=path.rewardpointsaccountid, ProgramChange.minorPer100Points=body.Spp.minorPer100Points, ProgramChange.expiryMonths=body.Spp.expiryMonths, ProgramChange.minRedeem=body.Spp.minRedeem, ProgramChange.maintainedBy=body.Spp.maintainedBy",
         response = "Spp.productCode=RewardProgram.productCode, Spp.minorPer100Points=RewardProgram.minorPer100Points, Spp.expiryMonths=RewardProgram.expiryMonths, Spp.minRedeem=RewardProgram.minRedeem, Spp.maintainedBy=RewardProgram.maintainedBy")
{ maintainRewardProgram; }

@parameter(path="RewardPointsAwardsAndRedemption/Initiate", method="POST", tag="BIAN RewardPointsAwardsAndRedemption")
@payload(request = "RewardAward.productCode=body.Spp.productCode, RewardAward.awardCode=body.Spp.awardCode, AwardTerms.pointCost=body.Spp.pointCost, AwardTerms.enabled=body.Spp.enabled",
         response = "Spp.productCode=RewardAward.productCode, Spp.awardCode=RewardAward.awardCode, Spp.pointCost=RewardAward.pointCost, Spp.enabled=RewardAward.enabled")
{ maintainRewardAward; }

@parameter(path="RewardPointsAccount/{rewardpointsaccountid}/Expiration/{expirationid}/Retrieve", method="GET", tag="BIAN RewardPointsAccount")
@payload(request = "PointsExpirationSelection.accountId=path.rewardpointsaccountid, PointsExpirationSelection.expiryDay=path.expirationid",
         response = "RewardPointsLogReference.LogIdentification.IdentifierValue=PointsExpirationView.accountId, ExpirationReference.EventIdentification.IdentifierValue=PointsExpirationView.expiryDay, ExpirationReference.EventValue=PointsExpirationView.pointsRemaining")
{ viewPointsExpiration; }

@parameter(path="RewardPointsAwardsAndRedemption/{rewardpointsawardsandredemptionid}/Retrieve", method="GET", tag="BIAN RewardPointsAwardsAndRedemption")
@payload(request = "RewardTransactionSelection.transactionRef=path.rewardpointsawardsandredemptionid, RewardTransactionSelection.accountId=query.accountId, RewardTransactionSelection.kind=query.kind",
         response = "RewardPointsTransactionTransaction.TransactionIdentification.IdentifierValue=RewardTransactionSelection.transactionRef, Spp.accountId=RewardTransactionSelection.accountId, Spp.kind=RewardTransactionSelection.kind, Spp.award.pointsEarned=RewardLot.earned, Spp.award.pointsRemaining=RewardLot.remaining, Spp.award.expiryDay=RewardLot.expiryDay, Spp.redemption.points=RewardRedemption.points, Spp.redemption.creditMinorUnits=RewardRedemption.credit, Spp.redemption.redeemedOn=RewardRedemption.redeemedOn, Spp.redemption.awardCode=RewardRedemption.awardCode")
{ viewRewardTransaction; }

@parameter(path="RewardPointsAccount/{rewardpointsaccountid}/Control", method="PUT", tag="BIAN RewardPointsAccount")
@payload(request = "PointsAccountInstruction.accountId=path.rewardpointsaccountid, PointsAccountInstruction.frozen=body.Spp.frozen, PointsAccountInstruction.changedOn=body.RewardPointsLogReference.LogDate.DateTimeContent",
         response = "RewardPointsLogReference.LogIdentification.IdentifierValue=PointsAccountControl.accountId, RewardPointsLogReference.LogDate.DateTimeContent=PointsAccountControl.changedOn, Spp.frozen=PointsAccountControl.frozen")
{ controlPointsAccount; }

@rejectionStatus(POINTS_ACCOUNT_EXISTS="409", REDEMPTION_EXISTS="409", fallback="400") { }

// ---- G1 aliases and collection routes (A-571) ----

@parameter(path="RewardPointsAccount/{rewardpointsaccountid}/Grant", method="PUT", tag="BIAN RewardPointsAccount")
@payload(request = "BonusGrant.accountId=path.rewardpointsaccountid, BonusGrant.bonusRef=body.Spp.bonusReference, BonusGrant.points=body.Spp.points, BonusGrant.grantedOn=body.Spp.grantedOn, PointsPool.poolId=body.Spp.poolReference",
         response = "RewardPointsLogReference.LogIdentification.IdentifierValue=RewardLot.accountId, Spp.bonusReference=RewardLot.txnId, Spp.points=RewardLot.earned, Spp.expiryDay=RewardLot.expiryDay")
{ grantBonusPoints; }

@parameter(path="RewardPointsAwardsAndRedemption/{rewardpointsawardsandredemptionid}/Award/Initiate", method="POST", tag="BIAN RewardPointsAwardsAndRedemption")
@payload(request = "RewardLot.accountId=path.rewardpointsawardsandredemptionid, PointsBalance.accountId=path.rewardpointsawardsandredemptionid, RewardLot.txnId=body.Spp.transactionReference, RewardLot.categoryCode=body.Spp.categoryCode, RewardLot.amount=body.Spp.amount, EarnEvent.earnedOn=body.Spp.earnedOn, PointsPool.poolId=body.Spp.poolReference, RewardProgram.productCode=body.Spp.productCode, RewardRule.productCode=body.Spp.productCode",
         response = "RewardPointsLogReference.LogIdentification.IdentifierValue=RewardLot.accountId, Spp.transactionReference=RewardLot.txnId, Spp.points=RewardLot.earned, Spp.expiryDay=RewardLot.expiryDay, Spp.multiplierPct=RewardLot.multiplierPct")
{ awardPoints; }

@parameter(path="RewardPointsAccount/{rewardpointsaccountid}/Capture", method="PUT", tag="BIAN RewardPointsAccount")
@payload(request = "RewardLot.accountId=path.rewardpointsaccountid, PointsBalance.accountId=path.rewardpointsaccountid, RewardLot.txnId=body.Spp.transactionReference, RewardLot.categoryCode=body.Spp.categoryCode, RewardLot.amount=body.Spp.amount, EarnEvent.earnedOn=body.Spp.earnedOn, PointsPool.poolId=body.Spp.poolReference, RewardProgram.productCode=body.Spp.productCode, RewardRule.productCode=body.Spp.productCode",
         response = "RewardPointsLogReference.LogIdentification.IdentifierValue=RewardLot.accountId, Spp.transactionReference=RewardLot.txnId, Spp.points=RewardLot.earned, Spp.expiryDay=RewardLot.expiryDay, Spp.multiplierPct=RewardLot.multiplierPct")
{ awardPoints; }

@parameter(path="RewardPointsAccount/{rewardpointsaccountid}/Capture/{captureid}/Capture", method="PUT", tag="BIAN RewardPointsAccount")
@payload(request = "RewardLot.accountId=path.rewardpointsaccountid, PointsBalance.accountId=path.rewardpointsaccountid, RewardLot.txnId=path.captureid, RewardLot.categoryCode=body.Spp.categoryCode, RewardLot.amount=body.Spp.amount, EarnEvent.earnedOn=body.Spp.earnedOn, PointsPool.poolId=body.Spp.poolReference, RewardProgram.productCode=body.Spp.productCode, RewardRule.productCode=body.Spp.productCode",
         response = "RewardPointsLogReference.LogIdentification.IdentifierValue=RewardLot.accountId, Spp.transactionReference=RewardLot.txnId, Spp.points=RewardLot.earned, Spp.expiryDay=RewardLot.expiryDay, Spp.multiplierPct=RewardLot.multiplierPct")
{ awardPoints; }

@parameter(path="RewardPointsAccount/{rewardpointsaccountid}/Capture/Initiate", method="POST", tag="BIAN RewardPointsAccount")
@payload(request = "RewardLot.accountId=path.rewardpointsaccountid, PointsBalance.accountId=path.rewardpointsaccountid, RewardLot.txnId=body.Spp.transactionReference, RewardLot.categoryCode=body.Spp.categoryCode, RewardLot.amount=body.Spp.amount, EarnEvent.earnedOn=body.Spp.earnedOn, PointsPool.poolId=body.Spp.poolReference, RewardProgram.productCode=body.Spp.productCode, RewardRule.productCode=body.Spp.productCode",
         response = "RewardPointsLogReference.LogIdentification.IdentifierValue=RewardLot.accountId, Spp.transactionReference=RewardLot.txnId, Spp.points=RewardLot.earned, Spp.expiryDay=RewardLot.expiryDay, Spp.multiplierPct=RewardLot.multiplierPct")
{ awardPoints; }

@parameter(path="RewardPointsAccount/{rewardpointsaccountid}/Expiration/Initiate", method="POST", tag="BIAN RewardPointsAccount")
@payload(request = "PointsExpiry.asOf=body.Spp.asOf, PointsBalance.accountId=path.rewardpointsaccountid, RewardLot.accountId=path.rewardpointsaccountid, PointsPool.poolId=body.Spp.poolReference",
         response = "RewardPointsLogReference.LogIdentification.IdentifierValue=PointsBalance.accountId, Spp.asOf=PointsExpiry.asOf, Spp.expiredPoints=PointsExpiry.expired, RewardPointsLogPosition.PositionValue=PointsBalance.points")
{ expirePoints; }

@parameter(path="RewardPointsAccount/{rewardpointsaccountid}/Expiration/{expirationid}/Capture", method="PUT", tag="BIAN RewardPointsAccount")
@payload(request = "PointsExpiry.asOf=path.expirationid, PointsBalance.accountId=path.rewardpointsaccountid, RewardLot.accountId=path.rewardpointsaccountid, PointsPool.poolId=body.Spp.poolReference",
         response = "RewardPointsLogReference.LogIdentification.IdentifierValue=PointsBalance.accountId, Spp.asOf=PointsExpiry.asOf, Spp.expiredPoints=PointsExpiry.expired, RewardPointsLogPosition.PositionValue=PointsBalance.points")
{ expirePoints; }

@parameter(path="RewardPointsAccount/{rewardpointsaccountid}/Expiration/{expirationid}/Update", method="PUT", tag="BIAN RewardPointsAccount")
@payload(request = "PointsExpiry.asOf=path.expirationid, PointsBalance.accountId=path.rewardpointsaccountid, RewardLot.accountId=path.rewardpointsaccountid, PointsPool.poolId=body.Spp.poolReference",
         response = "RewardPointsLogReference.LogIdentification.IdentifierValue=PointsBalance.accountId, Spp.asOf=PointsExpiry.asOf, Spp.expiredPoints=PointsExpiry.expired, RewardPointsLogPosition.PositionValue=PointsBalance.points")
{ expirePoints; }

@parameter(path="RewardPointsAwardsAndRedemption/{rewardpointsawardsandredemptionid}/Award/{awardid}/Update", method="PUT", tag="BIAN RewardPointsAwardsAndRedemption")
@payload(request = "PointsReversal.txnId=path.awardid, PointsReversal.refundAmount=body.Spp.refundAmount, PointsReversal.reason=body.Spp.reason, PointsBalance.accountId=path.rewardpointsawardsandredemptionid, RewardLot.accountId=path.rewardpointsawardsandredemptionid, PointsPool.poolId=body.Spp.poolReference",
         response = "RewardPointsLogReference.LogIdentification.IdentifierValue=PointsBalance.accountId, Spp.transactionReference=PointsReversal.txnId, Spp.refundAmount=PointsReversal.refundAmount, Spp.claw=PointsReversal.claw, RewardPointsLogPosition.PositionValue=PointsBalance.points")
{ reversePoints; }

@parameter(path="RewardPointsAccount/{rewardpointsaccountid}/Capture/{captureid}/Update", method="PUT", tag="BIAN RewardPointsAccount")
@payload(request = "PointsReversal.txnId=path.captureid, PointsReversal.refundAmount=body.Spp.refundAmount, PointsReversal.reason=body.Spp.reason, PointsBalance.accountId=path.rewardpointsaccountid, RewardLot.accountId=path.rewardpointsaccountid, PointsPool.poolId=body.Spp.poolReference",
         response = "RewardPointsLogReference.LogIdentification.IdentifierValue=PointsBalance.accountId, Spp.transactionReference=PointsReversal.txnId, Spp.refundAmount=PointsReversal.refundAmount, Spp.claw=PointsReversal.claw, RewardPointsLogPosition.PositionValue=PointsBalance.points")
{ reversePoints; }

@parameter(path="RewardPointsAwardsAndRedemption/{rewardpointsawardsandredemptionid}/Redemption/{redemptionid}/Update", method="PUT", tag="BIAN RewardPointsAwardsAndRedemption")
@payload(request = "RewardRedemption.redemptionId=path.redemptionid, RewardRedemption.accountId=path.rewardpointsawardsandredemptionid, RewardRedemption.redeemedOn=body.Spp.redeemedOn, RewardRedemption.awardCode=body.Spp.awardCode, PointsPool.poolId=body.Spp.poolReference, RewardProgram.productCode=body.Spp.productCode",
         response = "RewardPointsLogReference.LogIdentification.IdentifierValue=RewardRedemption.accountId, Spp.redemptionReference=RewardRedemption.redemptionId, Spp.awardCode=RewardRedemption.awardCode, Spp.points=RewardRedemption.points, Spp.redeemedOn=RewardRedemption.redeemedOn")
{ redeemRewardAward; }

@parameter(path="RewardPointsAwardsAndRedemption/{rewardpointsawardsandredemptionid}/Execute", method="PUT", tag="BIAN RewardPointsAwardsAndRedemption")
@payload(request = "RewardRedemption.redemptionId=body.Spp.redemptionReference, RewardRedemption.accountId=path.rewardpointsawardsandredemptionid, RewardRedemption.redeemedOn=body.Spp.redeemedOn, RewardRedemption.awardCode=body.Spp.awardCode, PointsPool.poolId=body.Spp.poolReference, RewardProgram.productCode=body.Spp.productCode",
         response = "RewardPointsLogReference.LogIdentification.IdentifierValue=RewardRedemption.accountId, Spp.redemptionReference=RewardRedemption.redemptionId, Spp.awardCode=RewardRedemption.awardCode, Spp.points=RewardRedemption.points, Spp.redeemedOn=RewardRedemption.redeemedOn")
{ redeemRewardAward; }

// ---- BIAN behaviour slice I ----

@parameter(path="RewardPointsAwardsAndRedemption/{rewardpointsawardsandredemptionid}/Exchange", method="PUT", tag="BIAN RewardPointsAwardsAndRedemption")
@payload(request = "PointsBalance.accountId=path.rewardpointsawardsandredemptionid, RewardRedemption.accountId=path.rewardpointsawardsandredemptionid, RewardRedemption.redemptionId=body.Spp.redemptionReference, RewardRedemption.points=body.Spp.points, RewardRedemption.redeemedOn=body.Spp.redeemedOn, RewardProgram.productCode=body.Spp.productCode, CardBalance.accountId=path.rewardpointsawardsandredemptionid",
         response = "RewardPointsLogReference.LogIdentification.IdentifierValue=RewardRedemption.accountId, Spp.redemptionReference=RewardRedemption.redemptionId, Spp.points=RewardRedemption.points, Spp.creditMinorUnits=RewardRedemption.credit, Spp.redeemedOn=RewardRedemption.redeemedOn")
{ quoteRedemption; }
