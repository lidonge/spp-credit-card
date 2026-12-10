domain cardproduct;

application cardplatform {
    environment testing {
        deploy cardproduct;
        deploy cardaccount;
        deploy carddevice;
        deploy cardauth;
        deploy cardledger;
        deploy cardbilling;
        deploy cardpayment;
        deploy cardgl;
        deploy cardclearing;
        deploy carddispute;
        deploy carddelinquency;
        deploy cardrewards;
        deploy cardautopay;
        transactions {
            mode: LOCAL;
            resource: cardDb;
        }
    }
}

header requestContext {
    unique String globalSerialNumber;
    String callerId;
}

header responseContext {
    String status(Default = "OK");
}

tables entities {
    table CARD_PRODUCT(CardProduct) {
        primarykey(CardProduct.productCode);
    }
}

scope {
    local(in requestContext, out responseContext) {
    }
}
