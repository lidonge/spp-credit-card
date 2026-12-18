#!/usr/bin/env bash
# Seed the synthetic books and terms every card account needs (issuer pool, fee/interest books, network position,
# billing terms for product GOLD). All values are synthetic. Idempotent only on a fresh (reset) database.
set -euo pipefail
. "$(dirname "$0")/lib.sh"
D=2026-12-01
call POST /issuer-pools "{\"issuerPool\":{\"poolId\":\"POOL\",\"poolName\":\"Consumer cards\",\"openedOn\":\"$D\"},\"poolOpening\":{\"openedOn\":\"$D\"}}"
call POST /regulatory-limits "{\"regulatoryLimits\":{\"regimeCode\":\"US-REGZ\",\"firstFeeCap\":0,\"repeatFeeCap\":0,\"minGraceDays\":21,\"firstYearFeeCapBp\":2500,\"effectiveFrom\":\"$D\"},\"bookOpening\":{\"openedOn\":\"$D\"}}"
call POST /billing-terms "{\"billingTerms\":{\"productCode\":\"GOLD\",\"purchaseAprBp\":2000,\"cashAprBp\":3000,\"transferAprBp\":1000,\"graceDays\":25,\"minInterest\":100,\"minPaymentFloor\":2500,\"minPaymentPctBp\":100,\"minPaymentPlusCharges\":true,\"lateFeeFirst\":0,\"lateFeeRepeat\":0,\"returnedFeeFirst\":0,\"returnedFeeRepeat\":0,\"overLimitFee\":0,\"annualFee\":30000,\"cashFeeBp\":300,\"cashFeeMin\":500,\"transferFeeBp\":400,\"foreignFeeBp\":300,\"effectiveFrom\":\"$D\"},\"regulatoryLimits\":{\"regimeCode\":\"US-REGZ\"},\"bookOpening\":{\"openedOn\":\"$D\"}}"
call POST /interest-incomes "{\"interestIncome\":{\"bookId\":\"INT\"},\"feeIncome\":{\"bookId\":\"FEE\"},\"bookOpening\":{\"openedOn\":\"$D\"}}"
call POST /network-settlements "{\"networkSettlement\":{\"networkId\":\"NET1\"},\"positionOpening\":{\"openedOn\":\"$D\"}}"
call POST /payment-clearings "{\"paymentClearing\":{\"clearingId\":\"MAIN\"},\"opening\":{\"openedOn\":\"$D\"}}"
call POST /dispute-suspenses "{\"disputeSuspense\":{\"suspenseId\":\"SUSP\"},\"opening\":{\"openedOn\":\"$D\"}}"
