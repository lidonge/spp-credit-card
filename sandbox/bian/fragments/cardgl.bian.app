@parameter(path="FinancialAccounting/Initiate", method="POST", tag="BIAN FinancialAccounting")
@payload(request = "glAccount.glCode=body.Spp.glCode, glAccount.name=body.Spp.name, glAccount.kind=body.Spp.kind",
         response = "Spp.glCode=glAccount.glCode, Spp.name=glAccount.name, Spp.kind=glAccount.kind, Spp.balance=glAccount.balance")
{ openGlAccount; }

@parameter(path="FinancialAccounting/{financialaccountingid}/Update", method="PUT", tag="BIAN FinancialAccounting")
@payload(request = "PostingRule.eventType=path.financialaccountingid, RuleChange.debitCode=body.Spp.debitCode, RuleChange.creditCode=body.Spp.creditCode, RuleChange.description=body.ChartofAccountBookingRules.RuleSetDefinition, RuleChange.maintainedBy=body.Spp.maintainedBy",
         response = "ChartofAccountBookingRules.RuleSetIdentification.IdentifierValue=PostingRule.eventType, Spp.debitCode=PostingRule.debitCode, Spp.creditCode=PostingRule.creditCode, ChartofAccountBookingRules.RuleSetDefinition=PostingRule.description, Spp.maintainedBy=PostingRule.maintainedBy")
{ maintainPostingRule; }

@rejectionStatus(GL_ACCOUNT_EXISTS="409", fallback="400") { }
