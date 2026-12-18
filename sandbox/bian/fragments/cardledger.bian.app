@parameter(path="CardClearing/{cardclearingid}/Capture/{captureid}/Retrieve", method="GET", tag="BIAN CardClearing")
@payload(request = "ClearingItemSelection.fileId=path.cardclearingid, ClearingItemSelection.recordRef=path.captureid, ClearingItemSelection.networkId=query.networkId",
         response = "CardTransactionNetworkReference.CardNetwork=ClearingCapture.networkId, CardTransactionAmount.AmountValue=ClearingCapture.amount, CardTransactionLocationReference.LocationName.Name=ClearingCapture.merchantName, SppProfile.RecordType=ClearingCapture.recordType, SppProfile.MerchantCategoryCode=ClearingCapture.categoryCode, SppProfile.OriginalRecordReference=ClearingCapture.originalRef, SppProfile.FileReference=ClearingCapture.fileId, SppProfile.RecordReference=ClearingCapture.recordRef, SppProfile.AuthorizationReference=ClearingCapture.authId")
{ viewClearingCapture; }

@parameter(path="CardClearing/{cardclearingid}/Matching/{matchingid}/Retrieve", method="GET", tag="BIAN CardClearing")
@payload(request = "ClearingItemSelection.fileId=path.cardclearingid, ClearingItemSelection.recordRef=path.matchingid, ClearingItemSelection.networkId=query.networkId",
         response = "MatchingTaskResult.TestResult=ClearingMatching.outcome, MatchingTaskResult.TestDescription=ClearingMatching.reason, SppProfile.NetworkReference=ClearingMatching.networkId, SppProfile.AccountReference=ClearingMatching.accountId, SppProfile.PostedTransactionReference=ClearingMatching.postedTxnId, SppProfile.PostedOn=ClearingMatching.postedOn, SppProfile.FileReference=ClearingMatching.fileId, SppProfile.RecordReference=ClearingMatching.recordRef, SppProfile.AuthorizationReference=ClearingMatching.authId")
{ viewClearingMatching; }
