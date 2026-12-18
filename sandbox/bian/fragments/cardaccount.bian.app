@parameter(path="CreditCard/Initiate", method="POST", tag="BIAN CreditCard")
@payload(request = "CardAccount.accountId=body.ProductInstanceReference.ProductAgreementIdentification.IdentifierValue, CardAccount.customerId=body.CustomerReference.PartyReference, CardAccount.productCode=body.ProductInstanceReference.AgreementSubjectMatter, CardAccount.groupId=body.ProductInstanceReference.AgreementDescription, CardAccount.openedOn=body.ProductInstanceReference.AgreementSignedDate.DateContent, CardAccount.expiresOn=body.ProductInstanceReference.AgreementDate.DateTimeContent, CardAccount.creditLimit=body.ProductInstanceReference.CardAmount.AmountValue, CardAccount.cashLimit=body.CreditCardFacilityOptionSetting.PaymentAmountAndCurrency.PaymentAmountAndCurrency.AmountValue, IssuerPool.poolId=body.PartyReference.PartyReference",
         response = "ProductInstanceReference.ProductAgreementIdentification.IdentifierValue=CardAccount.accountId, CustomerReference.PartyReference=CardAccount.customerId, ProductInstanceReference.AgreementSubjectMatter=CardAccount.productCode, ProductInstanceReference.AgreementDescription=CardAccount.groupId, ProductInstanceReference.AgreementSignedDate.DateContent=CardAccount.openedOn, ProductInstanceReference.AgreementDate.DateTimeContent=CardAccount.expiresOn, ProductInstanceReference.CardAmount.AmountValue=CardAccount.creditLimit, CreditCardFacilityOptionSetting.PaymentAmountAndCurrency.PaymentAmountAndCurrency.AmountValue=CardAccount.cashLimit, Associations.AccountReference.AccountBalance.BalanceAmount.AmountValue=CardLine.available")
{ openCardAccount; }

@parameter(path="CreditCard/{creditcardid}/Retrieve", method="GET", tag="BIAN CreditCard")
@payload(request = "CardAccount.accountId=path.creditcardid",
         response = "ProductInstanceReference.ProductAgreementIdentification.IdentifierValue=CardAccount.accountId, CustomerReference.PartyReference=CardAccount.customerId, ProductInstanceReference.AgreementSubjectMatter=CardAccount.productCode, ProductInstanceReference.AgreementDescription=CardAccount.groupId, ProductInstanceReference.AgreementSignedDate.DateContent=CardAccount.openedOn, ProductInstanceReference.AgreementDate.DateTimeContent=CardAccount.expiresOn, ProductInstanceReference.CardAmount.AmountValue=CardAccount.creditLimit, CreditCardFacilityOptionSetting.PaymentAmountAndCurrency.PaymentAmountAndCurrency.AmountValue=CardAccount.cashLimit, Associations.AccountReference.AccountBalance.BalanceAmount.AmountValue=CardLine.available")
{ viewCardAccount; }

@parameter(path="CreditCard/{creditcardid}/Control", method="PUT", tag="BIAN CreditCard")
@payload(request = "CardAccount.accountId=path.creditcardid, StatusChange.target=body.CreditCardFacilityOptionDefinition, IssuerPool.poolId=body.PartyReference.PartyReference",
         response = "ProductInstanceReference.ProductAgreementIdentification.IdentifierValue=CardAccount.accountId, CreditCardFacilityOptionDefinition=CardAccount.status, PartyReference.PartyReference=IssuerPool.poolId")
{ changeAccountStatus; }

@parameter(path="CreditCard/{creditcardid}/CreditPlan/{creditplanid}/Update", method="PUT", tag="BIAN CreditCard")
@payload(request = "CardAccount.accountId=path.creditcardid, CardLine.accountId=path.creditplanid, LimitChange.newCreditLimit=body.CreditPlanAccountReference.AccountBalance.BalanceAmount.AmountValue, LimitChange.newCashLimit=body.CreditPlanAccountReference.AccountDescription, LimitChange.effectiveOn=body.CreditPlanTerms.ArrangementStartDate.DateTimeContent, IssuerPool.poolId=body.CreditPlanTerms.ArrangementIdentification.IdentifierValue",
         response = "CreditPlanAccountReference.AccountIdentification.AccountIdentification.IdentifierValue=CardAccount.accountId, CreditPlanAccountReference.AccountBalance.BalanceAmount.AmountValue=CardAccount.creditLimit, CreditPlanAccountReference.AccountDescription=CardAccount.cashLimit, CreditPlanTerms.ArrangementIdentification.IdentifierValue=IssuerPool.poolId")
{ changeCreditLimit; }

@parameter(path="Correspondence/{correspondenceid}/Outbound/{outboundid}/Update", method="PUT", tag="BIAN Correspondence")
@payload(request = "CreditLimitNotice.accountId=path.correspondenceid, CreditLimitNotice.reductionOn=path.outboundid, CreditLimitNotice.reducedCreditLimit=body.Spp.reducedCreditLimit, CreditLimitNotice.deliveryReference=body.Spp.deliveryReference, LimitNoticeDelivery.deliveredOn=body.Date.DateTimeContent",
         response = "Spp.accountId=CreditLimitNotice.accountId, Spp.reductionOn=CreditLimitNotice.reductionOn, Spp.reducedCreditLimit=CreditLimitNotice.reducedCreditLimit, Spp.deliveryReference=CreditLimitNotice.deliveryReference, Spp.chargeAllowedFrom=CreditLimitNotice.chargeAllowedFrom, Date.DateTimeContent=CreditLimitNotice.deliveredOn")
{ recordCreditLimitNotice; }

@parameter(path="CreditCard/{creditcardid}/Update", method="PUT", tag="BIAN CreditCard")
@payload(request = "CardAccount.accountId=path.creditcardid, AccountExpiryCorrection.expiresOn=body.ProductInstanceReference.AgreementDate.DateTimeContent",
         response = "ProductInstanceReference.ProductAgreementIdentification.IdentifierValue=CardAccount.accountId, ProductInstanceReference.AgreementDate.DateTimeContent=CardAccount.expiresOn")
{ correctAccountExpiry; }

@rejectionStatus(ACCOUNT_EXISTS="409", ACCOUNT_CLOSED="409", STATUS_CHANGE_NOT_ALLOWED="409", LIMIT_UNCHANGED="409", LIMIT_NOTICE_EXISTS="409", fallback="400") { }

// ---- G1 aliases and collection routes (A-571) ----

@parameter(path="CreditCard/{creditcardid}/CreditPlan/{creditplanid}/Retrieve", method="GET", tag="BIAN CreditCard")
@payload(request = "CardAccount.accountId=path.creditcardid, CardAccount.accountId=path.creditplanid",
         response = "ProductInstanceReference.ProductAgreementIdentification.IdentifierValue=CardAccount.accountId, CustomerReference.PartyReference=CardAccount.customerId, ProductInstanceReference.AgreementSubjectMatter=CardAccount.productCode, ProductInstanceReference.AgreementDescription=CardAccount.groupId, ProductInstanceReference.AgreementSignedDate.DateContent=CardAccount.openedOn, ProductInstanceReference.AgreementDate.DateTimeContent=CardAccount.expiresOn, ProductInstanceReference.CardAmount.AmountValue=CardAccount.creditLimit, CreditCardFacilityOptionSetting.PaymentAmountAndCurrency.PaymentAmountAndCurrency.AmountValue=CardAccount.cashLimit, Associations.AccountReference.AccountBalance.BalanceAmount.AmountValue=CardLine.available")
{ viewCardAccount; }

@parameter(path="CustomerOffer/{customerofferid}/ProductInitialization/{productinitializationid}/Update", method="PUT", tag="BIAN CustomerOffer")
@payload(request = "CardAccount.accountId=path.productinitializationid, CardAccount.customerId=body.CustomerReference.PartyReference, CardAccount.productCode=body.ProductInstanceReference.AgreementSubjectMatter, CardAccount.groupId=body.ProductInstanceReference.AgreementDescription, CardAccount.openedOn=body.ProductInstanceReference.AgreementSignedDate.DateContent, CardAccount.expiresOn=body.ProductInstanceReference.AgreementDate.DateTimeContent, CardAccount.creditLimit=body.ProductInstanceReference.CardAmount.AmountValue, CardAccount.cashLimit=body.CreditCardFacilityOptionSetting.PaymentAmountAndCurrency.PaymentAmountAndCurrency.AmountValue, IssuerPool.poolId=body.PartyReference.PartyReference, CardAccount.accountId=path.customerofferid",
         response = "ProductInstanceReference.ProductAgreementIdentification.IdentifierValue=CardAccount.accountId, CustomerReference.PartyReference=CardAccount.customerId, ProductInstanceReference.AgreementSubjectMatter=CardAccount.productCode, ProductInstanceReference.AgreementDescription=CardAccount.groupId, ProductInstanceReference.AgreementSignedDate.DateContent=CardAccount.openedOn, ProductInstanceReference.AgreementDate.DateTimeContent=CardAccount.expiresOn, ProductInstanceReference.CardAmount.AmountValue=CardAccount.creditLimit, CreditCardFacilityOptionSetting.PaymentAmountAndCurrency.PaymentAmountAndCurrency.AmountValue=CardAccount.cashLimit, Associations.AccountReference.AccountBalance.BalanceAmount.AmountValue=CardLine.available")
{ openCardAccount; }
