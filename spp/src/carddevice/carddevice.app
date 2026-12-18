domain carddevice;

header requestContext {
    unique String globalSerialNumber;
    String callerId;
}

header responseContext {
    String status(Default = "OK");
}

tables entities {
    table CARD_DEVICE(Card) {
        primarykey(Card.cardNumber);
        index byAccount(Card.accountId);
    }
    table CARD_DELIVERY(CardDelivery) {
        primarykey(CardDelivery.cardNumber);
    }
}

scope {
    local(in requestContext, out responseContext) {
        repository cardArray where (accountId == card.accountId) using records findCardsOfAccount;
    }
}

play OldCard by carddevice.Card { cardNumber = cardNumber; accountId = accountId; sequence = sequence; status = status; }
