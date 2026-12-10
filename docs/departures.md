# Departures from the public CardDemo behaviour

The platform follows the public CardDemo sample (the "CD" rule source) where it is sound. Where the
sample has a legacy quirk, the platform takes the stricter, modern decision and records it here.

## D1 authorize: every decline reason forces a decline

CardDemo online authorization (COPAUA0C, checked in the carddemo2spp-authonline project, branch
feat/auth-online, spec COPAUA0C.json) declines only when the requested amount exceeds credit limit minus
credit balance, or when the account is absent. The other reasons it can name (inactive card, closed
account, card fraud, merchant fraud) are used for the reason code only and do not force a decline; the
full amount is approved and the pending credit balance grows. Held authorizations are not subtracted,
because the legacy summary tracks only a single pending balance.

cardauth.authorize decides differently:

| Condition | CardDemo | Platform |
| --- | --- | --- |
| Card unknown, or not the card of the account | reason only | decline INVALID_CARD |
| Card not active, or expired | reason only | decline CARD_NOT_ACTIVE or CARD_EXPIRED |
| Account closed or not active (pending, frozen) | reason only | decline ACCOUNT_CLOSED or ACCOUNT_NOT_ACTIVE |
| Amount above open to buy | decline | decline INSUFFICIENT_FUNDS; open to buy is the quantum "available", so holds already reduce it |
| Cash advance above the cash limit | not modelled | decline CASH_LIMIT_EXCEEDED |
| Approved | full amount, no hold | full amount moved available -> held, released at the hold expiry (2, 7 or 30 days by merchant category) |

Reason: a card that is blocked, expired or on a frozen account must not be approved, and the hold on the
credit line is the quantum transfer that keeps the open to buy exact. The CardDemo quirk exists only
because the legacy summary record has no flag-driven decline path. Decided on 2026-12-10 (A-354 in the
decision log). Tests: spp/tests/cardauth.spptest.

## D2 card status: a lost or stolen card can be retired as replaced

CardDemo (COCRDUPC) updates the card status flag freely; the platform allowed only ISSUED, ACTIVE or BLOCKED cards to be
reported, so a lost or stolen card was final. With replacement (P3) the old number must be closed out once its successor
exists (`replaceCard` does it atomically; `reportCardStatus` now also accepts the target REPLACED, from ISSUED, ACTIVE, BLOCKED, LOST or STOLEN, too). A lost or
stolen card still cannot be blocked or reported again. Decided on 2026-12-10. Tests: spp/tests/carddevice.spptest.

## D3 first-year fee cap covers only the annual fee

Reg Z 1026.52(a) caps fees the consumer must pay as a condition of opening the account at 25 percent of the initial limit
in the first year. Penalty fees, over-limit and transaction fees (cash advance, balance transfer, foreign) are excluded by
the rule itself, so only the annual fee counts toward `BillingAccount.firstYearFees`. The first year is the first twelve
billing cycles. Tests: spp/tests/cardbilling.spptest.
