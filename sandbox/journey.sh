#!/usr/bin/env bash
# Short customer journey over the public REST API (all data synthetic; amounts in minor units).
# open account -> issue + activate card -> annual fee -> authorise a purchase -> post it -> close the cycle (statement)
# Usage: BASE=http://host:8091 ./journey.sh [n]   (n = 1, 2, 3 ... gives account An and card serial n, so the walk-through can be repeated)
set -euo pipefail
. "$(dirname "$0")/lib.sh"
D=2026-12-01; A="A${1:-1}"
call POST /card-accounts "{\"accountId\":\"$A\",\"customerId\":\"C1\",\"productCode\":\"GOLD\",\"groupId\":\"G1\",\"openedOn\":\"$D\",\"expiresOn\":\"2030-12-01\",\"creditLimit\":500000,\"cashLimit\":100000,\"poolId\":\"POOL\"}"
call POST /card-accounts/$A/change-account-status "{\"poolId\":\"POOL\",\"target\":\"ACTIVE\"}"
call POST /card-balances "{\"accountId\":\"$A\",\"positionOpeningOpenedOn\":\"$D\"}"
call POST /billing-accounts "{\"accountId\":\"$A\",\"productCode\":\"GOLD\",\"initialLimit\":500000,\"billingTermsProductCode\":\"GOLD\",\"openedOn\":\"$D\"}"
call POST /payment-accounts "{\"accountId\":\"$A\",\"openedOn\":\"$D\"}"
call POST /cards "{\"accountId\":\"$A\",\"cardAccountAccountId\":\"$A\",\"holderName\":\"TEST HOLDER\",\"bin\":411111,\"cardSerial\":${1:-1},\"issuedOn\":\"$D\"}"
PAN="$(printf %s "$LAST" | python3 -c 'import json,sys; print(json.load(sys.stdin)["cardNumber"])')"   # the platform generates the PAN from bin + serial
call POST /cards/$PAN/activate '{"activatedOn":"2026-12-02"}'
call POST /billing-accounts/$A/assess-fee "{\"productCode\":\"GOLD\",\"regimeCode\":\"US-REGZ\",\"bookId\":\"FEE\",\"feeType\":\"ANNUAL\",\"assessedOn\":\"2026-12-02\"}"
call POST /pending-authorizations/AU$A/authorize "{\"accountId\":\"$A\",\"cardNumber\":\"$PAN\",\"cardCardNumber\":\"$PAN\",\"cardAccountAccountId\":\"$A\",\"merchantCategory\":\"5411\",\"amount\":40000,\"cash\":false,\"authorizedOn\":\"2026-12-03\"}"
call POST /card-balances/$A/post-transaction "{\"txnId\":\"T$A\",\"cardTransactionAccountId\":\"$A\",\"cardNumber\":\"$PAN\",\"cardCardNumber\":\"$PAN\",\"cardAccountAccountId\":\"$A\",\"typeCode\":\"01\",\"categoryCode\":\"5411\",\"amount\":40000,\"postedOn\":\"2026-12-04\",\"authId\":\"AU$A\",\"pendingAuthorizationAuthId\":\"AU$A\",\"networkSettlementNetworkId\":\"NET1\"}"
for day in 2026-12-05 2026-12-06 2026-12-07; do
  call POST /billing-accounts/$A/capture-daily-balance "{\"captureId\":\"$A-$day\",\"dayCaptureAccountId\":\"$A\",\"asOf\":\"$day\",\"dailyCaptureAsOf\":\"$day\"}"
done
call POST /billing-accounts/$A/close-cycle "{\"productCode\":\"GOLD\",\"bookId\":\"INT\",\"statementId\":\"S$A\",\"cycleCloseStatementOn\":\"2026-12-31\",\"cycleClosePurchases\":40000,\"cycleCloseCashAdvances\":0,\"cycleCloseBalanceTransfers\":0,\"cycleClosePaymentsAndCredits\":0,\"newYear\":false}"
call GET /card-accounts/$A
