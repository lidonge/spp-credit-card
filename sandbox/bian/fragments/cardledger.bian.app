@parameter(path="CardClearing/{cardclearingid}/Capture/{captureid}/Retrieve", method="GET", tag="BIAN CardClearing")
@payload(request = "ClearingItemSelection.fileId=path.cardclearingid, ClearingItemSelection.recordRef=path.captureid, ClearingItemSelection.networkId=query.networkId",
         response = "CardTransactionNetworkReference.CardNetwork=ClearingCapture.networkId, CardTransactionAmount.AmountValue=ClearingCapture.amount, CardTransactionLocationReference.LocationName.Name=ClearingCapture.merchantName, SppProfile.RecordType=ClearingCapture.recordType, SppProfile.MerchantCategoryCode=ClearingCapture.categoryCode, SppProfile.OriginalRecordReference=ClearingCapture.originalRef, SppProfile.FileReference=ClearingCapture.fileId, SppProfile.RecordReference=ClearingCapture.recordRef, SppProfile.AuthorizationReference=ClearingCapture.authId")
{ viewClearingCapture; }

@parameter(path="CardClearing/{cardclearingid}/Matching/{matchingid}/Retrieve", method="GET", tag="BIAN CardClearing")
@payload(request = "ClearingItemSelection.fileId=path.cardclearingid, ClearingItemSelection.recordRef=path.matchingid, ClearingItemSelection.networkId=query.networkId",
         response = "MatchingTaskResult.TestResult=ClearingMatching.outcome, MatchingTaskResult.TestDescription=ClearingMatching.reason, SppProfile.NetworkReference=ClearingMatching.networkId, SppProfile.AccountReference=ClearingMatching.accountId, SppProfile.PostedTransactionReference=ClearingMatching.postedTxnId, SppProfile.PostedOn=ClearingMatching.postedOn, SppProfile.FileReference=ClearingMatching.fileId, SppProfile.RecordReference=ClearingMatching.recordRef, SppProfile.AuthorizationReference=ClearingMatching.authId")
{ viewClearingMatching; }

// ---- G1 aliases and collection routes (A-571) ----

@parameter(path="CardClearing/Initiate", method="POST", tag="BIAN CardClearing")
@payload(request = "ClearingRecord.networkId=body.CardTransactionNetworkReference.CardNetwork, ReversalOf.networkId=body.CardTransactionNetworkReference.CardNetwork, ClearingRecord.recordRef=body.SppProfile.RecordReference, ClearingRecord.fileId=body.SppProfile.FileReference, ClearingRecord.recordType=body.SppProfile.RecordType, ClearingRecord.postedOn=body.SppProfile.PostedOn, ClearingRecord.cardNumber=body.SppProfile.CardNumber, ClearingRecord.categoryCode=body.SppProfile.MerchantCategoryCode, ClearingRecord.merchantName=body.CardTransactionLocationReference.LocationName.Name, ClearingRecord.amount=body.CardTransactionAmount.AmountValue, FeeIncome.bookId=body.SppProfile.FeeBookReference",
         response = "CardTransactionNetworkReference.CardNetwork=ClearingRecord.networkId, SppProfile.RecordReference=ClearingRecord.recordRef, SppProfile.FileReference=ClearingRecord.fileId, SppProfile.Outcome=ClearingRecord.outcome, SppProfile.Reason=ClearingRecord.reason, SppProfile.PostedTransactionReference=ClearingRecord.postedTxnId, SppProfile.AccountReference=ClearingRecord.accountId")
{ ingestPresentment; }

@parameter(path="CardClearing/{cardclearingid}/Capture/{captureid}/Update", method="PUT", tag="BIAN CardClearing")
@payload(request = "ClearingRecord.fileId=path.cardclearingid, ClearingRecord.recordRef=path.captureid, ClearingRecord.networkId=body.CardTransactionNetworkReference.CardNetwork, ReversalOf.networkId=body.CardTransactionNetworkReference.CardNetwork, ClearingRecord.recordType=body.SppProfile.RecordType, ClearingRecord.postedOn=body.SppProfile.PostedOn, ClearingRecord.cardNumber=body.SppProfile.CardNumber, ClearingRecord.categoryCode=body.SppProfile.MerchantCategoryCode, ClearingRecord.merchantName=body.CardTransactionLocationReference.LocationName.Name, ClearingRecord.amount=body.CardTransactionAmount.AmountValue, FeeIncome.bookId=body.SppProfile.FeeBookReference",
         response = "CardTransactionNetworkReference.CardNetwork=ClearingRecord.networkId, SppProfile.RecordReference=ClearingRecord.recordRef, SppProfile.FileReference=ClearingRecord.fileId, SppProfile.Outcome=ClearingRecord.outcome, SppProfile.Reason=ClearingRecord.reason, SppProfile.PostedTransactionReference=ClearingRecord.postedTxnId, SppProfile.AccountReference=ClearingRecord.accountId")
{ ingestPresentment; }
