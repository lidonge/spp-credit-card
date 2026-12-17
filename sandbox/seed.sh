#!/usr/bin/env bash
# Seed the synthetic books and terms every card account needs (issuer pool, fee/interest books, network position,
# billing terms for product GOLD). All values are synthetic. Idempotent only on a fresh (reset) database.
set -euo pipefail
. "$(dirname "$0")/lib.sh"
D=2026-12-01
call POST /issuer-pools "{\"poolId\":\"POOL\",\"poolName\":\"Consumer cards\",\"poolOpeningOpenedOn\":\"$D\"}"
call POST /regulatory-limitses "{\"regimeCode\":\"US-REGZ\",\"firstFeeCap\":3200,\"repeatFeeCap\":4300,\"minGraceDays\":21,\"firstYearFeeCapBp\":2500,\"effectiveFrom\":\"$D\",\"openedOn\":\"$D\"}"
call POST /billing-termses "{\"regimeCode\":\"US-REGZ\",\"productCode\":\"GOLD\",\"purchaseAprBp\":2000,\"cashAprBp\":3000,\"transferAprBp\":1000,\"graceDays\":25,\"minInterest\":100,\"minPaymentFloor\":2500,\"minPaymentPctBp\":100,\"minPaymentPlusCharges\":true,\"lateFeeFirst\":3000,\"lateFeeRepeat\":4000,\"returnedFeeFirst\":2800,\"returnedFeeRepeat\":4000,\"overLimitFee\":2500,\"annualFee\":30000,\"cashFeeBp\":300,\"cashFeeMin\":500,\"transferFeeBp\":400,\"foreignFeeBp\":300,\"effectiveFrom\":\"$D\",\"openedOn\":\"$D\"}"
call POST /interest-incomes "{\"bookId\":\"INT\",\"feeIncomeBookId\":\"FEE\",\"openedOn\":\"$D\"}"
call POST /network-settlements "{\"networkId\":\"NET1\",\"positionOpeningOpenedOn\":\"$D\"}"
call POST /payment-clearings "{\"clearingId\":\"MAIN\",\"openingOpenedOn\":\"$D\"}"
call POST /dispute-suspenses "{\"suspenseId\":\"SUSP\",\"openingOpenedOn\":\"$D\"}"
