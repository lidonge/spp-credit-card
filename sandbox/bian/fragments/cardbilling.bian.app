@parameter(path="CreditCard/{creditcardid}/CreditPlan/Initiate", method="POST", tag="BIAN CreditCard")
@payload(request = "BillingAccount.accountId=path.creditcardid, BillingAccount.productCode=body.CreditPlanType, BillingTerms.productCode=body.CreditPlanType, BillingAccount.regimeCode=body.CreditPlanTerms.ArrangementSubjectMatter.Subject, BillingAccount.initialLimit=body.CreditPlanAccountReference.AccountBalance.BalanceAmount.AmountValue, BookOpening.openedOn=body.CreditPlanTerms.ArrangementStartDate.DateTimeContent",
         response = "CreditPlanType=BillingAccount.productCode, CreditPlanAccountReference.AccountIdentification.AccountIdentification.IdentifierValue=BillingAccount.accountId, CreditPlanAccountReference.AccountBalance.BalanceAmount.AmountValue=BillingAccount.initialLimit, CreditPlanTerms.ArrangementSubjectMatter.Subject=BillingAccount.regimeCode, CreditPlanTerms.ArrangementStartDate.DateTimeContent=BillingAccount.openedOn")
{ openBillingAccount; }

@parameter(path="CreditCard/{creditcardid}/Billing/{billingid}/Update", method="PUT", tag="BIAN CreditCard")
@payload(request = "BillingAccount.accountId=path.creditcardid, CardBalance.accountId=path.creditcardid, CardLine.accountId=path.creditcardid, PaymentAccount.accountId=path.creditcardid, Statement.statementId=path.billingid, Statement.accountId=path.creditcardid, CardAgreement.accountId=path.creditcardid, BillingTerms.productCode=body.BillingParameters.PaymentDescription, RegulatoryLimits.regimeCode=body.BillingParameters.PaymentSchedule.ScheduleType, FeeIncome.bookId=body.BillingParameters.PaymentCardArrangementIdentifier.IdentifierValue, DueDateRun.processedOn=body.BillingParameters.PaymentDate.PaymentDate.DateTimeContent",
         response = "BillingTransaction.InvoiceIdentification.IdentifierValue=Statement.statementId, BillingTransaction.InvoiceDueDate.DateTimeContent=Statement.dueOn, BillingTransaction.TotalNetAmount.AmountValue=Statement.newBalance, BillingTransaction.RemittedAmount.AmountValue=Statement.minimumDue, BillingParameters.PaymentDate.PaymentDate.DateTimeContent=DueDateRun.processedOn")
{ settleDueDate; }

@parameter(path="CreditCard/{creditcardid}/Charge/{chargeid}/Execute", method="PUT", tag="BIAN CreditCard")
@payload(request = "BillingAccount.accountId=path.creditcardid, CardBalance.accountId=path.creditcardid, CardLine.accountId=path.creditcardid, CardAccount.accountId=path.creditcardid, CardAgreement.accountId=path.creditcardid, BillingTerms.productCode=body.FeeCreditAccount.AccountPurpose, RegulatoryLimits.regimeCode=body.FeeDebitAccount.AccountPurpose, FeeRequest.feeType=path.chargeid, FeeIncome.bookId=body.FeeCreditAccount.LogIdentification.IdentifierValue, FeeRequest.minimumDue=body.AccrualFeeAmount.AmountValue, FeeRequest.baseAmount=body.FeeApplicationAmount.AmountValue, FeeRequest.assessedOn=body.FeeApplicationDate.DateTimeContent",
         response = "FeeAmount.AmountValue=FeeRequest.feeAmount, FeeApplicationAmount.AmountValue=FeeRequest.baseAmount, FeeApplicationDate.DateTimeContent=FeeRequest.assessedOn, FeeCreditAccount.LogIdentification.IdentifierValue=FeeIncome.bookId")
{ assessFee; }

// RetrieveBilling remains 501: retrieveStatement has a StatementLine[] participant (G5).
@parameter(path="CreditCard/{creditcardid}/Interest/{interestid}/Retrieve", method="GET", tag="BIAN CreditCard")
@payload(request = "StatementSelection.accountId=path.creditcardid, StatementSelection.statementId=path.interestid",
         response = "InterestTransaction.TransactionIdentification.IdentifierValue=CycleInterestDetail.statementId, InterestCalculationDate.DateTimeContent=CycleInterestDetail.statementOn, InterestAmount.AmountValue=CycleInterestDetail.interestTotal, SppProfile.CycleNumber=CycleInterestDetail.cycleNo, SppProfile.DaysInCycle=CycleInterestDetail.daysInCycle, SppProfile.MinimumInterestTopUpMinorUnits=CycleInterestDetail.interestTopUp, SppProfile.PenaltyApplied=CycleInterestDetail.penaltyApplied, SppProfile.PurchaseInterestMinorUnits=CycleInterestDetail.interestPurchase, SppProfile.CashInterestMinorUnits=CycleInterestDetail.interestCash, SppProfile.TransferInterestMinorUnits=CycleInterestDetail.interestTransfer, SppProfile.PromotionalInterestMinorUnits=CycleInterestDetail.interestPromo")
{ retrieveCycleInterest; }

// ---- G1 aliases and collection routes (A-571) ----

@parameter(path="CreditCard/{creditcardid}/Billing/{billingid}/Execute", method="PUT", tag="BIAN CreditCard")
@payload(request = "BillingAccount.accountId=path.creditcardid, Statement.statementId=path.billingid, Statement.accountId=path.creditcardid, InterestIncome.bookId=body.BillingParameters.PaymentCardArrangementIdentifier.IdentifierValue, BillingTerms.productCode=body.BillingParameters.PaymentDescription, CycleClose.statementOn=body.BillingParameters.PaymentDate.PaymentDate.DateTimeContent, CycleClose.purchases=body.BillingTransaction.TotalCharge.AmountValue",
         response = "BillingTransaction.InvoiceIdentification.IdentifierValue=Statement.statementId, BillingTransaction.InvoiceDueDate.DateTimeContent=Statement.dueOn, BillingTransaction.InvoiceIssueDate.DateTimeContent=Statement.statementOn, BillingTransaction.InvoiceAmount.AmountValue=Statement.previousBalance, BillingTransaction.TotalCharge.AmountValue=Statement.purchases, BillingTransaction.TotalNetAmount.AmountValue=Statement.newBalance, BillingTransaction.RemittedAmount.AmountValue=Statement.minimumDue")
{ closeCycle; }

@parameter(path="CreditCard/{creditcardid}/Billing/{billingid}/Retrieve", method="GET", tag="BIAN CreditCard")
@payload(request = "StatementSelection.accountId=path.creditcardid, StatementSelection.statementId=path.billingid",
         response = "BillingTransaction.InvoiceIdentification.IdentifierValue=Statement.statementId, BillingTransaction.InvoiceDueDate.DateTimeContent=Statement.dueOn, BillingTransaction.InvoiceIssueDate.DateTimeContent=Statement.statementOn, BillingTransaction.InvoiceAmount.AmountValue=Statement.previousBalance, BillingTransaction.TotalCharge.AmountValue=Statement.purchases, BillingTransaction.TotalNetAmount.AmountValue=Statement.newBalance, BillingTransaction.RemittedAmount.AmountValue=Statement.minimumDue")
{ retrieveStatement; }

// ---- BIAN behaviour slice I ----

@parameter(path="CreditCard/{creditcardid}/Charge/{chargeid}/Update", method="PUT", tag="BIAN CreditCard")
@payload(request = "FeeWaiverRequest.accountId=path.creditcardid, FeeWaiverRequest.waiverId=path.chargeid, FeeWaiverRequest.amount=body.FeeAmount.AmountValue, FeeWaiverRequest.reasonRef=body.Spp.reasonRef, FeeWaiverRequest.waivedOn=body.FeeApplicationDate.DateTimeContent, FeeIncome.bookId=body.FeeCreditAccount.LogIdentification.IdentifierValue",
         response = "FeeAmount.AmountValue=FeeWaiver.amount, FeeApplicationDate.DateTimeContent=FeeWaiver.waivedOn, FeeCreditAccount.LogIdentification.IdentifierValue=FeeIncome.bookId, Spp.waiverId=FeeWaiver.waiverId, Spp.reasonRef=FeeWaiver.reasonRef")
{ waiveFee; }

@rejectionStatus(WAIVER_EXISTS="409", fallback="400") { }
