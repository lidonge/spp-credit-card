@parameter(path="CustomerOffer/Initiate", method="POST", tag="BIAN CustomerOffer")
@payload(request = "OfferProposal.offerId=body.CustomerOfferReference.CustomerOffer, OfferProposal.partyId=body.PartyReference.PartyIdentification.PartyIdentification.IdentifierValue, OfferProposal.productCode=body.ProductandServiceReference.ProductIdentification.ProductIdentification.IdentifierValue, OfferProposal.termsRef=body.ProductAgreementReference.ProductAgreementIdentification.IdentifierValue, OfferProposal.offeredOn=body.Spp.offeredOn, OfferProposal.expiresOn=body.Spp.expiresOn",
         response = "CustomerOfferReference.CustomerOffer=CardOffer.offerId, PartyReference.PartyIdentification.PartyIdentification.IdentifierValue=CardOffer.partyId, ProductandServiceReference.ProductIdentification.ProductIdentification.IdentifierValue=CardOffer.productCode, ProductAgreementReference.ProductAgreementIdentification.IdentifierValue=CardOffer.termsRef, Spp.offeredOn=CardOffer.offeredOn, Spp.expiresOn=CardOffer.expiresOn")
{ proposeCardOffer; }

@parameter(path="CustomerOffer/{customerofferid}/Retrieve", method="GET", tag="BIAN CustomerOffer")
@payload(request = "OfferSelection.offerId=path.customerofferid",
         response = "CustomerOfferReference.CustomerOffer=CardOffer.offerId, PartyReference.PartyIdentification.PartyIdentification.IdentifierValue=CardOffer.partyId, ProductandServiceReference.ProductIdentification.ProductIdentification.IdentifierValue=CardOffer.productCode, ProductAgreementReference.ProductAgreementIdentification.IdentifierValue=CardOffer.termsRef, Spp.offeredOn=CardOffer.offeredOn, Spp.expiresOn=CardOffer.expiresOn, CustomerOfferProcessingTaskResult=OfferResponse.decision, Spp.decidedOn=OfferResponse.decidedOn")
{ viewCardOffer; }

@parameter(path="CustomerOffer/{customerofferid}/Exchange", method="PUT", tag="BIAN CustomerOffer")
@payload(request = "OfferReply.offerId=path.customerofferid, OfferReply.decision=body.CustomerOfferProcessingTaskResult, OfferReply.decidedOn=body.Spp.decidedOn",
         response = "CustomerOfferReference.CustomerOffer=OfferResponse.offerId, CustomerOfferProcessingTaskResult=OfferResponse.decision, Spp.decidedOn=OfferResponse.decidedOn")
{ respondToCardOffer; }

@parameter(path="CustomerOffer/{customerofferid}/Control", method="PUT", tag="BIAN CustomerOffer")
@payload(request = "OfferTermination.offerId=path.customerofferid, OfferTermination.decidedOn=body.Spp.decidedOn",
         response = "CustomerOfferReference.CustomerOffer=OfferResponse.offerId, CustomerOfferProcessingTaskResult=OfferResponse.decision, Spp.decidedOn=OfferResponse.decidedOn")
{ terminateCardOffer; }

@parameter(path="CustomerOffer/{customerofferid}/Execute", method="PUT", tag="BIAN CustomerOffer")
@payload(request = "OfferFulfilmentRequest.offerId=path.customerofferid, OfferFulfilmentRequest.accountId=body.Spp.accountId, OfferFulfilmentRequest.fulfilledOn=body.Spp.fulfilledOn",
         response = "CustomerOfferReference.CustomerOffer=OfferFulfilment.offerId, Spp.accountId=OfferFulfilment.accountId, Spp.fulfilledOn=OfferFulfilment.fulfilledOn")
{ fulfilCardOffer; }

@parameter(path="CustomerOffer/{customerofferid}/Disclosures/{disclosuresid}/Exchange", method="PUT", tag="BIAN CustomerOffer")
@payload(request = "DisclosureAcknowledgment.offerId=path.customerofferid, DisclosureAcknowledgment.disclosureRef=path.disclosuresid, DisclosureAcknowledgment.acknowledgedOn=body.Spp.acknowledgedOn",
         response = "DocumentReference.DocumentIdentification.IdentifierValue=OfferDisclosureAck.disclosureRef, Spp.offerId=OfferDisclosureAck.offerId, Spp.acknowledgedOn=OfferDisclosureAck.acknowledgedOn")
{ acknowledgeOfferDisclosure; }

@parameter(path="CustomerOffer/{customerofferid}/Disclosures/{disclosuresid}/Retrieve", method="GET", tag="BIAN CustomerOffer")
@payload(request = "DisclosureSelection.offerId=path.customerofferid, DisclosureSelection.disclosureRef=path.disclosuresid",
         response = "DocumentReference.DocumentIdentification.IdentifierValue=OfferDisclosureAck.disclosureRef, Spp.offerId=OfferDisclosureAck.offerId, Spp.acknowledgedOn=OfferDisclosureAck.acknowledgedOn")
{ viewOfferDisclosure; }

@rejectionStatus(OFFER_EXISTS="409", ALREADY_DECIDED="409", REFERRAL_EXISTS="409", fallback="400") { }

// ---- G1 aliases and collection routes (A-571) ----

@parameter(path="CustomerOffer/{customerofferid}/Update", method="PUT", tag="BIAN CustomerOffer")
@payload(request = "OfferReply.offerId=path.customerofferid, OfferReply.decision=body.CustomerOfferProcessingTaskResult, OfferReply.decidedOn=body.Spp.decidedOn",
         response = "CustomerOfferReference.CustomerOffer=OfferResponse.offerId, CustomerOfferProcessingTaskResult=OfferResponse.decision, Spp.decidedOn=OfferResponse.decidedOn")
{ respondToCardOffer; }

// ---- BIAN behaviour slice I ----

@parameter(path="CustomerOffer/{customerofferid}/ProductInitialization/{productinitializationid}/Retrieve", method="GET", tag="BIAN CustomerOffer")
@payload(request = "OfferFulfilmentSelection.offerId=path.customerofferid, OfferFulfilmentSelection.accountId=path.productinitializationid",
         response = "ProductInstanceReference.ProductAgreementIdentification.IdentifierValue=OfferFulfilment.accountId, ProductInstanceReference.AgreementDate.DateTimeContent=OfferFulfilment.fulfilledOn, CustomerOfferReference.CustomerOffer=OfferFulfilment.offerId")
{ viewOfferFulfilment; }

@parameter(path="CustomerOffer/{customerofferid}/Request", method="PUT", tag="BIAN CustomerOffer")
@payload(request = "OfferReferralRequest.offerId=path.customerofferid, OfferReferralRequest.reasonRef=body.CustomerOfferProcessingTask.WorkstepDescription, OfferReferralRequest.requestedOn=body.CustomerOfferProcessingTask.WorkstepDateTime.DateTimeContent",
         response = "CustomerOfferReference.CustomerOffer=OfferReferral.offerId, CustomerOfferProcessingTask.WorkstepDescription=OfferReferral.reasonRef, CustomerOfferProcessingTask.WorkstepDateTime.DateTimeContent=OfferReferral.requestedOn")
{ requestOfferReferral; }
