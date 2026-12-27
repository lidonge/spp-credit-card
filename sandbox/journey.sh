#!/usr/bin/env bash
# Short customer journey over the public REST API (all data synthetic; amounts in minor units).
# open account -> issue + activate card -> annual fee -> authorise a purchase -> post it -> daily balances -> close the cycle (statement)
# Request bodies are grouped per participant (card, cardAccount, cardBalance, ...); only the fields you send are read.
# Usage: BASE=http://127.0.0.1:18181 ./journey.sh [n]   (n = 1, 2, 3 ... gives account An and card serial n, so the walk-through can be repeated)
set -euo pipefail
. "$(dirname "$0")/lib.sh"
D=2026-12-01; N="${1:-1}"; A="A$N"
call POST /card-accounts "{\"cardAccount\":{\"accountId\":\"$A\",\"customerId\":\"C1\",\"productCode\":\"GOLD\",\"groupId\":\"G1\",\"openedOn\":\"$D\",\"expiresOn\":\"2030-12-01\",\"creditLimit\":500000,\"cashLimit\":100000},\"issuerPool\":{\"poolId\":\"POOL\"}}"
call POST /card-accounts/$A/change-account-status '{"issuerPool":{"poolId":"POOL"},"statusChange":{"target":"ACTIVE"}}'
call POST /card-balances "{\"cardBalance\":{\"accountId\":\"$A\"},\"positionOpening\":{\"openedOn\":\"$D\"}}"
call POST /billing-accounts "{\"billingAccount\":{\"accountId\":\"$A\",\"productCode\":\"GOLD\",\"regimeCode\":\"US-REGZ\",\"initialLimit\":500000},\"billingTerms\":{\"productCode\":\"GOLD\"},\"bookOpening\":{\"openedOn\":\"$D\"}}"
call POST /payment-accounts "{\"paymentAccount\":{\"accountId\":\"$A\"},\"opening\":{\"openedOn\":\"$D\"}}"
call POST /cards "{\"card\":{\"accountId\":\"$A\",\"holderName\":\"TEST HOLDER\"},\"cardIssue\":{\"bin\":411111,\"cardSerial\":$N,\"issuedOn\":\"$D\"},\"cardAccount\":{\"accountId\":\"$A\",\"expiresOn\":\"2030-12-01\"}}"
PAN="$(printf %s "$LAST" | python3 -c "import json,sys; d=json.load(sys.stdin); print((d.get(\"card\") or d)[\"cardNumber\"])")"   # the platform generates the PAN from bin + serial
call POST /cards/$PAN/activate '{"activation":{"activatedOn":"2026-12-02"}}'
call POST /fee-charges "{\"billingAccount\":{\"accountId\":\"$A\"},\"billingTerms\":{\"productCode\":\"GOLD\"},\"regulatoryLimits\":{\"regimeCode\":\"US-REGZ\"},\"feeIncome\":{\"bookId\":\"FEE\"},\"feeRequest\":{\"feeType\":\"ANNUAL\",\"assessedOn\":\"2026-12-02\"}}"
call POST /pending-authorizations/AU$A/authorize "{\"pendingAuthorization\":{\"accountId\":\"$A\",\"cardNumber\":\"$PAN\",\"merchantCategory\":\"5411\",\"amount\":40000,\"cash\":false,\"authorizedOn\":\"2026-12-03\"},\"card\":{\"cardNumber\":\"$PAN\"},\"cardAccount\":{\"accountId\":\"$A\"},\"cardBalance\":{\"accountId\":\"$A\"},\"cardLine\":{},\"overLimitConsent\":{\"accountId\":\"$A\"}}"
case "$LAST" in *\"APPROVED\"*) ;; *) echo "authorisation not approved"; exit 1;; esac
capture_days() {
  for day in "$@"; do
    call POST /billing-accounts/$A/capture-daily-balance "{\"cardBalance\":{\"accountId\":\"$A\"},\"dailyCapture\":{\"asOf\":\"$day\"},\"dayCapture\":{\"accountId\":\"$A\",\"captureId\":\"$A-$day\",\"asOf\":\"$day\"}}"
  done
}
capture_days 2026-12-{01..03}
call POST /card-transactions/post-transaction "{\"cardTransaction\":{\"txnId\":\"T$A\",\"accountId\":\"$A\",\"cardNumber\":\"$PAN\",\"typeCode\":\"01\",\"categoryCode\":\"5411\",\"amount\":40000,\"postedOn\":\"2026-12-04\",\"authId\":\"AU$A\"},\"card\":{\"cardNumber\":\"$PAN\"},\"cardAccount\":{\"accountId\":\"$A\"},\"cardBalance\":{\"accountId\":\"$A\"},\"cardLine\":{\"accountId\":\"$A\"},\"billingAccount\":{\"accountId\":\"$A\"},\"billingTerms\":{\"productCode\":\"GOLD\"},\"cardAgreement\":{\"accountId\":\"$A\"},\"pendingAuthorization\":{\"authId\":\"AU$A\"},\"networkSettlement\":{\"networkId\":\"NET1\"},\"feeIncome\":{\"bookId\":\"FEE\"}}"
capture_days 2026-12-{04..31}
call POST /billing-accounts/$A/close-cycle "{\"billingTerms\":{\"productCode\":\"GOLD\"},\"cardAgreement\":{\"accountId\":\"$A\"},\"cardBalance\":{\"accountId\":\"$A\"},\"cardLine\":{\"accountId\":\"$A\"},\"interestIncome\":{\"bookId\":\"INT\"},\"cycleClose\":{\"statementOn\":\"2026-12-31\",\"purchases\":40000,\"cashAdvances\":0,\"balanceTransfers\":0,\"paymentsAndCredits\":0,\"promotionalCharges\":0,\"newYear\":false},\"statement\":{\"accountId\":\"$A\",\"statementId\":\"S$A\"}}"
call GET /cards/$PAN
call POST /card-accounts/$A '{}'
