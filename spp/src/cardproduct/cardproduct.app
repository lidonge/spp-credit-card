domain cardproduct;

application cardplatform {
    environment develop {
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
        deploy party;
        deploy cardentitlement;
        deploy partyauthentication;
        deploy cardrating;
        deploy cardoffer;
        deploy cardeligibility;
        deploy cardfraudevaluation;
        deploy cardfrauddiagnosis;
        deploy cardfraudresolution;
        deploy cardsecured;
        deploy cardstandin;
        transactions {
            mode: LOCAL;
            resource: cardDb;
        }
    }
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
        deploy party;
        deploy cardentitlement;
        deploy partyauthentication;
        deploy cardrating;
        deploy cardoffer;
        deploy cardeligibility;
        deploy cardfraudevaluation;
        deploy cardfrauddiagnosis;
        deploy cardfraudresolution;
        deploy cardsecured;
        deploy cardstandin;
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

play CardLine by cardaccount.CardLine {
    accountId = accountId;
    used = used;
    protectedCredit = protectedCredit;
    held = held;
}

play CurrentTerms by cardbilling.BillingTerms {
    productCode = productCode;
    purchaseAprBp = purchaseAprBp;
    cashAprBp = cashAprBp;
    transferAprBp = transferAprBp;
    promoAprBp = promoAprBp;
    penaltyAprBp = penaltyAprBp;
    purchaseNoGrace = purchaseNoGrace;
    cashGrace = cashGrace;
    transferGrace = transferGrace;
    promoGrace = promoGrace;
    graceDays = graceDays;
    minInterest = minInterest;
    minPaymentFloor = minPaymentFloor;
    minPaymentPctBp = minPaymentPctBp;
    minPaymentPlusCharges = minPaymentPlusCharges;
    lateFeeFirst = lateFeeFirst;
    lateFeeRepeat = lateFeeRepeat;
    returnedFeeFirst = returnedFeeFirst;
    returnedFeeRepeat = returnedFeeRepeat;
    overLimitFee = overLimitFee;
    annualFee = annualFee;
    cashFeeBp = cashFeeBp;
    cashFeeMin = cashFeeMin;
    transferFeeBp = transferFeeBp;
    foreignFeeBp = foreignFeeBp;
}

tables entities {
    table PRODUCT_REVISION(ProductRevision) {
        primarykey(ProductRevision.productCode, ProductRevision.revisionNo);
    }
    table OPENING_DISCLOSURE(OpeningDisclosure) {
        primarykey(OpeningDisclosure.accountId);
    }
    table CARD_AGREEMENT(CardAgreement) {
        primarykey(CardAgreement.accountId);
    }
    table TERMS_CHANGE(TermsChange) {
        primarykey(TermsChange.accountId, TermsChange.revisionNo);
    }
    table CARD_PRODUCT(CardProduct) {
        primarykey(CardProduct.productCode);
    }
    table LISTING_REVISION_REQUEST(ListingRevisionRequest) {
        primarykey(ListingRevisionRequest.productCode);
    }
}

scope {
    local(in requestContext, out responseContext) {
        query productRevision using mybatis "mappers/cardproduct.xml#revision" readProductRevision;
        query productRevisions using mybatis "mappers/cardproduct.xml#revisionHistory" readProductRevisionHistory;
    }
}
