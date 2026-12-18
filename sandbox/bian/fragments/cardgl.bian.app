@parameter(path="FinancialAccounting/Initiate", method="POST", tag="BIAN FinancialAccounting")
@payload(request = "glAccount.glCode=body.Spp.glCode, glAccount.name=body.Spp.name, glAccount.kind=body.Spp.kind",
         response = "Spp.glCode=glAccount.glCode, Spp.name=glAccount.name, Spp.kind=glAccount.kind, Spp.balance=glAccount.balance")
{ openGlAccount; }

@parameter(path="FinancialAccounting/{financialaccountingid}/Update", method="PUT", tag="BIAN FinancialAccounting")
@payload(request = "PostingRule.eventType=path.financialaccountingid, RuleChange.debitCode=body.Spp.debitCode, RuleChange.creditCode=body.Spp.creditCode, RuleChange.description=body.ChartofAccountBookingRules.RuleSetDefinition, RuleChange.maintainedBy=body.Spp.maintainedBy",
         response = "ChartofAccountBookingRules.RuleSetIdentification.IdentifierValue=PostingRule.eventType, Spp.debitCode=PostingRule.debitCode, Spp.creditCode=PostingRule.creditCode, ChartofAccountBookingRules.RuleSetDefinition=PostingRule.description, Spp.maintainedBy=PostingRule.maintainedBy")
{ maintainPostingRule; }

@rejectionStatus(GL_ACCOUNT_EXISTS="409", fallback="400") { }

// ---- G1 aliases and collection routes (A-571) ----

@parameter(path="FinancialAccounting/{financialaccountingid}/LedgerPosting/{ledgerpostingid}/Capture", method="PUT", tag="BIAN FinancialAccounting")
@payload(request = "glJournal.eventType=path.financialaccountingid, glJournal.eventId=path.ledgerpostingid, glJournal.amount=body.Spp.amount, glJournal.sourceRef=body.Spp.sourceReference, BookingDay.businessDate=body.Spp.businessDate",
         response = "Spp.eventId=glJournal.eventId, Spp.eventType=glJournal.eventType, Spp.businessDay=glJournal.businessDay, Spp.debitCode=glJournal.debitCode, Spp.creditCode=glJournal.creditCode, Spp.amount=glJournal.amount, Spp.originalEventId=glJournal.originalEventId")
{ bookCardEvent; }

@parameter(path="FinancialAccounting/{financialaccountingid}/LedgerPosting/{ledgerpostingid}/Update", method="PUT", tag="BIAN FinancialAccounting")
@payload(request = "glJournal.eventType=path.financialaccountingid, glJournal.eventId=path.ledgerpostingid, GlReversal.originalEventId=body.Spp.originalEventId, BookingDay.businessDate=body.Spp.businessDate",
         response = "Spp.eventId=glJournal.eventId, Spp.eventType=glJournal.eventType, Spp.businessDay=glJournal.businessDay, Spp.debitCode=glJournal.debitCode, Spp.creditCode=glJournal.creditCode, Spp.amount=glJournal.amount, Spp.originalEventId=glJournal.originalEventId")
{ reverseCardEvent; }
