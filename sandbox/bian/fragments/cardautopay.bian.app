@parameter(path="PaymentOrderInitiation/Initiate", method="POST", tag="BIAN PaymentOrderInitiation")
@payload(request = "AutopayInstruction.accountId=body.PayeeProductInstanceReference.ProductAgreementIdentification.IdentifierValue, AutopayInstruction.fundingAccount=body.PayerProductInstanceReference.ProductAgreementIdentification.IdentifierValue, AutopayInstruction.mode=body.Spp.mode, AutopayInstruction.fixedAmount=body.Spp.fixedAmount, AutopayChange.effectiveOn=body.Date.DateTimeContent",
         response = "PayeeProductInstanceReference.ProductAgreementIdentification.IdentifierValue=AutopayInstruction.accountId, PayerProductInstanceReference.ProductAgreementIdentification.IdentifierValue=AutopayInstruction.fundingAccount, Spp.mode=AutopayInstruction.mode, Spp.fixedAmount=AutopayInstruction.fixedAmount, Spp.status=AutopayInstruction.status, Date.DateTimeContent=AutopayInstruction.setUpOn")
{ setupAutopay; }

@parameter(path="PaymentOrderInitiation/{paymentorderinitiationid}/Update", method="PUT", tag="BIAN PaymentOrderInitiation")
@payload(request = "AutopayInstruction.accountId=path.paymentorderinitiationid, AutopayChange.effectiveOn=body.Date.DateTimeContent",
         response = "PayeeProductInstanceReference.ProductAgreementIdentification.IdentifierValue=AutopayInstruction.accountId, Date.DateTimeContent=AutopayChange.effectiveOn")
{ cancelAutopay; }

@parameter(path="PaymentOrderInitiation/{paymentorderinitiationid}/Retrieve", method="GET", tag="BIAN PaymentOrderInitiation")
@payload(request = "AutopaySelection.accountId=path.paymentorderinitiationid",
         response = "PayeeProductInstanceReference.ProductAgreementIdentification.IdentifierValue=AutopayInstruction.accountId, PayerProductInstanceReference.ProductAgreementIdentification.IdentifierValue=AutopayInstruction.fundingAccount, Date.DateTimeContent=AutopayInstruction.setUpOn, Spp.mode=AutopayInstruction.mode, Spp.fixedAmount=AutopayInstruction.fixedAmount, Spp.status=AutopayInstruction.status")
{ viewAutopayArrangement; }

@rejectionStatus(AUTOPAY_EXISTS="409", fallback="400") { }

// ---- BIAN behaviour slice I ----

@parameter(path="PaymentOrderInitiation/{paymentorderinitiationid}/OrderInitiation/{orderinitiationid}/Exchange", method="PUT", tag="BIAN PaymentOrderInitiation")
@payload(request = "AutopayInstruction.accountId=path.paymentorderinitiationid, AutopayOutcome.paymentId=path.orderinitiationid, AutopayOutcome.action=body.PaymentOrderProcedureInstanceStatus.StatusReason",
         response = "PaymentOrderProcedureInstanceReference.IdentifierValue=AutopayPayment.paymentId, PaymentOrderProcedureInstanceStatus.StatusReason=AutopayPayment.status")
{ recordAutopayOutcome; }

@parameter(path="PaymentOrderInitiation/{paymentorderinitiationid}/OrderInitiation/{orderinitiationid}/Retrieve", method="GET", tag="BIAN PaymentOrderInitiation")
@payload(request = "AutopayInstruction.accountId=path.paymentorderinitiationid, BillingAccount.accountId=path.paymentorderinitiationid, AutopayPreview.statementId=path.orderinitiationid",
         response = "PaymentOrderProcedureInstanceReference.IdentifierValue=AutopayPreview.statementId, PaymentOrderProcedureInstanceStatus.StatusReason=AutopayInstruction.status, OrderInitiationTaskResult.Task=AutopayRun.amount, Spp.amount=AutopayRun.amount, Spp.paymentId=AutopayRun.paymentId, Spp.alreadyRun=AutopayPreview.alreadyRun")
{ previewAutopayRun; }
