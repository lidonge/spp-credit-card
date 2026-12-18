domain cardgl;

// Own application for the functional tests of this domain; the full platform application
// (cardplatform) lists every domain once the P2 branches are merged.
application cardglapp {
    environment testing {
        deploy cardgl;
        deploy cardledger;
        deploy cardclearing;
        deploy carddispute;
        deploy cardbilling;
        deploy carddelinquency;
        deploy cardpayment;
        deploy cardproduct;
        deploy cardaccount;
        deploy cardauth;
        deploy cardstandin;
        deploy carddevice;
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

play NetworkSettlement by cardledger.NetworkSettlement {
    networkId = networkId;
    position = position;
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
    table GL_REVERSAL(GlReversal) {
        primarykey(GlReversal.originalEventId);
    }
    table GL_DAY_CLOSE(GlDayClose) {
        primarykey(GlDayClose.businessDay);
    }
    table GL_PERIOD_CLOSE(GlPeriodClose) {
        primarykey(GlPeriodClose.period);
    }
    table GL_PERIOD_AUDIT(GlPeriodAudit) {
        primarykey(GlPeriodAudit.period, GlPeriodAudit.entryNo);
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
        repository glJournals where (eventId == glReversal.originalEventId) using records findOriginalJournal;
        query trialLines using mybatis "mappers/cardgl.xml#currentTrialBalance" currentTrialLines;
        repository glPeriodAudits where (period == bookingDay.period) using records findPeriodAudit;
        query periodLines using mybatis "mappers/cardgl.xml#periodBalance" periodBalanceLines;
        query periodDays using mybatis "mappers/cardgl.xml#periodDays" countPeriodDays;
        query trialTotal using mybatis "mappers/cardgl.xml#trialTotal" trialBalanceTotal;
    }
}
