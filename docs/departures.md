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
