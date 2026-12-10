domain carddelinquency;

header requestContext {
    unique String globalSerialNumber;
    String callerId;
}

header responseContext {
    String status(Default = "OK");
}

bind writeOffBalance to cardbilling.writeOffBalance;
bind recordRecovery to cardbilling.recordRecovery;
bind refundLine to cardaccount.refundLine;
bind closeLine to cardaccount.closeLine;

tables entities {
    table DELINQUENCY_STATE(DelinquencyState) {
        primarykey(DelinquencyState.accountId);
    }
    table PENALTY_NOTICE(PenaltyNotice) {
        primarykey(PenaltyNotice.accountId, PenaltyNotice.noticeNo);
    }
    table STAGE_EVENT(StageEvent) {
        primarykey(StageEvent.accountId, StageEvent.seqNo);
    }
    table CHARGE_OFF_RECORD(ChargeOffRecord) {
        primarykey(ChargeOffRecord.accountId);
    }
    table RECOVERY_ENTRY(RecoveryEntry) {
        primarykey(RecoveryEntry.accountId, RecoveryEntry.seqNo);
    }
}

scope {
    local(in requestContext, out responseContext) {
    }
}
