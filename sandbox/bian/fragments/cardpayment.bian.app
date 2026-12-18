@parameter(path="CreditCard/{creditcardid}/Repayment/{repaymentid}/Execute", method="PUT", tag="BIAN CreditCard")
@payload(request = "Payment.paymentId=path.repaymentid, Payment.accountId=path.creditcardid, BillingAccount.accountId=path.creditcardid, CardAgreement.accountId=path.creditcardid, BillingTerms.productCode=body.BillingInstanceReference.InvoiceType, CardBalance.accountId=path.creditcardid, CardLine.accountId=path.creditcardid, PaymentAccount.accountId=path.creditcardid, Payment.amount=body.RepaymentTransactionAmount.AmountValue, Payment.receivedOn=body.RepaymentTransactionValueDate.DateContent, Payment.clearingId=body.RepaymentTransactionPayerBankReference.PartyReference, PaymentClearing.clearingId=body.RepaymentTransactionPayerBankReference.PartyReference, Payment.channel=body.RepaymentTransaction.TransactionName.Name, PaymentRequest.nextBusinessOn=body.RepaymentTransaction.TransactionDate.TransactionDate.DateTimeContent",
         response = "RepaymentTransaction.TransactionIdentification.IdentifierValue=Payment.paymentId, RepaymentTransaction.TransactionName.Name=Payment.channel, RepaymentTransactionAmount.AmountValue=Payment.amount, RepaymentTransactionValueDate.DateContent=Payment.receivedOn, BillingInstanceReference.InvoiceIdentification.IdentifierValue=Payment.statementId")
{ applyPayment; }

@parameter(path="CreditCard/{creditcardid}/Repayment/{repaymentid}/Retrieve", method="GET", tag="BIAN CreditCard")
@payload(request = "Payment.paymentId=path.repaymentid, Payment.accountId=path.creditcardid",
         response = "RepaymentTransaction.TransactionIdentification.IdentifierValue=Payment.paymentId, RepaymentTransaction.TransactionName.Name=Payment.channel, RepaymentTransactionAmount.AmountValue=Payment.amount, RepaymentTransactionValueDate.DateContent=Payment.receivedOn, BillingInstanceReference.InvoiceIdentification.IdentifierValue=Payment.statementId")
{ viewPayment; }

@parameter(path="CreditCard/{creditcardid}/Repayment/{repaymentid}/Update", method="PUT", tag="BIAN CreditCard")
@payload(request = "Payment.paymentId=path.repaymentid, Payment.accountId=path.creditcardid, PaymentAccount.accountId=path.creditcardid, CardBalance.accountId=path.creditcardid, CardLine.accountId=path.creditcardid, BillingAccount.accountId=path.creditcardid, ReturnRequest.returnedOn=body.RepaymentTransactionValueDate.DateContent",
         response = "RepaymentTransaction.TransactionIdentification.IdentifierValue=Payment.paymentId, RepaymentTransactionAmount.AmountValue=Payment.amount, RepaymentTransactionValueDate.DateContent=Payment.returnedOn")
{ reversePayment; }

@parameter(path="CreditCard/{creditcardid}/CardPayment/{cardpaymentid}/Update", method="PUT", tag="BIAN CreditCard")
@payload(request = "PaymentAccount.accountId=path.creditcardid, CardBalance.accountId=path.creditcardid, PaymentClearing.clearingId=path.cardpaymentid, RefundRequest.reason=body.CardTransaction.CardTransactionCategory.Cardtransactioncategorytypevalues, RefundRequest.amount=body.CardTransaction.Amount.AmountValue, RefundRequest.requestedOn=body.CardTransaction.CardTransactionDateTime.DateTimeContent",
         response = "CardTransaction.Amount.AmountValue=RefundPlan.refund, CardTransaction.CardTransactionDateTime.DateTimeContent=RefundRequest.requestedOn")
{ refundCreditBalance; }

// ---- G1 aliases and collection routes (A-571) ----

@parameter(path="CreditCard/{creditcardid}/CardPayment/{cardpaymentid}/Retrieve", method="GET", tag="BIAN CreditCard")
@payload(request = "Payment.paymentId=path.cardpaymentid, Payment.accountId=path.creditcardid",
         response = "RepaymentTransaction.TransactionIdentification.IdentifierValue=Payment.paymentId, RepaymentTransaction.TransactionName.Name=Payment.channel, RepaymentTransactionAmount.AmountValue=Payment.amount, RepaymentTransactionValueDate.DateContent=Payment.receivedOn, BillingInstanceReference.InvoiceIdentification.IdentifierValue=Payment.statementId")
{ viewPayment; }

@parameter(path="CreditCard/{creditcardid}/CardPayment/{cardpaymentid}/Execute", method="PUT", tag="BIAN CreditCard")
@payload(request = "Payment.paymentId=path.cardpaymentid, Payment.accountId=path.creditcardid, BillingAccount.accountId=path.creditcardid, CardAgreement.accountId=path.creditcardid, BillingTerms.productCode=body.BillingInstanceReference.InvoiceType, CardBalance.accountId=path.creditcardid, CardLine.accountId=path.creditcardid, PaymentAccount.accountId=path.creditcardid, Payment.amount=body.RepaymentTransactionAmount.AmountValue, Payment.receivedOn=body.RepaymentTransactionValueDate.DateContent, Payment.clearingId=body.RepaymentTransactionPayerBankReference.PartyReference, PaymentClearing.clearingId=body.RepaymentTransactionPayerBankReference.PartyReference, Payment.channel=body.RepaymentTransaction.TransactionName.Name, PaymentRequest.nextBusinessOn=body.RepaymentTransaction.TransactionDate.TransactionDate.DateTimeContent",
         response = "RepaymentTransaction.TransactionIdentification.IdentifierValue=Payment.paymentId, RepaymentTransaction.TransactionName.Name=Payment.channel, RepaymentTransactionAmount.AmountValue=Payment.amount, RepaymentTransactionValueDate.DateContent=Payment.receivedOn, BillingInstanceReference.InvoiceIdentification.IdentifierValue=Payment.statementId")
{ applyPayment; }
