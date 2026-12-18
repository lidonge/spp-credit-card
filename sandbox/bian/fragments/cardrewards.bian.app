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

@rejectionStatus(POINTS_ACCOUNT_EXISTS="409", fallback="400") { }
