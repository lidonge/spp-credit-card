domain cardoffer;

header requestContext {
    unique String globalSerialNumber;
    String callerId;
}

header responseContext {
    String status(Default = "OK");
}

tables entities {
    table CARD_OFFER(CardOffer) {
        primarykey(CardOffer.offerId);
    }
    table OFFER_RESPONSE(OfferResponse) {
        primarykey(OfferResponse.offerId);
    }
    table OFFER_FULFILMENT(OfferFulfilment) {
        primarykey(OfferFulfilment.offerId);
    }
    table OFFER_REFERRAL(OfferReferral) {
        primarykey(OfferReferral.offerId);
    }
    table OFFER_DISCLOSURE_ACK(OfferDisclosureAck) {
        primarykey(OfferDisclosureAck.offerId, OfferDisclosureAck.disclosureRef);
    }
}

scope {
    local(in requestContext, out responseContext) {
    }
}
