@parameter(path="CardCollections/Initiate", method="POST", tag="BIAN CardCollections")
@payload(request = "DelinquencyState.accountId=body.ProductInstanceReference.ProductAgreementIdentification.IdentifierValue, AgencyAssignment.agencyId=body.ConfigurationOptions.ArrangementAction.EventSource, AgencyAssignment.placedOn=body.ConfigurationOptions.ArrangementStartDate.DateTimeContent",
         response = "ProductInstanceReference.ProductAgreementIdentification.IdentifierValue=AgencyPlacement.accountId, ConfigurationOptions.ArrangementAction.EventSource=AgencyPlacement.agencyId, ConfigurationOptions.ArrangementStartDate.DateTimeContent=AgencyPlacement.placedOn")
{ placeWithAgency; }

@parameter(path="CardCollections/{cardcollectionsid}/Update", method="PUT", tag="BIAN CardCollections")
@payload(request = "DelinquencyState.accountId=path.cardcollectionsid, ReageRun.asOf=body.ConfigurationOptions.ArrangementStartDate.DateTimeContent, ReageRun.settledInstallments=body.SppProfile.SettledInstallments",
         response = "ProductInstanceReference.ProductAgreementIdentification.IdentifierValue=DelinquencyState.accountId, ConfigurationOptions.ArrangementStartDate.DateTimeContent=DelinquencyState.reagedOn, CardAccountStatus.AccountStatus.StatusReason=DelinquencyState.stage")
{ reageAccount; }

@parameter(path="CardCollections/{cardcollectionsid}/Execute", method="PUT", tag="BIAN CardCollections")
@payload(request = "DelinquencyState.accountId=path.cardcollectionsid, ChargeOffRun.chargedOffOn=body.CardAccountStatus.AccountStatus.StatusDateTime.DateTimeContent, ChargeOffLoss.lossId=body.SppProfile.LossBookReference, IssuerPool.poolId=body.SppProfile.IssuerPoolReference",
         response = "ProductInstanceReference.ProductAgreementIdentification.IdentifierValue=ChargeOffRecord.accountId, CardAccountStatus.AccountStatus.StatusDateTime.DateTimeContent=ChargeOffRecord.chargedOffOn, CardAccountStatus.AccountStatus.StatusReason=DelinquencyState.stage, SppProfile.ChargedOffMinorUnits=ChargeOffRecord.total")
{ chargeOff; }

@parameter(path="CardCollections/{cardcollectionsid}/Payment/Initiate", method="POST", tag="BIAN CardCollections")
@payload(request = "DelinquencyState.accountId=path.cardcollectionsid, RecoveryRequest.amount=body.PaymentTransaction.PaymentTransactionAmount.AmountValue, RecoveryRequest.receivedOn=body.PaymentTransaction.PaymentTransactionDatetime.PaymentDate.DateTimeContent, ChargeOffLoss.lossId=body.SppProfile.LossBookReference",
         response = "PaymentTransaction.PaymentTransactionAmount.AmountValue=RecoveryEntry.amount, PaymentTransaction.PaymentTransactionDatetime.PaymentDate.DateTimeContent=RecoveryEntry.receivedOn, SppProfile.AccountReference=RecoveryEntry.accountId, SppProfile.RecoverySequence=RecoveryEntry.seqNo")
{ recoverAfterChargeOff; }

@parameter(path="DelinquentAccountHandling/{delinquentaccounthandlingid}/Update", method="PUT", tag="BIAN DelinquentAccountHandling")
@payload(request = "DelinquencyState.accountId=path.delinquentaccounthandlingid, PenaltyReviewRun.reviewedOn=body.Date.DateTimeContent, PenaltyReviewRun.evaluationReference=body.InterestTransactionReference.TransactionIdentification.IdentifierValue, PenaltyReviewRun.justified=body.SppProfile.PenaltyJustified",
         response = "ProductAccountNumber=DelinquencyState.accountId, Date.DateTimeContent=PenaltyReview.reviewedOn, InterestTransactionReference.TransactionIdentification.IdentifierValue=PenaltyReview.evaluationReference, SppProfile.PenaltyStatus=DelinquencyState.penaltyStatus, SppProfile.ReviewNumber=PenaltyReview.reviewNo")
{ reviewPenaltyApr; }

@parameter(path="DelinquentAccountHandling/{delinquentaccounthandlingid}/Payment/{paymentid}/Update", method="PUT", tag="BIAN DelinquentAccountHandling")
@payload(request = "DelinquencyState.accountId=path.delinquentaccounthandlingid, Payment.paymentId=path.paymentid, PlanReview.asOf=body.PaymentTransaction.TransactionDate.TransactionDate.DateTimeContent",
         response = "PaymentTransaction.PaymentTransactionIdentification.PaymentIdentification.IdentifierValue=PlanInstallment.paymentId, PaymentTransaction.PaymentTransactionAmount.AmountValue=PlanInstallment.amount, PaymentTransaction.PaymentTransactionDatetime.PaymentDate.DateTimeContent=PlanInstallment.receivedOn, PaymentTransaction.PaymentTransactionStatus.PaymentTransactionStatus.StatusReason=CollectionPlan.status")
{ recordPlanInstallment; }

@parameter(path="DelinquentAccountHandling/{delinquentaccounthandlingid}/Execute", method="PUT", tag="BIAN DelinquentAccountHandling")
@payload(request = "DelinquencyState.accountId=path.delinquentaccounthandlingid, PenaltyReviewRun.reviewedOn=body.Date.DateTimeContent",
         response = "ProductAccountNumber=DelinquencyState.accountId, Date.DateTimeContent=DelinquencyState.nextReviewOn, SppProfile.PenaltyReviewDue=PenaltyReviewRun.due")
{ planPenaltyReview; }

@parameter(path="DelinquentAccountHandling/{delinquentaccounthandlingid}/Payment/Initiate", method="POST", tag="BIAN DelinquentAccountHandling")
@payload(request = "DelinquencyState.accountId=path.delinquentaccounthandlingid, PlanTerms.agreedOn=body.PaymentTransaction.TransactionDate.TransactionDate.DateTimeContent, PlanTerms.firstDueOn=body.PaymentTransaction.PaymentTransactionDatetime.PaymentDate.DateTimeContent, PlanTerms.installmentAmount=body.PaymentTransaction.PaymentTransactionAmount.AmountValue, PlanTerms.installmentCount=body.SppProfile.InstallmentCount, PlanTerms.kind=body.SppProfile.PlanKind",
         response = "PaymentTransaction.PaymentTransactionAmount.AmountValue=CollectionPlan.installmentAmount, PaymentTransaction.PaymentTransactionDatetime.PaymentDate.DateTimeContent=CollectionPlan.nextDueOn, PaymentTransaction.PaymentTransactionStatus.PaymentTransactionStatus.StatusReason=CollectionPlan.status, SppProfile.AccountReference=CollectionPlan.accountId, SppProfile.InstallmentCount=CollectionPlan.installmentCount")
{ openCollectionPlan; }

@parameter(path="DelinquentAccountHandling/{delinquentaccounthandlingid}/Contact/{contactid}/Retrieve", method="GET", tag="BIAN DelinquentAccountHandling")
@payload(request = "ContactSelection.accountId=path.delinquentaccounthandlingid, ContactSelection.contactRef=path.contactid",
         response = "ContactDate.DateTimeContent=DelinquencyContact.deliveredOn, CorrespondenceInstanceReference.IdentifierValue=DelinquencyContact.deliveryReference, SppProfile.AccountReference=DelinquencyContact.accountId, SppProfile.OldestUnpaidDueOn=DelinquencyContact.oldestUnpaidDueOn, SppProfile.MilestoneDays=DelinquencyContact.milestoneDays, SppProfile.ContactKind=DelinquencyContact.contactKind")
{ viewDelinquencyContact; }

@parameter(path="DelinquentAccountHandling/{delinquentaccounthandlingid}/Payment/{paymentid}/Retrieve", method="GET", tag="BIAN DelinquentAccountHandling")
@payload(request = "InstallmentSelection.accountId=path.delinquentaccounthandlingid, InstallmentSelection.paymentId=path.paymentid",
         response = "PaymentTransaction.PaymentTransactionIdentification.PaymentIdentification.IdentifierValue=PlanInstallment.paymentId, PaymentTransaction.PaymentTransactionAmount.AmountValue=PlanInstallment.amount, PaymentTransaction.PaymentTransactionDatetime.PaymentDate.DateTimeContent=PlanInstallment.receivedOn, SppProfile.AccountReference=PlanInstallment.accountId, SppProfile.InstallmentDueOn=PlanInstallment.dueOn")
{ viewDelinquencyPayment; }

@parameter(path="CardCollections/{cardcollectionsid}/Payment/{paymentid}/Retrieve", method="GET", tag="BIAN CardCollections")
@payload(request = "RecoverySelection.accountId=path.cardcollectionsid, RecoverySelection.seqNo=path.paymentid",
         response = "PaymentTransaction.PaymentTransactionAmount.AmountValue=RecoveryEntry.amount, PaymentTransaction.PaymentTransactionDatetime.PaymentDate.DateTimeContent=RecoveryEntry.receivedOn, SppProfile.AccountReference=RecoveryEntry.accountId, SppProfile.RecoverySequence=RecoveryEntry.seqNo")
{ viewCollectionsPayment; }

@parameter(path="CardCollections/{cardcollectionsid}/Control", method="PUT", tag="BIAN CardCollections")
@payload(request = "DelinquencyState.accountId=path.cardcollectionsid, HoldInstruction.action=body.SppProfile.HoldAction, HoldInstruction.reason=body.SppProfile.HoldReason, HoldInstruction.decidedOn=body.SppProfile.DecidedOn, HoldInstruction.reference=body.SppProfile.DecisionReference",
         response = "ProductInstanceReference.ProductAgreementIdentification.IdentifierValue=CollectionsHold.accountId, SppProfile.HoldActive=CollectionsHold.active, SppProfile.HoldReason=CollectionsHold.reason, SppProfile.PlacedOn=CollectionsHold.placedOn, SppProfile.ReleasedOn=CollectionsHold.releasedOn, SppProfile.DecisionReference=CollectionsHold.reference")
{ controlCollections; }

@parameter(path="CardCollections/{cardcollectionsid}/Request", method="PUT", tag="BIAN CardCollections")
@payload(request = "DelinquencyState.accountId=path.cardcollectionsid, AgencyRecall.recalledOn=body.SppProfile.RecalledOn",
         response = "ProductInstanceReference.ProductAgreementIdentification.IdentifierValue=AgencyPlacement.accountId, SppProfile.AgencyReference=AgencyPlacement.agencyId, SppProfile.Recalled=AgencyPlacement.recalled, SppProfile.RecalledOn=AgencyPlacement.recalledOn")
{ recallFromAgency; }

@parameter(path="CardCollections/{cardcollectionsid}/PaymentTerms/{paymenttermsid}/Update", method="PUT", tag="BIAN CardCollections")
@payload(request = "CollectionPlan.accountId=path.paymenttermsid, CollectionPlan.accountId=path.cardcollectionsid, PlanAmendment.amendedOn=body.SppProfile.AmendedOn, PlanAmendment.installmentAmount=body.SppProfile.InstallmentMinorUnits, PlanAmendment.installmentCount=body.SppProfile.InstallmentCount, PlanAmendment.nextDueOn=body.SppProfile.NextDueOn",
         response = "SppProfile.AccountReference=CollectionPlan.accountId, SppProfile.PlanKind=CollectionPlan.kind, SppProfile.PlanStatus=CollectionPlan.status, SppProfile.InstallmentMinorUnits=CollectionPlan.installmentAmount, SppProfile.InstallmentCount=CollectionPlan.installmentCount, SppProfile.InstallmentsPaid=CollectionPlan.installmentsPaid, SppProfile.NextDueOn=CollectionPlan.nextDueOn")
{ amendCollectionPlan; }

@parameter(path="CardCollections/{cardcollectionsid}/PaymentTerms/{paymenttermsid}/Retrieve", method="GET", tag="BIAN CardCollections")
@payload(request = "CollectionPlan.accountId=path.paymenttermsid, CollectionPlan.accountId=path.cardcollectionsid",
         response = "SppProfile.AccountReference=CollectionPlan.accountId, SppProfile.PlanKind=CollectionPlan.kind, SppProfile.PlanStatus=CollectionPlan.status, SppProfile.InstallmentMinorUnits=CollectionPlan.installmentAmount, SppProfile.InstallmentCount=CollectionPlan.installmentCount, SppProfile.InstallmentsPaid=CollectionPlan.installmentsPaid, SppProfile.NextDueOn=CollectionPlan.nextDueOn")
{ viewCollectionPlan; }

@parameter(path="CardCollections/{cardcollectionsid}/Resolution/{resolutionid}/Retrieve", method="GET", tag="BIAN CardCollections")
@payload(request = "DelinquencyState.accountId=path.resolutionid, DelinquencyState.accountId=path.cardcollectionsid",
         response = "CardCollectionsResolutionDecision=DelinquencyState.stage, SppProfile.AccountReference=ChargeOffRecord.accountId, SppProfile.ChargedOffOn=ChargeOffRecord.chargedOffOn, SppProfile.ChargedOffMinorUnits=ChargeOffRecord.total, SppProfile.LossBookReference=ChargeOffRecord.lossId, SppProfile.RecoveredMinorUnits=DelinquencyState.recoveredTotal")
{ viewChargeOffResolution; }
