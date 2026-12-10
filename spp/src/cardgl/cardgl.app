domain cardgl;

// Own application for the functional tests of this domain; the full platform application
// (cardplatform) lists every domain once the P2 branches are merged.
application cardglapp {
    environment testing {
        deploy cardgl;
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
    table GL_ACCOUNT(GlAccount) {
        primarykey(GlAccount.glCode);
    }
    table POSTING_RULE(PostingRule) {
        primarykey(PostingRule.eventType);
    }
    table GL_JOURNAL(GlJournal) {
        primarykey(GlJournal.eventId);
        index byDay(GlJournal.businessDay);
    }
    table GL_DAY_CLOSE(GlDayClose) {
        primarykey(GlDayClose.businessDay);
    }
    table GL_DAILY_BALANCE(GlDailyBalance) {
        primarykey(GlDailyBalance.businessDay, GlDailyBalance.glCode);
    }
}

scope {
    local(in requestContext, out responseContext) {
        repository glAccounts using records findAllGlAccounts;
        query glDailyBalances using mybatis "mappers/cardgl.xml#daySummary" summarizeDay;
        query trialLines using mybatis "mappers/cardgl.xml#trialBalance" trialBalanceLines;
        query trialTotal using mybatis "mappers/cardgl.xml#trialTotal" trialBalanceTotal;
    }
}
