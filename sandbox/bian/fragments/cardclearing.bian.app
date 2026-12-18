@parameter(path="CardFinancialSettlement/Initiate", method="POST", tag="BIAN CardFinancialSettlement")
@payload(request = "SettlementRecord.networkId=body.NetworkReference.CardNetwork, SettlementRecord.settlementId=body.SppProfile.SettlementReference, SettlementRecord.fileId=body.SppProfile.FileReference, SettlementRecord.direction=body.SppProfile.Direction, SettlementRecord.amount=body.SppProfile.AmountMinorUnits, IssuerFunding.fundId=body.SppProfile.IssuerFundingReference",
         response = "NetworkReference.CardNetwork=SettlementRecord.networkId, SppProfile.SettlementReference=SettlementRecord.settlementId, SppProfile.FileReference=SettlementRecord.fileId, SppProfile.Direction=SettlementRecord.direction, SppProfile.AmountMinorUnits=SettlementRecord.amount")
{ settleWithNetwork; }

@parameter(path="CardFinancialSettlement/{cardfinancialsettlementid}/Update", method="PUT", tag="BIAN CardFinancialSettlement")
@payload(request = "RecoveryRecord.recoveryId=path.cardfinancialsettlementid, RecoveryRecord.networkId=body.NetworkReference.CardNetwork, RecoveryRecord.suspenseId=body.SppProfile.DisputeSuspenseReference, RecoveryRecord.kind=body.SppProfile.RecoveryKind, RecoveryRecord.amount=body.SppProfile.AmountMinorUnits",
         response = "NetworkReference.CardNetwork=RecoveryRecord.networkId, SppProfile.RecoveryReference=RecoveryRecord.recoveryId, SppProfile.RecoveryKind=RecoveryRecord.kind, SppProfile.AmountMinorUnits=RecoveryRecord.amount")
{ settleChargebackWithNetwork; }

@parameter(path="CardFinancialSettlement/{cardfinancialsettlementid}/Consolidation/{consolidationid}/Update", method="PUT", tag="BIAN CardFinancialSettlement")
@payload(request = "SweepRecord.fundId=path.cardfinancialsettlementid, SweepRecord.sweepId=path.consolidationid, SweepRecord.clearingId=body.SppProfile.PaymentClearingReference, SweepRecord.amount=body.CardTransactionAmount.AmountValue",
         response = "CardTransactionAmount.AmountValue=SweepRecord.amount, SppProfile.FundingReference=SweepRecord.fundId, SppProfile.SweepReference=SweepRecord.sweepId, SppProfile.PaymentClearingReference=SweepRecord.clearingId")
{ sweepPaymentClearing; }

@parameter(path="CardFinancialSettlement/{cardfinancialsettlementid}/Processing/{processingid}/Retrieve", method="GET", tag="BIAN CardFinancialSettlement")
@payload(request = "FileControl.networkId=path.cardfinancialsettlementid, FileControl.fileId=path.processingid, FileControl.expectedCount=query.expectedCount, FileControl.expectedPaid=query.expectedPaidMinorUnits, FileControl.expectedReceived=query.expectedReceivedMinorUnits",
         response = "ParticipantIssuerBankSettlementTerms.NetworkReference=FileControl.networkId, ParticipantIssuerBankSettlementTerms.FileReference=FileControl.fileId, ParticipantIssuerBankSettlementTerms.RecordCount=FileTotals.recordCount, ParticipantIssuerBankSettlementTerms.PaidMinorUnits=FileTotals.paidAmount, ParticipantIssuerBankSettlementTerms.ReceivedMinorUnits=FileTotals.receivedAmount")
{ verifySettlementFile; }

@parameter(path="CardFinancialSettlement/{cardfinancialsettlementid}/Payment/{paymentid}/Update", method="PUT", tag="BIAN CardFinancialSettlement")
@payload(request = "SweepRecord.fundId=path.cardfinancialsettlementid, SweepRecord.sweepId=path.paymentid, SweepRecord.lossId=body.SppProfile.LossBookReference, SweepRecord.amount=body.SppProfile.AmountMinorUnits",
         response = "ParticipantPaymentTransaction=SweepRecord.sweepId, SppProfile.FundingReference=SweepRecord.fundId, SppProfile.LossBookReference=SweepRecord.lossId, SppProfile.AmountMinorUnits=SweepRecord.amount")
{ sweepRecoveredCash; }

@parameter(path="CardFinancialSettlement/{cardfinancialsettlementid}/Control", method="PUT", tag="BIAN CardFinancialSettlement")
@payload(request = "NetworkClearing.networkId=path.cardfinancialsettlementid, SettlementControl.hold=body.SppProfile.Hold, SettlementControl.reason=body.SppProfile.HoldReason",
         response = "NetworkReference.CardNetwork=NetworkClearing.networkId, SppProfile.HoldActive=NetworkClearing.settlementHeld, SppProfile.HoldReason=NetworkClearing.holdReason")
{ controlNetworkSettlement; }

@parameter(path="CardFinancialSettlement/{cardfinancialsettlementid}/Retrieve", method="GET", tag="BIAN CardFinancialSettlement")
@payload(request = "SettlementSelection.settlementId=path.cardfinancialsettlementid",
         response = "NetworkReference.CardNetwork=SettlementRecord.networkId, SppProfile.SettlementReference=SettlementRecord.settlementId, SppProfile.FileReference=SettlementRecord.fileId, SppProfile.Direction=SettlementRecord.direction, SppProfile.AmountMinorUnits=SettlementRecord.amount")
{ viewNetworkSettlement; }

@parameter(path="CardFinancialSettlement/{cardfinancialsettlementid}/Payment/{paymentid}/Retrieve", method="GET", tag="BIAN CardFinancialSettlement")
@payload(request = "SweepRecord.fundId=path.cardfinancialsettlementid, SweepRecord.sweepId=path.paymentid",
         response = "ParticipantPaymentTransaction=SweepRecord.sweepId, SppProfile.FundingReference=SweepRecord.fundId, SppProfile.PaymentClearingReference=SweepRecord.clearingId, SppProfile.LossBookReference=SweepRecord.lossId, SppProfile.AmountMinorUnits=SweepRecord.amount")
{ viewSettlementSweep; }

// ---- G1 aliases and collection routes (A-571) ----

@parameter(path="CardFinancialSettlement/{cardfinancialsettlementid}/Instruction/{instructionid}/Retrieve", method="GET", tag="BIAN CardFinancialSettlement")
@payload(request = "SettlementSelection.settlementId=path.cardfinancialsettlementid, SettlementSelection.settlementId=path.instructionid",
         response = "NetworkReference.CardNetwork=SettlementRecord.networkId, SppProfile.SettlementReference=SettlementRecord.settlementId, SppProfile.FileReference=SettlementRecord.fileId, SppProfile.Direction=SettlementRecord.direction, SppProfile.AmountMinorUnits=SettlementRecord.amount")
{ viewNetworkSettlement; }

@parameter(path="CardFinancialSettlement/{cardfinancialsettlementid}/Consolidation/{consolidationid}/Retrieve", method="GET", tag="BIAN CardFinancialSettlement")
@payload(request = "NetworkClearing.networkId=path.cardfinancialsettlementid, NetworkClearing.networkId=path.consolidationid",
         response = "NetworkReference.CardNetwork=NetworkClearing.networkId, SppProfile.ClearedMinorUnits=NetworkClearing.cleared, SppProfile.SettledMinorUnits=NetworkClearing.settled, SppProfile.RecoveredMinorUnits=NetworkClearing.recovered")
{ reconcileNetwork; }
