#!/usr/bin/env bash
# Demo records for the "Fill with AI" button, so that filled request bodies for follow-up operations (authorise, post,
# reverse, pay, dispute, close cycle, activate, report lost ...) point at records that exist. Writes fill-fixtures.json
# (ids by field name) next to openapi.json. Synthetic data only.
#   DEMO1  active account with an active card, a posted purchase (TDEMO1) and billing / payment accounts
#   DEMO2  account opened but not activated (for: change status, open ledger position / billing / payment account)
#   card 901 issued but not activated (activate), card 902 active spare (report lost / replace)
#   TDEMO2 disputed (DDEMO1), TDEMO3 purchase to reverse, TDEMO4 purchase to dispute, AUDEMO4 approved authorisation to post, DDEMO1 open dispute, PDEMO1 payment
# Usage: BASE=http://127.0.0.1:18182 ./seed-demo.sh <output dir>      (run after seed.sh, on a fresh database)
set -euo pipefail
. "$(dirname "$0")/lib.sh"
OUT="${1:-$(dirname "$0")}"
D="$(date -u +%F)"; A=DEMO1; B=DEMO2
date_cmd="$(command -v gdate || command -v date)"
EXP="$("$date_cmd" -u -d "$D +4 years" +%F)"
panof() { printf %s "$LAST" | python3 -c "import json,sys; d=json.load(sys.stdin); print((d.get(\"card\") or d)[\"cardNumber\"])"; }
openacct() { call POST /card-accounts "{\"cardAccount\":{\"accountId\":\"$1\",\"customerId\":\"C1\",\"productCode\":\"${2:-GOLD}\",\"groupId\":\"G1\",\"openedOn\":\"$D\",\"expiresOn\":\"$EXP\",\"creditLimit\":500000,\"cashLimit\":100000},\"issuerPool\":{\"poolId\":\"POOL\"}}"; }
issue() { call POST /cards "{\"card\":{\"accountId\":\"$A\",\"holderName\":\"TEST HOLDER\"},\"cardIssue\":{\"bin\":411111,\"cardSerial\":$1,\"issuedOn\":\"$D\"},\"cardAccount\":{\"accountId\":\"$A\",\"expiresOn\":\"$EXP\"}}"; }
authz() { call POST /pending-authorizations/$1/authorize "{\"pendingAuthorization\":{\"accountId\":\"$A\",\"cardNumber\":\"$PAN\",\"merchantCategory\":\"5411\",\"amount\":$2,\"cash\":false,\"authorizedOn\":\"$D\"},\"card\":{\"cardNumber\":\"$PAN\"},\"cardAccount\":{\"accountId\":\"$A\"},\"cardBalance\":{\"accountId\":\"$A\"},\"cardLine\":{},\"overLimitConsent\":{\"accountId\":\"$A\"}}"; }
post() { call POST /card-transactions/post-transaction "{\"cardTransaction\":{\"txnId\":\"$1\",\"accountId\":\"$A\",\"cardNumber\":\"$PAN\",\"typeCode\":\"01\",\"categoryCode\":\"5411\",\"amount\":$3,\"postedOn\":\"$D\",\"authId\":\"$2\"},\"card\":{\"cardNumber\":\"$PAN\"},\"cardAccount\":{\"accountId\":\"$A\"},\"cardBalance\":{\"accountId\":\"$A\"},\"cardLine\":{\"accountId\":\"$A\"},\"billingAccount\":{\"accountId\":\"$A\"},\"billingTerms\":{\"productCode\":\"GOLD\"},\"cardAgreement\":{\"accountId\":\"$A\"},\"pendingAuthorization\":{\"authId\":\"$2\"},\"networkSettlement\":{\"networkId\":\"NET1\"},\"feeIncome\":{\"bookId\":\"FEE\"}}"; }

openacct "$A"
call POST /card-accounts/$A/change-account-status '{"issuerPool":{"poolId":"POOL"},"statusChange":{"target":"ACTIVE"}}'
call POST /card-balances "{\"cardBalance\":{\"accountId\":\"$A\"},\"positionOpening\":{\"openedOn\":\"$D\"}}"
call POST /billing-accounts "{\"billingAccount\":{\"accountId\":\"$A\",\"productCode\":\"GOLD\",\"regimeCode\":\"US-REGZ\",\"initialLimit\":500000},\"billingTerms\":{\"productCode\":\"GOLD\"},\"bookOpening\":{\"openedOn\":\"$D\"}}"
call POST /payment-accounts "{\"paymentAccount\":{\"accountId\":\"$A\"},\"opening\":{\"openedOn\":\"$D\"}}"
issue 900; PAN="$(panof)"
call POST /cards/$PAN/activate "{\"activation\":{\"activatedOn\":\"$D\"}}"
issue 901; ISSUED="$(panof)"
issue 902; SPARE="$(panof)"
call POST /cards/$SPARE/activate "{\"activation\":{\"activatedOn\":\"$D\"}}"
for t in "AUDEMO1 TDEMO1 40000" "AUDEMO2 TDEMO2 30000" "AUDEMO3 TDEMO3 20000" "AUDEMO5 TDEMO4 18000"; do set -- $t; authz $1 $3; post $2 $1 $3; done
authz AUDEMO4 15000
openacct $B
call POST /payments "{\"payment\":{\"paymentId\":\"PDEMO1\",\"accountId\":\"$A\",\"amount\":10000,\"receivedOn\":\"$D\",\"clearingId\":\"MAIN\"},\"billingAccount\":{\"accountId\":\"$A\"},\"billingTerms\":{\"productCode\":\"GOLD\"},\"cardAgreement\":{\"accountId\":\"$A\"},\"cardBalance\":{\"accountId\":\"$A\"},\"cardLine\":{\"accountId\":\"$A\"},\"paymentAccount\":{\"accountId\":\"$A\"},\"paymentClearing\":{\"clearingId\":\"MAIN\"},\"paymentRequest\":{\"nextBusinessOn\":\"$("$date_cmd" -u -d "$D +1 day" +%F)\"}}"
call POST /dispute-cases "{\"cardBalance\":{\"accountId\":\"$A\"},\"cardLine\":{\"accountId\":\"$A\"},\"cardTransaction\":{\"txnId\":\"TDEMO2\"},\"disputeCase\":{\"accountId\":\"$A\",\"disputeId\":\"DDEMO1\",\"txnId\":\"TDEMO2\",\"disputedAmount\":30000,\"kind\":\"BILLING_ERROR\",\"segment\":\"PURCHASE\",\"noticeReceivedOn\":\"$D\",\"statementOn\":\"$D\",\"nextStatementOn\":\"$("$date_cmd" -u -d "$D +30 days" +%F)\"},\"disputeState\":{\"disputeId\":\"DDEMO1\"},\"disputeSuspense\":{\"suspenseId\":\"SUSP\"},\"liabilityTerms\":{}}"

# Supply a JSON body to the public REST API.
demo() { call POST "$1" "$(cat)"; }
MONTH="$("$date_cmd" -u -d "$D +30 days" +%F)"
NOTICE="$("$date_cmd" -u -d "$D +60 days" +%F)"
OLD="$("$date_cmd" -u -d "$D -400 days" +%F)"
PAST="$MONTH"
LATE="$("$date_cmd" -u -d "$D +120 days" +%F)"
PENALTY="$("$date_cmd" -u -d "$D +170 days" +%F)"
CHARGEOFF="$("$date_cmd" -u -d "$D +220 days" +%F)"
NOTICE_NEXT="$("$date_cmd" -u -d "$NOTICE +1 day" +%F)"
INST2="$("$date_cmd" -u -d "$NOTICE +30 days" +%F)"
INST2_NEXT="$("$date_cmd" -u -d "$INST2 +1 day" +%F)"
INST3="$("$date_cmd" -u -d "$INST2 +30 days" +%F)"
INST3_NEXT="$("$date_cmd" -u -d "$INST3 +1 day" +%F)"

# Independent party, offer, eligibility and access records.
demo /party-references <<JSON
{"partyRegistration":{"partyId":"PARTY-DEMO","kind":"PERSON","contactRef":"TEST-CONTACT"}}
JSON
demo /card-offers <<JSON
{"offerProposal":{"offerId":"OFFER-DEMO","partyId":"PARTY-DEMO","productCode":"GOLD","termsRef":"GOLD-DEMO","offeredOn":"$D","expiresOn":"$MONTH"}}
JSON
demo /eligibility-policies <<JSON
{"policyRegistration":{"policyId":"POLICY-DEMO","productCode":"GOLD","minimumRelationshipMonths":6}}
JSON
demo /eligibility-assessments <<JSON
{"eligibilityRequest":{"assessmentId":"ELIG-DEMO","policyId":"POLICY-DEMO","partyId":"PARTY-DEMO","relationshipMonths":12}}
JSON
demo /card-access-grants <<JSON
{"cardAccessTerms":{"grantRef":"ACCESS-CHECK","partyId":"PARTY-DEMO","channel":"WEB","deviceRef":"TEST-BROWSER","validFrom":"$D","validThrough":"$MONTH"}}
JSON
demo /card-access-grants <<JSON
{"cardAccessTerms":{"grantRef":"ACCESS-REVOKE","partyId":"PARTY-DEMO","channel":"WEB","deviceRef":"TEST-BROWSER","validFrom":"$D","validThrough":"$MONTH"}}
JSON

# Product revisions and separate accounts for recording, applying and rejecting terms.
demo /card-products <<JSON
{"cardProduct":{"productCode":"GOLDREV","name":"Demo Gold","purchaseAprBp":2000,"cashAprBp":3000,"graceDays":25,"defaultCreditLimit":500000},
 "productRegistration":{"effectiveFrom":"$D"}}
JSON
for revision in 1 2; do
    demo /card-products/GOLDREV/publish-product-revision <<JSON
{"productRevision":{"productCode":"GOLDREV","revisionNo":$revision,"billingTermsCode":"GOLD","agreementResource":"DEMO-TERMS"},
 "productRegistration":{"effectiveFrom":"$D"}}
JSON
done
for account in TERMS-RECORD TERMS-APPLY TERMS-REJECT TERMS-SCHEDULE; do
    demo /opening-disclosures <<JSON
{"openingDisclosure":{"accountId":"$account","productCode":"GOLDREV","revisionNo":1},
 "disclosureDelivery":{"deliveredOn":"$D","deliveryReference":"TEST-DISCLOSURE"}}
JSON
    openacct "$account" GOLDREV
    if [[ "$account" != TERMS-RECORD ]]; then
        demo /card-agreements <<JSON
{"cardAgreement":{"accountId":"$account"},
 "agreementAcceptance":{"acceptedOn":"$D","acceptanceReference":"TEST-ACCEPTANCE"}}
JSON
    fi
    if [[ "$account" == TERMS-APPLY || "$account" == TERMS-REJECT ]]; then
        demo /terms-changes <<JSON
{"termsChange":{"accountId":"$account","revisionNo":2,"effectiveOn":"$NOTICE"},
 "disclosureDelivery":{"deliveredOn":"$D","deliveryReference":"TEST-NOTICE"}}
JSON
    fi
done

# Separate live authorizations and fraud reviews for each follow-up.
authz AU-EXPIRE 1200
authz AU-FRAUD 1800
issue 903; LOSS_CARD="$(panof)"
call POST "/cards/$LOSS_CARD/activate" "{\"activation\":{\"activatedOn\":\"$D\"}}"
call POST "/cards/$LOSS_CARD/report-card-status" '{"cardStatusReport":{"target":"LOST"}}'
call POST /pending-authorizations/AU-FRAUD/flag-fraud '{}'
demo /fraud-assessments <<JSON
{"fraudScreening":{"evaluationRef":"FRAUD-REVIEW","authId":"AU-FRAUD","cashThreshold":50000,"evaluatedOn":"$D"}}
JSON
demo /fraud-assessments <<JSON
{"fraudScreening":{"evaluationRef":"FRAUD-OPEN","authId":"AU-FRAUD","cashThreshold":50000,"evaluatedOn":"$D"}}
JSON
demo /fraud-findings <<JSON
{"fraudReview":{"evaluationRef":"FRAUD-OPEN","analystRef":"TEST-ANALYST","evidenceRef":"TEST-EVIDENCE","reviewedOn":"$D","verdict":"CONFIRMED"}}
JSON
demo /fraud-assessments <<JSON
{"fraudScreening":{"evaluationRef":"FRAUD-CLOSE","authId":"AU-FRAUD","cashThreshold":50000,"evaluatedOn":"$D"}}
JSON
demo /fraud-findings <<JSON
{"fraudReview":{"evaluationRef":"FRAUD-CLOSE","analystRef":"TEST-ANALYST","evidenceRef":"TEST-EVIDENCE","reviewedOn":"$D","verdict":"CONFIRMED"}}
JSON
demo /issuer-fraud-cases <<JSON
{"fraudCaseOpening":{"evaluationRef":"FRAUD-CLOSE","openedOn":"$D"}}
JSON
demo /fraud-assessments <<JSON
{"fraudScreening":{"evaluationRef":"FRAUD-VIEW","authId":"AU-FRAUD","cashThreshold":50000,"evaluatedOn":"$D"}}
JSON
demo /fraud-findings <<JSON
{"fraudReview":{"evaluationRef":"FRAUD-VIEW","analystRef":"TEST-ANALYST","evidenceRef":"TEST-EVIDENCE","reviewedOn":"$D","verdict":"CONFIRMED"}}
JSON
demo /issuer-fraud-cases <<JSON
{"fraudCaseOpening":{"evaluationRef":"FRAUD-VIEW","openedOn":"$D"}}
JSON
demo /fraud-case-closures <<JSON
{"fraudCaseClosing":{"evaluationRef":"FRAUD-VIEW","closedOn":"$D","action":"CARD_SECURED","actionRef":"TEST-ACTION"}}
JSON

# Synthetic funding and stand-in authorization.
demo /autopay-instructions <<JSON
{"autopayInstruction":{"accountId":"AUTO-CANCEL","fundingAccount":"TEST-CHECKING","mode":"MINIMUM"},
 "autopayChange":{"effectiveOn":"$D"}}
JSON
demo /autopay-instructions <<JSON
{"autopayInstruction":{"accountId":"AUTO-OUTCOME","fundingAccount":"TEST-CHECKING","mode":"MINIMUM"},
 "autopayChange":{"effectiveOn":"$D"}}
JSON
demo /stand-in-allowances <<JSON
{"allowanceOpening":{"accountId":"DEMO1","businessDate":"$D","dailyCap":50000,"transactionCap":20000}}
JSON
demo /stand-in-decisions/STANDIN-RECOVER/authorize-stand-in <<JSON
{"standInRequest":{"authId":"STANDIN-RECOVER","accountId":"DEMO1","cardToken":"$PAN","businessDate":"$D","amount":1250,"eligibleCard":true,"issuerAvailability":"UNAVAILABLE"}}
JSON

# Separate billing cycles for reconciled close, statement settlement and autopay.
cycle_account() (
    A="$1"
    openacct "$A"
    demo "/card-accounts/$A/change-account-status" <<JSON
{"issuerPool":{"poolId":"POOL"},"statusChange":{"target":"ACTIVE"}}
JSON
    demo /card-balances <<JSON
{"cardBalance":{"accountId":"$A"},"positionOpening":{"openedOn":"$D"}}
JSON
    demo /billing-accounts <<JSON
{"billingAccount":{"accountId":"$A","productCode":"GOLD","regimeCode":"US-REGZ","initialLimit":500000},
 "billingTerms":{"productCode":"GOLD"},"bookOpening":{"openedOn":"$D"}}
JSON
    demo /payment-accounts <<JSON
{"paymentAccount":{"accountId":"$A"},"opening":{"openedOn":"$D"}}
JSON
    issue "$2"; PAN="$(panof)"
    demo "/cards/$PAN/activate" <<JSON
{"activation":{"activatedOn":"$D"}}
JSON
    authz "$A-AUTH" 30000
    post "$A-TXN" "$A-AUTH" 30000
    demo "/billing-accounts/$A/capture-daily-balance" <<JSON
{"cardBalance":{"accountId":"$A"},"dayCapture":{"accountId":"$A","captureId":"$A-CAP","asOf":"$D"},
 "dailyCapture":{"asOf":"$D"}}
JSON
    if [[ "$3" == statement ]]; then
        demo "/billing-accounts/$A/close-cycle" <<JSON
{"cardBalance":{"accountId":"$A"},"cardLine":{"accountId":"$A"},"interestIncome":{"bookId":"INT"},"billingTerms":{"productCode":"GOLD"},
 "cycleClose":{"statementOn":"$D","purchases":30000},"statement":{"accountId":"$A","statementId":"$A-STMT"}}
JSON
    fi
)
cycle_account CYCLE-DEMO 910 open
cycle_account DUE-DEMO 911 statement
cycle_account AUTO-PLAN 912 statement
cycle_account AUTO-OUTCOME 921 statement
demo /autopay-instructions/AUTO-OUTCOME/plan-autopay <<JSON
{"billingAccount":{"accountId":"AUTO-OUTCOME"}}
JSON
cycle_account CLAIM-DEMO 913 statement
cycle_account CLAIM-RESOLVE 915 statement
cycle_account PASTDUE-DEMO 914 statement
cycle_account PLAN-OPEN 916 statement
cycle_account PLAN-PAY 917 statement
cycle_account PLAN-REAGE 918 statement
cycle_account CHARGEOFF-DEMO 919 statement
cycle_account RECOVERY-DEMO 920 statement
demo /autopay-instructions <<JSON
{"autopayInstruction":{"accountId":"AUTO-PLAN","fundingAccount":"TEST-CHECKING","mode":"MINIMUM"},
 "autopayChange":{"effectiveOn":"$D"}}
JSON
demo /delinquency-states/PASTDUE-DEMO/age-account <<JSON
{"ageingRun":{"asOf":"$PAST"},
 "ageingPolicy":{"chargeOffDays":180,"penaltyDays":60,"noticeDays":45,"cureCount":6}}
JSON
demo /delinquency-states/PASTDUE-DEMO/open-collection-plan <<JSON
{"planTerms":{"agreedOn":"$PAST","firstDueOn":"$NOTICE","installmentAmount":1000,"installmentCount":1,"kind":"ARRANGEMENT"}}
JSON

# Independent reward lots for expiry, reversal and redemption.
demo /reward-programs/GOLD/maintain <<JSON
{"programChange":{"minorPer100Points":100,"expiryMonths":12,"minRedeem":500,"maintainedBy":"TEST-OPS"}}
JSON
demo /reward-rules/GOLD/5411/maintain <<JSON
{"ruleChange":{"multiplierPct":200,"maintainedBy":"TEST-OPS"}}
JSON
demo /reward-awards/GOLD/TEST-BAG/maintain <<JSON
{"awardTerms":{"pointCost":600,"enabled":true}}
JSON
demo /points-pools <<JSON
{"pointsPool":{"poolId":"POOL"},
 "poolOpening":{"openedOn":"$D"}}
JSON
demo /rewards-expenses <<JSON
{"rewardsExpense":{"expenseId":"REWARDS"},
 "poolOpening":{"openedOn":"$D"}}
JSON
demo /points-balances <<JSON
{"pointsBalance":{"accountId":"DEMO1","productCode":"GOLD"},
 "poolOpening":{"openedOn":"$D"}}
JSON
demo /reward-lots <<JSON
{"rewardLot":{"accountId":"DEMO1","txnId":"TDEMO1","categoryCode":"5411","amount":100000},
 "earnEvent":{"earnedOn":"$D"},
 "pointsBalance":{"accountId":"DEMO1"},
 "pointsPool":{"poolId":"POOL"},
 "rewardProgram":{"productCode":"GOLD"},
 "rewardRule":{"productCode":"GOLD"}}
JSON
demo /points-balances <<JSON
{"pointsBalance":{"accountId":"REWARD-EXP","productCode":"GOLD"},
 "poolOpening":{"openedOn":"$D"}}
JSON
demo /reward-lots <<JSON
{"rewardLot":{"accountId":"REWARD-EXP","txnId":"POINTS-EXP","categoryCode":"5411","amount":100000},
 "earnEvent":{"earnedOn":"$OLD"},
 "pointsBalance":{"accountId":"REWARD-EXP"},
 "pointsPool":{"poolId":"POOL"},
 "rewardProgram":{"productCode":"GOLD"},
 "rewardRule":{"productCode":"GOLD"}}
JSON
demo /points-balances <<JSON
{"pointsBalance":{"accountId":"REWARD-AWARD","productCode":"GOLD"},
 "poolOpening":{"openedOn":"$D"}}
JSON
demo /reward-lots <<JSON
{"rewardLot":{"accountId":"REWARD-AWARD","txnId":"POINTS-BAG","categoryCode":"5411","amount":100000},
 "earnEvent":{"earnedOn":"$D"},
 "pointsBalance":{"accountId":"REWARD-AWARD"},
 "pointsPool":{"poolId":"POOL"},
 "rewardProgram":{"productCode":"GOLD"},
 "rewardRule":{"productCode":"GOLD"}}
JSON

# Clearing file, settlement file and GL control records.
demo /gl-accounts <<JSON
{"glAccount":{"glCode":"1100","name":"Demo card receivables","kind":"ASSET"},
 "maintenance":{"maintainedBy":"TEST-OPS"}}
JSON
demo /gl-accounts <<JSON
{"glAccount":{"glCode":"2100","name":"Demo network payable","kind":"LIABILITY"},
 "maintenance":{"maintainedBy":"TEST-OPS"}}
JSON
demo /gl-accounts <<JSON
{"glAccount":{"glCode":"2199","name":"Demo network control","kind":"LIABILITY"},
 "maintenance":{"maintainedBy":"TEST-OPS"}}
JSON
demo /posting-rules/PURCHASE_POSTED/maintain <<JSON
{"ruleChange":{"debitCode":"1100","creditCode":"2100","description":"Demo card purchase","maintainedBy":"TEST-OPS"}}
JSON
demo /gl-journals <<JSON
{"glJournal":{"eventId":"GL-CLOSE","eventType":"PURCHASE_POSTED","amount":1250,"sourceRef":"TDEMO1"},
 "bookingDay":{"businessDate":"$D"}}
JSON
demo /gl-journals <<JSON
{"glJournal":{"eventId":"GL-REVERSE","eventType":"PURCHASE_POSTED","amount":1250,"sourceRef":"TDEMO1"},
 "bookingDay":{"businessDate":"$MONTH"}}
JSON
demo /network-clearings <<JSON
{"networkClearing":{"networkId":"NET-DEMO"},
 "networkOpening":{"openedOn":"$D","tolerancePct":20}}
JSON
demo /network-settlements <<JSON
{"networkSettlement":{"networkId":"NET-DEMO"},
 "positionOpening":{"openedOn":"$D"}}
JSON
demo /network-clearings <<JSON
{"networkClearing":{"networkId":"NET-GL"},
 "networkOpening":{"openedOn":"$D","tolerancePct":20}}
JSON
demo /network-settlements <<JSON
{"networkSettlement":{"networkId":"NET-GL"},
 "positionOpening":{"openedOn":"$D"}}
JSON
demo /issuer-fundings <<JSON
{"issuerFunding":{"fundId":"FUND-DEMO"},
 "networkOpening":{"openedOn":"$D"}}
JSON
demo /clearing-records <<JSON
{"clearingRecord":{"networkId":"NET-DEMO","recordRef":"PRESENT-DEMO","fileId":"CLEAR-FILE","recordType":"PRESENTMENT","postedOn":"$D","cardNumber":"$PAN","categoryCode":"5411","merchantName":"TEST STORE","amount":5000},
 "reversalOf":{"networkId":"NET-DEMO"},
 "feeIncome":{"bookId":"FEE"}}
JSON
demo /network-clearings/NET-DEMO/settle-with-network <<JSON
{"settlementRecord":{"settlementId":"SETTLE-DEMO","fileId":"SETTLE-FILE","networkId":"NET-DEMO","direction":"PAY_NETWORK","amount":1000},
 "networkSettlement":{"networkId":"NET-DEMO"},
 "issuerFunding":{"fundId":"FUND-DEMO"}}
JSON

# Collections examples at different stages, with separate accounts for state changes.
demo /delinquency-states/PLAN-OPEN/age-account <<JSON
{"ageingRun":{"asOf":"$PAST"},
 "ageingPolicy":{"chargeOffDays":180,"penaltyDays":60,"noticeDays":45,"cureCount":6}}
JSON
demo /delinquency-states/PLAN-PAY/age-account <<JSON
{"ageingRun":{"asOf":"$PAST"},
 "ageingPolicy":{"chargeOffDays":180,"penaltyDays":60,"noticeDays":45,"cureCount":6}}
JSON
demo /delinquency-states/PLAN-REAGE/age-account <<JSON
{"ageingRun":{"asOf":"$PAST"},
 "ageingPolicy":{"chargeOffDays":180,"penaltyDays":60,"noticeDays":45,"cureCount":6}}
JSON
demo /delinquency-states/PLAN-OPEN/age-account <<JSON
{"ageingRun":{"asOf":"$LATE"},
 "ageingPolicy":{"chargeOffDays":180,"penaltyDays":60,"noticeDays":45,"cureCount":6}}
JSON
demo /delinquency-states/PLAN-OPEN/age-account <<JSON
{"ageingRun":{"asOf":"$PENALTY"},
 "ageingPolicy":{"chargeOffDays":180,"penaltyDays":60,"noticeDays":45,"cureCount":6}}
JSON
demo /charge-off-losses <<JSON
{"chargeOffLoss":{"lossId":"LOSS-DEMO"},
 "lossOpening":{"openedOn":"$D"}}
JSON
demo /delinquency-states/CHARGEOFF-DEMO/age-account <<JSON
{"ageingRun":{"asOf":"$CHARGEOFF"},
 "ageingPolicy":{"chargeOffDays":180,"penaltyDays":60,"noticeDays":45,"cureCount":6}}
JSON
demo /card-accounts/CHARGEOFF-DEMO/change-account-status <<JSON
{"issuerPool":{"poolId":"POOL"},
 "statusChange":{"target":"FROZEN"}}
JSON
demo /delinquency-states/RECOVERY-DEMO/age-account <<JSON
{"ageingRun":{"asOf":"$CHARGEOFF"},
 "ageingPolicy":{"chargeOffDays":180,"penaltyDays":60,"noticeDays":45,"cureCount":6}}
JSON
demo /card-accounts/RECOVERY-DEMO/change-account-status <<JSON
{"issuerPool":{"poolId":"POOL"},
 "statusChange":{"target":"FROZEN"}}
JSON
demo /delinquency-states/RECOVERY-DEMO/charge-off <<JSON
{"chargeOffLoss":{"lossId":"LOSS-DEMO"},
 "chargeOffRun":{"chargedOffOn":"$CHARGEOFF"},
 "issuerPool":{"poolId":"POOL"}}
JSON
demo /delinquency-states/RECOVERY-DEMO/recover-after-charge-off <<JSON
{"chargeOffLoss":{"lossId":"LOSS-DEMO"},
 "recoveryRequest":{"amount":1500,"receivedOn":"$CHARGEOFF"}}
JSON
demo /delinquency-states/PLAN-PAY/open-collection-plan <<JSON
{"planTerms":{"agreedOn":"$PAST","firstDueOn":"$NOTICE","installmentAmount":1000,"installmentCount":1,"kind":"ARRANGEMENT"}}
JSON
demo /delinquency-states/PLAN-REAGE/open-collection-plan <<JSON
{"planTerms":{"agreedOn":"$PAST","firstDueOn":"$NOTICE","installmentAmount":1000,"installmentCount":3,"kind":"WORKOUT"}}
JSON
# Reserve clearing cash for the sweep while ordinary payments and refunds use MAIN.
demo /payment-clearings <<JSON
{"paymentClearing":{"clearingId":"SWEEP-DEMO"},"opening":{"openedOn":"$D"}}
JSON
demo /payments <<JSON
{"payment":{"accountId":"PLAN-PAY","paymentId":"PLAN-PAYMENT","amount":1000,"receivedOn":"$NOTICE","clearingId":"SWEEP-DEMO"},
 "paymentAccount":{"accountId":"PLAN-PAY"},
 "billingTerms":{"productCode":"GOLD"},
 "paymentClearing":{"clearingId":"SWEEP-DEMO"},
 "paymentRequest":{"nextBusinessOn":"$NOTICE_NEXT"}}
JSON
demo /payments <<JSON
{"payment":{"accountId":"PLAN-REAGE","paymentId":"REAGE-P1","amount":1000,"receivedOn":"$NOTICE","clearingId":"MAIN"},
 "paymentAccount":{"accountId":"PLAN-REAGE"},
 "billingTerms":{"productCode":"GOLD"},
 "paymentClearing":{"clearingId":"MAIN"},
 "paymentRequest":{"nextBusinessOn":"$NOTICE_NEXT"}}
JSON
demo /plan-installments <<JSON
{"delinquencyState":{"accountId":"PLAN-REAGE"},
 "collectionPlan":{"accountId":"PLAN-REAGE"},
 "payment":{"paymentId":"REAGE-P1"},
 "planReview":{"asOf":"$NOTICE"}}
JSON
demo /payments <<JSON
{"payment":{"accountId":"PLAN-REAGE","paymentId":"REAGE-P2","amount":1000,"receivedOn":"$INST2","clearingId":"MAIN"},
 "paymentAccount":{"accountId":"PLAN-REAGE"},
 "billingTerms":{"productCode":"GOLD"},
 "paymentClearing":{"clearingId":"MAIN"},
 "paymentRequest":{"nextBusinessOn":"$INST2_NEXT"}}
JSON
demo /plan-installments <<JSON
{"delinquencyState":{"accountId":"PLAN-REAGE"},
 "collectionPlan":{"accountId":"PLAN-REAGE"},
 "payment":{"paymentId":"REAGE-P2"},
 "planReview":{"asOf":"$INST2"}}
JSON
demo /payments <<JSON
{"payment":{"accountId":"PLAN-REAGE","paymentId":"REAGE-P3","amount":1000,"receivedOn":"$INST3","clearingId":"MAIN"},
 "paymentAccount":{"accountId":"PLAN-REAGE"},
 "billingTerms":{"productCode":"GOLD"},
 "paymentClearing":{"clearingId":"MAIN"},
 "paymentRequest":{"nextBusinessOn":"$INST3_NEXT"}}
JSON
demo /plan-installments <<JSON
{"delinquencyState":{"accountId":"PLAN-REAGE"},
 "collectionPlan":{"accountId":"PLAN-REAGE"},
 "payment":{"paymentId":"REAGE-P3"},
 "planReview":{"asOf":"$INST3"}}
JSON

# Separate disputes for resolution and for a network recovery.
authz AU-DISPUTE-RESOLVE 9000
post TX-DISPUTE-RESOLVE AU-DISPUTE-RESOLVE 9000
authz AU-DISPUTE-NET 9000
post TX-DISPUTE-NET AU-DISPUTE-NET 9000
demo /dispute-cases <<JSON
{"cardBalance":{"accountId":"DEMO1"},
 "cardLine":{"accountId":"DEMO1"},
 "cardTransaction":{"txnId":"TX-DISPUTE-RESOLVE"},
 "disputeCase":{"accountId":"DEMO1","disputeId":"DISPUTE-RESOLVE","txnId":"TX-DISPUTE-RESOLVE","disputedAmount":7000,"kind":"BILLING_ERROR","segment":"PURCHASE","noticeReceivedOn":"$D","statementOn":"$D","nextStatementOn":"$MONTH"},
 "disputeSuspense":{"suspenseId":"SUSP"},
 "disputeState":{"disputeId":"DISPUTE-RESOLVE"}}
JSON
demo /dispute-cases <<JSON
{"cardBalance":{"accountId":"DEMO1"},
 "cardLine":{"accountId":"DEMO1"},
 "cardTransaction":{"txnId":"TX-DISPUTE-NET"},
 "disputeCase":{"accountId":"DEMO1","disputeId":"DISPUTE-NET","txnId":"TX-DISPUTE-NET","disputedAmount":7000,"kind":"BILLING_ERROR","segment":"PURCHASE","noticeReceivedOn":"$D","statementOn":"$D","nextStatementOn":"$MONTH"},
 "disputeSuspense":{"suspenseId":"SUSP"},
 "disputeState":{"disputeId":"DISPUTE-NET"}}
JSON
demo /dispute-states/DISPUTE-NET/raise-chargeback <<JSON
{"chargebackFiling":{"networkCaseId":"TEST-NETWORK-CASE"}}
JSON
demo /dispute-outcomes <<JSON
{"disputeCase":{"disputeId":"DISPUTE-NET"},
 "disputeState":{"disputeId":"DISPUTE-NET"},
 "disputeSuspense":{"suspenseId":"SUSP"},
 "interestIncome":{"bookId":"INT"},
 "feeIncome":{"bookId":"FEE"},
 "resolution":{"resolvedOn":"$D","creditedAmount":7000,"aprBps":0}}
JSON
demo /issuer-claims <<JSON
{"issuerClaim":{"txnId":"CLAIM-RESOLVE-TXN","accountId":"CLAIM-RESOLVE","receivedOn":"$D","billedPrincipal":5000},
 "claimEligibility":{"merchantResolutionAttempted":true,"sameState":true},
 "disputeSuspense":{"suspenseId":"SUSP"}}
JSON

# ids by field name: what a filled request body may reference
python3 - "$OUT/fill-fixtures.json" "$D" "$A" "$B" "$PAN" "$ISSUED" "$SPARE" "$LOSS_CARD" "$MONTH" <<'PY'
import json, sys
out, d, a, b, pan, issued, spare, lost, gl_open_day = sys.argv[1:]
names = {"accountId": a, "cardNumber": pan, "authId": "AUDEMO1", "txnId": "TDEMO1", "customerId": "C1", "productCode": "GOLD",
         "poolId": "POOL", "regimeCode": "US-REGZ", "networkId": "NET1", "clearingId": "MAIN", "suspenseId": "SUSP", "groupId": "G1",
         "disputeId": "DDEMO1", "paymentId": "PDEMO1",
         "pendingAccount": b, "issuedCard": issued, "spareCard": spare, "disputeTxn": "TDEMO4", "reverseTxn": "TDEMO3", "postAuth": "AUDEMO4"}
names.update(lostCard=lost, seedDate=d, glOpenDay=gl_open_day)
names.update({
    "demoParty": "PARTY-DEMO",
    "demoOffer": "OFFER-DEMO",
    "demoPolicy": "POLICY-DEMO",
    "demoGrant": "ACCESS-CHECK",
    "demoRevokeGrant": "ACCESS-REVOKE",
    "demoEligibility": "ELIG-DEMO",
    "revisionProduct": "GOLDREV",
    "agreementToRecord": "TERMS-RECORD",
    "agreedAccount": "TERMS-SCHEDULE",
    "applyTermsAccount": "TERMS-APPLY",
    "rejectTermsAccount": "TERMS-REJECT",
    "fraudAuth": "AU-FRAUD",
    "fraudToReview": "FRAUD-REVIEW",
    "fraudToOpen": "FRAUD-OPEN",
    "fraudToClose": "FRAUD-CLOSE",
    "fraudToView": "FRAUD-VIEW",
    "expireAuth": "AU-EXPIRE",
    "autopayToCancel": "AUTO-CANCEL",
    "autopayOutcomeAccount": "AUTO-OUTCOME",
    "recoverStandInAuth": "STANDIN-RECOVER",
    "closeCycleAccount": "CYCLE-DEMO",
    "settleDueAccount": "DUE-DEMO",
    "autopayPlanAccount": "AUTO-PLAN",
    "claimAccount": "CLAIM-DEMO",
    "delinquentAccount": "PASTDUE-DEMO",
    "dueStatement": "DUE-DEMO-STMT",
    "openPlanAccount": "PASTDUE-DEMO",
    "claimOpenTxn": "CLAIM-DEMO-TXN",
    "expirePointsAccount": "REWARD-EXP",
    "rewardExpense": "REWARDS",
    "cataloguePointsAccount": "REWARD-AWARD",
    "reverseGlEvent": "GL-REVERSE",
    "clearingNetwork": "NET-DEMO",
    "issuerFund": "FUND-DEMO",
    "glNetwork": "NET-GL",
    "newPlanAccount": "PLAN-OPEN",
    "chargeOffAccount": "CHARGEOFF-DEMO",
    "recoveryAccount": "RECOVERY-DEMO",
    "installmentAccount": "PLAN-PAY",
    "installmentPayment": "PLAN-PAYMENT",
    "sweepClearingId": "SWEEP-DEMO",
    "reageAccount": "PLAN-REAGE",
    "resolveDisputeId": "DISPUTE-RESOLVE",
    "resolveClaimTxn": "CLAIM-RESOLVE-TXN"
})
json.dump({"businessDate": d, "names": names}, open(out, "w"), indent=1)
PY
echo "fixtures written to $OUT/fill-fixtures.json"
