domain cardrating;

tables entities {
    table CUSTOMER_CREDIT_RATING(CustomerCreditRating) {
        primarykey(CustomerCreditRating.assessmentRef);
    }
}

blank CreditRatingInput.assessmentRef { read: null, "", spaces; write: ""; }
blank CreditRatingInput.partyId { read: null, "", spaces; write: ""; }

scope {
    local {
    }
}
