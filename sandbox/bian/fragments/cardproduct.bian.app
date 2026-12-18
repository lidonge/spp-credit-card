@parameter(path="ProductDirectory/Register", method="POST", tag="BIAN ProductDirectory")
@payload(request = "CardProduct.productCode=body.Spp.productCode, CardProduct.name=body.Spp.name, CardProduct.purchaseAprBp=body.Spp.purchaseAprBp, CardProduct.cashAprBp=body.Spp.cashAprBp, CardProduct.transferAprBp=body.Spp.transferAprBp, CardProduct.promoAprBp=body.Spp.promoAprBp, CardProduct.penaltyAprBp=body.Spp.penaltyAprBp, CardProduct.graceDays=body.Spp.graceDays, CardProduct.cashGraceDays=body.Spp.cashGraceDays, CardProduct.transferGraceDays=body.Spp.transferGraceDays, CardProduct.promoGraceDays=body.Spp.promoGraceDays, CardProduct.annualFee=body.Spp.annualFee, CardProduct.defaultCreditLimit=body.Spp.defaultCreditLimit, ProductRegistration.effectiveFrom=body.DirectoryEntryDate.DateContent",
         response = "Spp.productCode=CardProduct.productCode, ProductVersion=CardProduct.latestRevisionNo, DirectoryEntryDate.DateContent=CardProduct.effectiveFrom")
{ registerCardProduct; }

@parameter(path="ProductDirectory/{productdirectoryid}/Retrieve", method="GET", tag="BIAN ProductDirectory")
@payload(request = "CardProduct.productCode=path.productdirectoryid, PricingRequest.segment=query.segment",
         response = "Spp.productCode=CardProduct.productCode, ProductVersion=CardProduct.latestRevisionNo, DirectoryEntryDate.DateContent=CardProduct.effectiveFrom, Spp.aprBp=PricingTerms.aprBp, Spp.graceDays=PricingTerms.graceDays, Spp.penaltyAprBp=PricingTerms.penaltyAprBp")
{ priceCardProduct; }

@parameter(path="ProductDesign/Create", method="POST", tag="BIAN ProductDesign")
@payload(request = "ProductRevision.productCode=body.Spp.productCode, ProductRevision.revisionNo=body.ProductandServiceSpecificationVersion, ProductRevision.billingTermsCode=body.Spp.billingTermsCode, ProductRevision.agreementResource=body.Spp.agreementResource, ProductRegistration.effectiveFrom=body.Spp.effectiveFrom",
         response = "ProductandServiceSpecificationVersion=ProductRevision.revisionNo, Spp.productCode=ProductRevision.productCode, Spp.billingTermsCode=ProductRevision.billingTermsCode, Spp.agreementResource=ProductRevision.agreementResource, Spp.effectiveFrom=ProductRevision.effectiveFrom")
{ publishProductRevision; }

@parameter(path="ProductDesign/{productdesignid}/Request", method="PUT", tag="BIAN ProductDesign")
@payload(request = "TermsChange.accountId=path.productdesignid, TermsChange.revisionNo=body.ProductandServiceSpecificationVersion, TermsChange.effectiveOn=body.Spp.effectiveOn, DisclosureDelivery.deliveredOn=body.Spp.deliveredOn, DisclosureDelivery.deliveryReference=body.Spp.deliveryReference",
         response = "ProductandServiceSpecificationVersion=TermsChange.revisionNo, Spp.accountId=TermsChange.accountId, Spp.effectiveOn=TermsChange.effectiveOn, Spp.changeStatus=TermsChange.changeStatus")
{ scheduleTermsChange; }

@parameter(path="ProductDesign/{productdesignid}/Execute", method="PUT", tag="BIAN ProductDesign")
@payload(request = "TermsChange.accountId=path.productdesignid, TermsChange.revisionNo=body.ProductandServiceSpecificationVersion, AgreementDate.asOf=body.Spp.asOf",
         response = "ProductandServiceSpecificationVersion=CardAgreement.revisionNo, Spp.accountId=CardAgreement.accountId, Spp.appliedOn=CardAgreement.appliedOn, Spp.changeStatus=TermsChange.changeStatus")
{ applyTermsChange; }

@parameter(path="SalesProductAgreement/Evaluate", method="POST", tag="BIAN SalesProductAgreement")
@payload(request = "OpeningDisclosure.accountId=body.ProductInstanceReference.ProductAgreementIdentification.IdentifierValue, OpeningDisclosure.productCode=body.BankingProductReference.ProductIdentification.ProductIdentification.IdentifierValue, OpeningDisclosure.revisionNo=body.ProductInstanceReference.AgreementVersion, DisclosureDelivery.deliveredOn=body.DocumentDirectoryEntryInstanceReference.DirectoryEntryDate.DateContent, DisclosureDelivery.deliveryReference=body.DocumentDirectoryEntryInstanceReference.DocumentDirectoryEntryIdentification",
         response = "ProductInstanceReference.ProductAgreementIdentification.IdentifierValue=OpeningDisclosure.accountId, BankingProductReference.ProductIdentification.ProductIdentification.IdentifierValue=OpeningDisclosure.productCode, ProductInstanceReference.AgreementVersion=OpeningDisclosure.revisionNo, DocumentDirectoryEntryInstanceReference.DirectoryEntryDate.DateContent=OpeningDisclosure.deliveredOn, DocumentDirectoryEntryInstanceReference.DocumentDirectoryEntryIdentification=OpeningDisclosure.deliveryReference")
{ offerOpeningDisclosure; }

@parameter(path="SalesProductAgreement/{salesproductagreementid}/Grant", method="PUT", tag="BIAN SalesProductAgreement")
@payload(request = "CardAgreement.accountId=path.salesproductagreementid, AgreementAcceptance.acceptedOn=body.CustomerAgreementReference.AgreementSignedDate.DateContent, AgreementAcceptance.acceptanceReference=body.Spp.acceptanceReference",
         response = "ProductInstanceReference.ProductAgreementIdentification.IdentifierValue=CardAgreement.accountId, CustomerAgreementReference.AgreementSignedDate.DateContent=CardAgreement.acceptedOn, ProductInstanceReference.AgreementVersion=CardAgreement.revisionNo, BankingProductReference.ProductIdentification.ProductIdentification.IdentifierValue=CardAgreement.productCode, Spp.acceptanceReference=CardAgreement.acceptanceReference")
{ recordCardAgreement; }

@parameter(path="SalesProductAgreement/{salesproductagreementid}/Retrieve", method="GET", tag="BIAN SalesProductAgreement")
@payload(request = "CardAgreement.accountId=path.salesproductagreementid",
         response = "ProductInstanceReference.ProductAgreementIdentification.IdentifierValue=CardAgreement.accountId, CustomerAgreementReference.AgreementSignedDate.DateContent=CardAgreement.acceptedOn, ProductInstanceReference.AgreementVersion=CardAgreement.revisionNo, BankingProductReference.ProductIdentification.ProductIdentification.IdentifierValue=CardAgreement.productCode, Spp.billingTermsCode=CardAgreement.billingTermsCode, Spp.agreementResource=ProductRevision.agreementResource")
{ viewCardAgreement; }

@parameter(path="SalesProductAgreement/{salesproductagreementid}/Control", method="PUT", tag="BIAN SalesProductAgreement")
@payload(request = "TermsChange.accountId=path.salesproductagreementid, TermsChange.revisionNo=body.ProductInstanceReference.AgreementVersion, AgreementDate.asOf=body.Spp.asOf",
         response = "ProductInstanceReference.ProductAgreementIdentification.IdentifierValue=TermsChange.accountId, ProductInstanceReference.AgreementVersion=TermsChange.revisionNo, Spp.respondedOn=TermsChange.respondedOn, Spp.changeStatus=TermsChange.changeStatus")
{ rejectTermsChange; }

@parameter(path="ProductDesign/{productdesignid}/Retrieve", method="GET", tag="BIAN ProductDesign")
@payload(request = "RevisionSelection.productCode=path.productdesignid, RevisionSelection.revisionNo=query.revisionNo",
         response = "ProductandServiceSpecificationVersion=ProductRevision.revisionNo, Spp.productCode=ProductRevision.productCode, Spp.billingTermsCode=ProductRevision.billingTermsCode, Spp.effectiveFrom=ProductRevision.effectiveFrom, Spp.agreementResource=ProductRevision.agreementResource")
{ viewProductRevision; }

@rejectionStatus(PRODUCT_EXISTS="409", LISTING_REQUEST_EXISTS="409", REVISION_EXISTS="409", DISCLOSURE_ALREADY_RECORDED="409", AGREEMENT_EXISTS="409", TERMS_CHANGE_EXISTS="409", fallback="400") { }

// ---- G1 aliases and collection routes (A-571) ----

@parameter(path="CustomerOffer/{customerofferid}/Disclosures/{disclosuresid}/Update", method="PUT", tag="BIAN CustomerOffer")
@payload(request = "OpeningDisclosure.accountId=path.customerofferid, OpeningDisclosure.productCode=body.BankingProductReference.ProductIdentification.ProductIdentification.IdentifierValue, OpeningDisclosure.revisionNo=body.ProductInstanceReference.AgreementVersion, DisclosureDelivery.deliveredOn=body.DocumentDirectoryEntryInstanceReference.DirectoryEntryDate.DateContent, DisclosureDelivery.deliveryReference=body.DocumentDirectoryEntryInstanceReference.DocumentDirectoryEntryIdentification, OpeningDisclosure.accountId=path.disclosuresid",
         response = "ProductInstanceReference.ProductAgreementIdentification.IdentifierValue=OpeningDisclosure.accountId, BankingProductReference.ProductIdentification.ProductIdentification.IdentifierValue=OpeningDisclosure.productCode, ProductInstanceReference.AgreementVersion=OpeningDisclosure.revisionNo, DocumentDirectoryEntryInstanceReference.DirectoryEntryDate.DateContent=OpeningDisclosure.deliveredOn, DocumentDirectoryEntryInstanceReference.DocumentDirectoryEntryIdentification=OpeningDisclosure.deliveryReference")
{ offerOpeningDisclosure; }

@parameter(path="CustomerOffer/{customerofferid}/Agreement/{agreementid}/Update", method="PUT", tag="BIAN CustomerOffer")
@payload(request = "CardAgreement.accountId=path.agreementid, AgreementAcceptance.acceptedOn=body.CustomerAgreementReference.AgreementSignedDate.DateContent, AgreementAcceptance.acceptanceReference=body.Spp.acceptanceReference, CardAgreement.accountId=path.customerofferid",
         response = "ProductInstanceReference.ProductAgreementIdentification.IdentifierValue=CardAgreement.accountId, CustomerAgreementReference.AgreementSignedDate.DateContent=CardAgreement.acceptedOn, ProductInstanceReference.AgreementVersion=CardAgreement.revisionNo, BankingProductReference.ProductIdentification.ProductIdentification.IdentifierValue=CardAgreement.productCode, Spp.acceptanceReference=CardAgreement.acceptanceReference")
{ recordCardAgreement; }

@parameter(path="CustomerOffer/{customerofferid}/Agreement/{agreementid}/Retrieve", method="GET", tag="BIAN CustomerOffer")
@payload(request = "CardAgreement.accountId=path.agreementid, CardAgreement.accountId=path.customerofferid",
         response = "ProductInstanceReference.ProductAgreementIdentification.IdentifierValue=CardAgreement.accountId, CustomerAgreementReference.AgreementSignedDate.DateContent=CardAgreement.acceptedOn, ProductInstanceReference.AgreementVersion=CardAgreement.revisionNo, BankingProductReference.ProductIdentification.ProductIdentification.IdentifierValue=CardAgreement.productCode, Spp.billingTermsCode=CardAgreement.billingTermsCode, Spp.agreementResource=ProductRevision.agreementResource")
{ viewCardAgreement; }

@parameter(path="ProductDirectory/{productdirectoryid}/Servicing/Register", method="POST", tag="BIAN ProductDirectory")
@payload(request = "CardProduct.productCode=path.productdirectoryid, CardProduct.name=body.Spp.name, CardProduct.purchaseAprBp=body.Spp.purchaseAprBp, CardProduct.cashAprBp=body.Spp.cashAprBp, CardProduct.transferAprBp=body.Spp.transferAprBp, CardProduct.promoAprBp=body.Spp.promoAprBp, CardProduct.penaltyAprBp=body.Spp.penaltyAprBp, CardProduct.graceDays=body.Spp.graceDays, CardProduct.cashGraceDays=body.Spp.cashGraceDays, CardProduct.transferGraceDays=body.Spp.transferGraceDays, CardProduct.promoGraceDays=body.Spp.promoGraceDays, CardProduct.annualFee=body.Spp.annualFee, CardProduct.defaultCreditLimit=body.Spp.defaultCreditLimit, ProductRegistration.effectiveFrom=body.DirectoryEntryDate.DateContent",
         response = "Spp.productCode=CardProduct.productCode, ProductVersion=CardProduct.latestRevisionNo, DirectoryEntryDate.DateContent=CardProduct.effectiveFrom")
{ registerCardProduct; }

@parameter(path="ProductDirectory/{productdirectoryid}/Servicing/{servicingid}/Retrieve", method="GET", tag="BIAN ProductDirectory")
@payload(request = "CardProduct.productCode=path.productdirectoryid, PricingRequest.segment=query.segment, CardProduct.productCode=path.servicingid",
         response = "Spp.productCode=CardProduct.productCode, ProductVersion=CardProduct.latestRevisionNo, DirectoryEntryDate.DateContent=CardProduct.effectiveFrom, Spp.aprBp=PricingTerms.aprBp, Spp.graceDays=PricingTerms.graceDays, Spp.penaltyAprBp=PricingTerms.penaltyAprBp")
{ priceCardProduct; }

@parameter(path="SalesProductAgreement/{salesproductagreementid}/Update", method="PUT", tag="BIAN SalesProductAgreement")
@payload(request = "TermsChange.accountId=path.salesproductagreementid, TermsChange.revisionNo=body.ProductandServiceSpecificationVersion, TermsChange.effectiveOn=body.Spp.effectiveOn, DisclosureDelivery.deliveredOn=body.Spp.deliveredOn, DisclosureDelivery.deliveryReference=body.Spp.deliveryReference",
         response = "ProductandServiceSpecificationVersion=TermsChange.revisionNo, Spp.accountId=TermsChange.accountId, Spp.effectiveOn=TermsChange.effectiveOn, Spp.changeStatus=TermsChange.changeStatus")
{ scheduleTermsChange; }

@parameter(path="SalesProductAgreement/{salesproductagreementid}/RegulatoryTerm/{regulatorytermid}/Retrieve", method="GET", tag="BIAN SalesProductAgreement")
@payload(request = "CardAgreement.accountId=path.salesproductagreementid, CardAgreement.accountId=path.regulatorytermid",
         response = "ProductInstanceReference.ProductAgreementIdentification.IdentifierValue=CardAgreement.accountId, CustomerAgreementReference.AgreementSignedDate.DateContent=CardAgreement.acceptedOn, ProductInstanceReference.AgreementVersion=CardAgreement.revisionNo, BankingProductReference.ProductIdentification.ProductIdentification.IdentifierValue=CardAgreement.productCode, Spp.billingTermsCode=CardAgreement.billingTermsCode, Spp.agreementResource=ProductRevision.agreementResource")
{ viewCardAgreement; }

// ---- BIAN behaviour slice I ----

@parameter(path="ProductDirectory/{productdirectoryid}/Update", method="PUT", tag="BIAN ProductDirectory")
@payload(request = "ListingChange.productCode=path.productdirectoryid, ListingChange.name=body.Spp.name, ListingChange.defaultCreditLimit=body.Spp.defaultCreditLimit",
         response = "Spp.productCode=CardProduct.productCode, Spp.name=CardProduct.name, Spp.defaultCreditLimit=CardProduct.defaultCreditLimit, ProductVersion=CardProduct.latestRevisionNo, DirectoryEntryDate.DateContent=CardProduct.effectiveFrom")
{ reviseProductListing; }

@parameter(path="ProductDirectory/{productdirectoryid}/Request", method="PUT", tag="BIAN ProductDirectory")
@payload(request = "ListingRevisionAsk.productCode=path.productdirectoryid, ListingRevisionAsk.reasonRef=body.Spp.reasonRef, ListingRevisionAsk.requestedOn=body.DirectoryEntryDate.DateContent",
         response = "Spp.productCode=ListingRevisionRequest.productCode, Spp.reasonRef=ListingRevisionRequest.reasonRef, DirectoryEntryDate.DateContent=ListingRevisionRequest.requestedOn")
{ requestListingRevision; }
