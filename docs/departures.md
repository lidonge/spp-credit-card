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

## D3 first-year fee cap covers the annual fee and the transaction fees

Reg Z 1026.52(a)(1) caps the fees a consumer must pay as a condition of opening the account at 25 percent of the initial
limit in the first year after opening; under the Official Interpretation 52(a)(2)-1 the annual fee and the fees for
transactions the consumer is required to pay (cash advance, balance transfer, foreign transaction) count toward it, while
late payment, over-the-limit and returned-payment fees are outside it (52(a)(2)(ii)). The platform follows this:
The quantum allowance `BillingAccount.feeRoom` is consumed by the annual, balance transfer, cash advance and foreign transaction fees charged
in the first year; penalty fees never count.

* The first year is measured from `BillingAccount.openedOn` (set by `openBillingAccount` from `bookOpening.openedOn`): from
  the opening date up to, not including, its first anniversary. A fee dated on the anniversary is outside the cap and does
  not count toward it. Comment 52(a)(1)-4 starts the year on the date the account may first be used for transactions; the
  model has no separate activation date, so `openedOn` is taken as that date (an issuer that opens an account before it can
  be used must pass the usable date as the opening date).
* A capped fee (annual, balance transfer, and a cash advance or foreign fee on the posting path) is rejected, not charged in
  full, when the account has no `openedOn` or the fee has no `assessedOn` (`FIRST_YEAR_DATE_REQUIRED`), and when the fee is
  dated before `openedOn` (`FEE_BEFORE_ACCOUNT_OPENED`).
* The cap base is `BillingAccount.initialLimit`, the credit limit at opening (1026.52(a)(1)). It is fixed when the billing
  account is opened; a later credit limit increase or decrease does not change the cap base, and fees already charged stay
  counted against the opening allowance.
* For regime `US-REGZ`, `configureRegulatoryLimits` rejects a `firstYearFeeCapBp` below 0 or above 2500
  (`FIRST_YEAR_CAP_ABOVE_REGZ`); a lower cap, even 0, is allowed, and the fee calculation also holds a stored US-REGZ value to
  2500. Other regimes are an explicit profile and are not checked.
* A fee above the room left (initial limit times `firstYearFeeCapBp`, less prior capped charges) is reduced to the room and the
  excess is waived, down to zero; a zero fee is rejected by `assessFee` (`NO_FEE_DUE`) or simply not booked on the posting path.
* The cash advance fee and the foreign transaction fee of one posting are capped in that order: the cash fee takes the room
  first, the foreign fee gets what is left. Both are computed before the transaction (`cardbilling.capPostingFees`), on
  `postTransaction` and `ingestPresentment`, which then need a `regulatoryLimits` participant (looked up only when a posting
  fee is due).
* No fee reversal exists in the platform, so a refund of a capped fee does not give room back. The read-only
  `quoteCardholderBilling` shows the foreign fee before the cap.

Tests: spp/tests/cardbilling.spptest (annual and balance transfer, partial room, anniversary day), spp/tests/cardposting.spptest
(cash advance cap and anniversary, cash plus foreign fee, fee before opening), spp/tests/cardclearing.spptest (clearing posting).

## D4 late fee amounts have no platform default

The safe-harbour late fee amounts of Reg Z 1026.52(b)(1)(ii) are not fixed in the S++ sources: `RegulatoryLimits.firstFeeCap` and
`repeatFeeCap`, and the product terms `BillingTerms.lateFeeFirst` and `lateFeeRepeat` (also the returned-payment and over-limit fees),
are configuration with no default, so an unset value is 0 and no late fee is charged. A configuration sets them explicitly; the test
fixtures do (for example 3200 and 4300 as caps). After the 2025-04-15 vacatur of the 2024 late fee rule the current safe-harbour
amounts are not verified here, so a demo or sandbox configuration should set late fees to 0 unless the issuer supplies a verified figure.

## D5 the fee regime is bound to the account

`assessFee`, `settleDueDate` and the posting paths (`postTransaction`, `ingestPresentment`) used to look up `RegulatoryLimits` by
the `regimeCode` of the request, while `checkAccountTerms` only compared the product. A request could therefore charge an
account under a looser regime profile than the one that governs it (for example a US-REGZ account under a profile with a 50
percent first-year cap).

`BillingAccount.regimeCode` now carries the governing regime. `openBillingAccount` requires it (`REGIME_REQUIRED`) and it is
not changed afterwards. The new check `checkAccountRegime` runs right after `RegulatoryLimits` is found on each path and rejects
a request regime that differs from the account's (`REGIME_MISMATCH`).

Choice: reject, not ignore (not `findRegulatoryLimits by billingAccount`). A mismatch is a caller error or an attack and should
be visible in the outcome; silently replacing the request value would hide it. The check is the smallest change: no new entity,
no change to how limits are configured, and other regimes keep their own caps (multi-jurisdiction design unchanged). A posting
that owes no fee never looks up the limits, so the check applies only where a limit is used.

Tests: spp/tests/cardbilling.spptest (US-REGZ account with a 400.00 initial limit against OTHER, another-regime account keeps
its cap, regime required at opening), spp/tests/cardposting.spptest (posting path). Existing test fixtures gained `regimeCode`.
Demo data only; this is not a statement of regulatory compliance.

Extension: the penalty APR rules are bound to the same field. `carddelinquency.ageAccount` reads `BillingAccount.regimeCode`
(`findBillingAccount`) and runs the penalty states (notice after more than the policy days past due, effective date by date
operators, cure after the policy count of on-time minimums, six-monthly review of 1026.59) only for `US-REGZ`. An account of
another regime is aged normally (days past due, bucket, stage, contact) but never gets a penalty notice or status, so
`cardbilling.closeCycle` never applies a penalty rate to it. The day counts stay in `AgeingPolicy` (zero means 60, 45 and 6);
`penaltyAprBp` stays a product term. No rejection: ageing is a batch over every account, so an unknown regime is not an error
there. Tests: spp/tests/carddelinquency.spptest ("another regime", "notice day count comes from the policy").

## D6 minimum payment warning figures use one blended APR

`cardbilling.computeMinimumPaymentWarning` (run in `closeCycle` after `buildStatement`) stores the figures of Reg Z 1026.7(b)(12) on the
`Statement`: `minPayWarning`, `minPayNeverPaysOff`, `minPayMonths`, `minPayTotalCost`, `payoff36Shown`, `payoff36Payment`,
`payoff36TotalCost`, `payoff36Savings`. The method follows Appendix M1 in outline, with these simplifications:

* One APR for the whole balance: the average of the purchase, cash, transfer and promotional APRs weighted by the bucket balances (the
  penalty APR where it applied to the cycle). M1 applies each balance its own APR and pays the lower-APR balances first.
* No promotional or deferred-interest expiry: the promotional APR stays constant for the whole repayment.
* Months are equal (monthly rate = APR / 12), no new charges, fees or credits, no grace period, payments on the last day of the cycle,
  every amount rounded half up to the minor unit each month. The starting balance is the new balance of this statement.
* The product's own minimum payment rule (floor, percentage, interest added or not) is applied each month to the running balance.
  Fees are not re-added, so month one can differ from the statement's `minimumDue` when fees are on the statement.
* The 36-month payment is the level annuity payment `B * r / (1 - (1 + r) ^ -36)`, rounded to the minor unit; its total is 36 times that;
  savings are the minimum payment total less that total. 120 years (1200 months) without payoff counts as no amortization.
* Exemptions built (1026.7(b)(12)(v)): no balance, a minimum payment that pays the whole balance, two straight statements paid in full
  (`BillingAccount.fullPaidCycles`, set at the due date run). Charge cards (v)(A) have no product flag and are not distinguished.
  36-month figures are left out when the repayment estimate is 3 years or less after rounding (under 42 months) or the 36-month payment
  is below the minimum payment, (i)(F)(2); the third (F)(2) case (a fixed-repayment balance) is not modelled.
* Not built: the warning wording, the years display (2 years and more), the credit counselling number and Sample G-18 layout.

Reason: the demo platform has one rate per bucket and no promotional schedule, so a blended rate is the least that gives a usable
estimate; the M1 tolerance (within 2 months, or 10 percent on the 36-month payment) is not verified against the Appendix M2 examples.
Tests: spp/tests/cardbilling.spptest (52-month case with hand calculation, never pays off, under 3 years, zero balance, minimum clears the
balance, two cycles paid in full, one cycle paid in full, `fullPaidCycles` at the due date run). Demo data only; not a statement of regulatory compliance.

## D7 payment due date: same day each month and the non-receiving-day calendar

Reg Z 1026.7(b)(11)(i)(A) requires the due date shown on each statement to be the same day of the month for each billing cycle
(comment 7(b)(11)-6: the same numerical date, or the last day of the month). 1026.10(d) forbids treating a payment received on
the next business day as late for any purpose when the issuer does not receive or accept mailed payments on the due date, and
comment 7(b)(11)-9 says the statement still discloses the legal due date, not the later date. Before, `dueOn` was always the statement
date plus `graceDays`, and the late-fee decision cut off at that day.

Model:
* `BillingTerms.dueDayOfMonth` (1 to 31, 0 keeps statement date plus `graceDays`). The due date is the first such day at least
  `graceDays` after the statement date; a month shorter than the day takes its last day (the 31st gives 28 February). The 21-day
  minimum of 1026.5(b)(2)(ii)(A) is still checked on `graceDays`. The value is validated (`DUE_DAY_INVALID`).
* `BillingTerms.mailClosedOnWeekends` and the new entity `NonReceivingDay` (regime and date, configured through
  `configureNonReceivingDay`) say on which days the issuer does not receive payments. The calendar is operator data: it has no
  holiday rules of its own, a day is simply listed.
* `Statement.dueOn` stays the disclosed due date. New `Statement.timelyOn` is the last day a payment is not late: `dueOn`, or the
  next day that is neither a weekend closure nor a calendar entry. `closeCycle` computes both (`prepareDueCalendar`,
  `setDueDates`); `BillingAccount.lastDueOn` now carries `timelyOn`, so `cardpayment` marks a receipt credited after it as
  `paidAfterDue` without a change, and `settleDueDate` refuses a run before `timelyOn` (`DUE_DATE_NOT_REACHED`). A statement
  stored before this change has no `timelyOn` and is read with its `dueOn`.

Simplifications, not compliance claims:
* The weekend rule defaults to off so that existing terms behave as before; a configuration that models mail must set it.
* The calendar is read over a 14-day window after the due date; a longer run of closed days stops at the window end.
* The cut-off hour is the one already modelled in `cardpayment` (receipt through 5 p.m. counts that day, 1026.10(b)(2)(ii));
  nothing new for the hour. Payments by methods other than mail are not separated (1026.10(d)(2) lets an issuer that accepts
  them on the due date skip the rule; here the calendar is the issuer's statement of when it accepts payments).
* `carddelinquency` still ages from `dueOn`, the disclosed date. A payment received on the last timely day is not late for the
  fee or the grace period, but the delinquency counter and the notices still count from the disclosed due date.
* Only the due date is changed; the minimum-payment warning (1026.7(b)(12)) is separate work. A transitional cycle after a
  change of due day (comment 7(b)(11)-7) is not modelled; the due day is a term of the product.

Tests: spp/tests/cardduedate.spptest (weekday, Saturday, holiday, weekend plus holiday, same day each month, 31st in
February, leap February, run before and on the last timely day, late on the Tuesday, older statement, calendar and terms
configuration), spp/tests/cardpayment.spptest (receipt on the last timely day and the day after). Synthetic data; this is not a
statement of regulatory compliance.

