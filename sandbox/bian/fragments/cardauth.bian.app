// BIAN 14.0 CardAuthorization (CR = CardAuthorization). Wire fields are the official CardTransactionRecord paths.
// Text slots carry business facts that have no dedicated BIAN field: merchant category in
// CardTransactionCategory, merchant id in MerchantLocation.LocationIdentification, account id in the debit
// account identification, card number in the issued device identification. Alias routes (G1) stay 501.
// Execute (authorize) is not routed: a scenario with a collection participant cannot take an explicit payload
// route in the spring-mybatis emit (SPRING_TARGET_UNSUPPORTED), so it stays 501.
@parameter(path="CardAuthorization/{cardauthorizationid}/Retrieve", method="GET", tag="BIAN CardAuthorization")
@payload(request = "PendingAuthorization.authId=path.cardauthorizationid",
         response = "CardTransactionRecord.TransactionIdentification.IdentifierValue=PendingAuthorization.authId, CardTransactionRecord.FinancialTransactionFromAccount.AccountIdentification.AccountIdentification.IdentifierValue=PendingAuthorization.accountId, CardTransactionIssuedDeviceReference.DeviceIdentification.DeviceIdentification.IdentifierValue=PendingAuthorization.cardNumber, CardTransactionRecord.MerchantLocation.LocationIdentification.IdentifierValue=PendingAuthorization.merchantId, CardTransactionRecord.CardTransactionCategory.Cardtransactioncategorytypevalues=PendingAuthorization.merchantCategory, CardTransactionRecord.Amount.AmountValue=PendingAuthorization.amount, CardTransactionRecord.CardTransactionDateTime.DateTimeContent=PendingAuthorization.authorizedOn, CardTransactionRecord.TransactionDescription=PendingAuthorization.outcome, CardTransactionRecord.CardPaymentStatus.StatusReason=PendingAuthorization.reason, CardTransactionRecord.TransactionStatus.TransactionStatus.StatusReason=PendingAuthorization.responseCode, CardTransactionRecord.MoneyTransferInstructionReference=PendingAuthorization.holdStatus")
{ viewAuthorization; }

@parameter(path="CardAuthorization/{cardauthorizationid}/Control", method="PUT", tag="BIAN CardAuthorization")
@payload(request = "PendingAuthorization.authId=path.cardauthorizationid, CardAccount.accountId=body.CardTransactionRecord.FinancialTransactionFromAccount.AccountIdentification.AccountIdentification.IdentifierValue, ExpiryRun.today=body.CardTransactionRecord.CardTransactionDateTime.DateTimeContent",
         response = "CardTransactionRecord.TransactionIdentification.IdentifierValue=PendingAuthorization.authId, CardTransactionRecord.Amount.AmountValue=PendingAuthorization.heldAmount, CardTransactionRecord.MoneyTransferInstructionReference=PendingAuthorization.holdStatus")
{ expireHold; }

@parameter(path="CardAuthorization/{cardauthorizationid}/Update", method="PUT", tag="BIAN CardAuthorization")
@payload(request = "PendingAuthorization.authId=path.cardauthorizationid",
         response = "CardTransactionRecord.TransactionIdentification.IdentifierValue=PendingAuthorization.authId, CardTransactionRecord.TransactionDescription=FraudResult.outcome")
{ flagFraud; }

// Grant: the cardholder over-limit consent. The path id names the card account; the evidence dates ride in the
// payment, transaction and card transaction date slots, the opt-in flag in the used-mechanism text.
@parameter(path="CardAuthorization/{cardauthorizationid}/Grant", method="PUT", tag="BIAN CardAuthorization")
@payload(request = "CardAccount.accountId=path.cardauthorizationid, ConsentInstruction.optedIn=body.CardTransactionRecord.PaymentTransactionUsedMechanism, ConsentInstruction.recordedOn=body.CardTransactionRecord.CardTransactionDateTime.DateTimeContent, ConsentInstruction.disclosureDeliveredOn=body.CardTransactionRecord.PaymentTransactionDatetime.PaymentDate.DateTimeContent, ConsentInstruction.confirmationDeliveredOn=body.CardTransactionRecord.TransactionDate.TransactionDate.DateTimeContent",
         response = "CardTransactionRecord.FinancialTransactionFromAccount.AccountIdentification.AccountIdentification.IdentifierValue=OverLimitConsent.accountId, CardTransactionRecord.CardTransactionDateTime.DateTimeContent=OverLimitConsent.recordedOn")
{ setOverLimitConsent; }

// Exchange: the recovering switch exchanges its stand-in decision for a host hold.
@parameter(path="CardAuthorization/{cardauthorizationid}/Exchange", method="PUT", tag="BIAN CardAuthorization")
@payload(request = "StandInRecovery.authId=path.cardauthorizationid, StandInRecovery.cardToken=body.CardTransactionIssuedDeviceReference.DeviceName.Name, StandInRecovery.cardNumber=body.CardTransactionIssuedDeviceReference.DeviceIdentification.DeviceIdentification.IdentifierValue, StandInRecovery.merchantCategory=body.CardTransactionRecord.CardTransactionCategory.Cardtransactioncategorytypevalues, StandInRecovery.recoveredOn=body.CardTransactionRecord.CardTransactionDateTime.DateTimeContent",
         response = "CardTransactionRecord.TransactionIdentification.IdentifierValue=PendingAuthorization.authId, CardTransactionRecord.FinancialTransactionFromAccount.AccountIdentification.AccountIdentification.IdentifierValue=PendingAuthorization.accountId, CardTransactionRecord.Amount.AmountValue=PendingAuthorization.heldAmount, CardTransactionRecord.TransactionDescription=PendingAuthorization.outcome, CardTransactionRecord.MoneyTransferInstructionReference=PendingAuthorization.holdStatus")
{ recoverStandInHold; }

@parameter(path="CardAuthorization/{cardauthorizationid}/Request", method="PUT", tag="BIAN CardAuthorization")
@payload(request = "DeviceCheckSelection.authId=path.cardauthorizationid, DeviceCheckSelection.deviceCheckId=body.CardTransactionAuthorizationRecord.AssessmentIdentification.IdentifierValue, DeviceReviewRequest.reviewReason=body.CardTransactionAuthorizationRecord.AssessmentDescription, DeviceReviewRequest.requestedOn=body.CardTransactionAuthorizationRecord.AssessmentDateTime.DateTimeContent",
         response = "CardTransactionRecord.TransactionIdentification.IdentifierValue=DeviceReview.authId, CardTransactionAuthorizationRecord.AssessmentIdentification.IdentifierValue=DeviceReview.deviceCheckId, CardTransactionAuthorizationRecord.AssessmentDescription=DeviceReview.reviewReason, CardTransactionAuthorizationRecord.AssessmentDateTime.DateTimeContent=DeviceReview.requestedOn, CardTransactionAuthorizationRecord.AssessmentResult=DeviceReview.result")
{ requestDeviceReview; }

@parameter(path="CardAuthorization/{cardauthorizationid}/DeviceCheck/{devicecheckid}/Update", method="PUT", tag="BIAN CardAuthorization")
@payload(request = "DeviceCheckSelection.authId=path.cardauthorizationid, DeviceCheckSelection.deviceCheckId=path.devicecheckid, DeviceReviewDecision.result=body.IssuedDeviceCheckResult.TestResult, DeviceReviewDecision.reviewedOn=body.SppProfile.ReviewedOn, DeviceReviewDecision.reviewReference=body.SppProfile.EvidenceReference",
         response = "IssuedDeviceCheckResult.TestResult=DeviceReview.result, IssuedDeviceCheckResult.TestDescription=DeviceReview.reviewReason, SppProfile.AuthorizationReference=DeviceReview.authId, SppProfile.DeviceCheckReference=DeviceReview.deviceCheckId, SppProfile.RequestedOn=DeviceReview.requestedOn, SppProfile.ReviewedOn=DeviceReview.reviewedOn, SppProfile.EvidenceReference=DeviceReview.reviewReference")
{ recordDeviceReview; }

@parameter(path="CardAuthorization/{cardauthorizationid}/DeviceCheck/{devicecheckid}/Retrieve", method="GET", tag="BIAN CardAuthorization")
@payload(request = "DeviceCheckSelection.authId=path.cardauthorizationid, DeviceCheckSelection.deviceCheckId=path.devicecheckid",
         response = "IssuedDeviceCheckResult.TestResult=DeviceReview.result, IssuedDeviceCheckResult.TestDescription=DeviceReview.reviewReason, SppProfile.AuthorizationReference=DeviceReview.authId, SppProfile.DeviceCheckReference=DeviceReview.deviceCheckId, SppProfile.RequestedOn=DeviceReview.requestedOn, SppProfile.ReviewedOn=DeviceReview.reviewedOn, SppProfile.EvidenceReference=DeviceReview.reviewReference")
{ retrieveDeviceReview; }

@rejectionStatus(AUTH_ID_REQUIRED="400", AMOUNT_NOT_POSITIVE="400", AUTHORIZATION_EXISTS="409", HOLD_NOT_OPEN="409", HOLD_NOT_DUE="409", CONSENT_ACCOUNT_CLOSED="409", CONSENT_EVIDENCE_REQUIRED="400", CONSENT_CHANGE_OUT_OF_ORDER="409", STAND_IN_NOT_APPROVED="409", INVALID_STAND_IN_RECOVERY="400", STAND_IN_AUTH_ID_CONFLICT="409", CHECK_EXISTS="409", CHECK_NOT_FOUND="404", REVIEW_ALREADY_COMPLETED="409", fallback="400") { }
