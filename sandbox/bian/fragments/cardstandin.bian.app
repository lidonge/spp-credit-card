// BIAN 14.0 CardAuthorization/Evaluate: the stand-in evaluation lives in the cardstandin domain.
// Text slots: switch authorization id in TransactionIdentification, card token in the device name, the
// eligibility flag in TransactionDescription text and the issuer availability in PaymentTransactionUsedMechanism text.
@parameter(path="CardAuthorization/Evaluate", method="POST", tag="BIAN CardAuthorization")
@payload(request = "StandInRequest.authId=body.CardTransactionRecord.TransactionIdentification.IdentifierValue, StandInRequest.accountId=body.CardTransactionRecord.FinancialTransactionFromAccount.AccountIdentification.AccountIdentification.IdentifierValue, StandInRequest.cardToken=body.CardTransactionIssuedDeviceReference.DeviceName.Name, StandInRequest.businessDate=body.CardTransactionRecord.CardTransactionDateTime.DateTimeContent, StandInRequest.amount=body.CardTransactionRecord.Amount.AmountValue, StandInRequest.eligibleCard=body.CardTransactionRecord.TransactionDescription, StandInRequest.issuerAvailability=body.CardTransactionRecord.PaymentTransactionUsedMechanism",
         response = "CardTransactionRecord.TransactionIdentification.IdentifierValue=StandInDecision.authId, CardTransactionRecord.FinancialTransactionFromAccount.AccountIdentification.AccountIdentification.IdentifierValue=StandInDecision.accountId, CardTransactionRecord.Amount.AmountValue=StandInDecision.amount, CardTransactionRecord.CardTransactionDateTime.DateTimeContent=StandInDecision.businessDate, CardTransactionRecord.TransactionDescription=StandInDecision.outcome")
{ authorizeStandIn; }

@rejectionStatus(INVALID_REQUEST="400", AUTHORIZATION_KEY_REUSED="409", fallback="400") { }
