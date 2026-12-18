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
    table STAND_IN_BUDGET(StandInBudget) {
        primarykey(StandInBudget.budgetId);
    }
    table STAND_IN_DECISION(StandInDecision) {
        primarykey(StandInDecision.authId);
        index byDayOutcome(StandInDecision.businessDate, StandInDecision.outcome);
    }
}

scope {
    local {
        repository standInDecisionArray where (businessDate == standInRecoveryDay.businessDate
            and outcome == standInRecoveryDay.outcome) using records findApprovedForDay;
    }
}
