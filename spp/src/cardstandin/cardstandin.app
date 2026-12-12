domain cardstandin;

application cardstandinapp {
    environment testing {
        deploy cardstandin;
        transactions {
            mode: LOCAL;
            resource: cardDb;
        }
    }
}

tables entities {
    table STAND_IN_ALLOWANCE(StandInAllowance) {
        primarykey(StandInAllowance.accountId, StandInAllowance.businessDate);
    }
    table STAND_IN_DECISION(StandInDecision) {
        primarykey(StandInDecision.authId);
    }
}

scope {
    local {
    }
}
