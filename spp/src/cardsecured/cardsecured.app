domain cardsecured;

application cardsecuredapp {
    environment testing {
        deploy cardproduct;
        deploy cardaccount;
        deploy carddevice;
        deploy cardauth;
        deploy cardledger;
        deploy cardstandin;
        deploy cardclearing;
        deploy carddispute;
        deploy cardbilling;
        deploy carddelinquency;
        deploy cardpayment;
        deploy cardsecured;
        transactions {
            mode: LOCAL;
            resource: cardDb;
        }
    }
}

play CardBalance by cardledger.CardBalance {
    accountId = accountId;
    interest = interest;
}

play CardLine by cardaccount.CardLine {
    accountId = accountId;
    available = available;
    used = used;
}

play InterestIncome by cardbilling.InterestIncome {
    bookId = bookId;
    total = total;
}

tables entities {
    table OVERDRAFT_CHARGE(OverdraftCharge) {
        primarykey(OverdraftCharge.accountId, OverdraftCharge.through);
    }
}

scope {
    local {
    }
}
