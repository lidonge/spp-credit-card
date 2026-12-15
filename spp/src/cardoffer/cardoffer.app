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
}

scope {
    local(in requestContext, out responseContext) {
    }
}
