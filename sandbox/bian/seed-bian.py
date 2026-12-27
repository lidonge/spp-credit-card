#!/usr/bin/env python3
"""Seed a fresh loopback BIAN sandbox and publish the resolved Swagger examples."""

import argparse
import json
import os
import re
import subprocess
import sys
import tempfile
import time
from datetime import date, timedelta
from pathlib import Path
from string import Template
from urllib.error import HTTPError, URLError
from urllib.parse import urlencode
from urllib.request import ProxyHandler, Request, build_opener

from operation_catalog import HERE, load_catalog, route_keys

# Fixed business dates keep the lifecycle examples reproducible after each reset.
DAY = "2026-12-18"
BOOK_DAY = "2026-12-01"
EXPIRY = "2030-12-18"


def day_after(days):
    return (date.fromisoformat(DAY) + timedelta(days=days)).isoformat()


def substitute(value, variables, replacements):
    if isinstance(value, str):
        value = Template(value).substitute(variables)
        # The fixture paths use simple URI segments. Replace whole identifiers.
        return "/".join(replacements.get(part, part) for part in value.split("/"))
    if isinstance(value, dict):
        return {key: substitute(item, variables, replacements) for key, item in value.items()}
    return value


class Sandbox:
    def __init__(self, port):
        self.base = f"http://127.0.0.1:{port}"
        self.http = build_opener(ProxyHandler({}))
        self.ids = {}
        self.requests = json.loads((HERE / "seed-requests.json").read_text(encoding="utf-8"))
        keys = route_keys()
        self.operations = {
            keys[op.method, op.path]: op for entries in load_catalog().values() for op in entries.values()
            if op.implemented
        }
        if self.requests.keys() != self.operations.keys():
            raise ValueError("Seed requests must cover the implemented operations in operations.csv")

    def wait(self):
        deadline = time.monotonic() + 90
        while time.monotonic() < deadline:
            try:
                with self.http.open(self.base + "/v3/api-docs", timeout=2):
                    return
            except (OSError, URLError):
                time.sleep(1)
        raise RuntimeError(f"BIAN sandbox did not start at {self.base}")

    def call(self, method, path, body=None, query=None):
        if query:
            path += "?" + urlencode(query)
        data = json.dumps(body).encode() if body is not None else None
        request = Request(self.base + path, data, {"Content-Type": "application/json"}, method=method)
        try:
            with self.http.open(request, timeout=10) as response:
                result = json.load(response)
                print(f"{method} {path} -> {response.status}", flush=True)
                return result
        except HTTPError as error:
            raise RuntimeError(f"{method} {path} -> {error.code} {error.read().decode()}") from error
        except OSError as error:
            raise RuntimeError(f"{method} {path}: {error}") from error

    def describe(self, scenario, *, variables=None, **replacements):
        op = self.operations[scenario]
        request = substitute(self.requests[scenario], self.ids | (variables or {}), replacements)
        pattern = re.sub(r"\\\{\w+\\\}", r"[A-Za-z0-9_:-]+", re.escape(op.path))
        if not re.fullmatch(pattern, request["path"]):
            raise ValueError(f"{scenario}: invalid example path {request['path']}")
        return op, request

    def bian(self, scenario, **replacements):
        op, request = self.describe(scenario, **replacements)
        request["path"] = f"/{op.domain}" + request["path"]
        return self.call(op.method, **request)

    def native(self, path, **body):
        return self.call("POST", path, body)

    def examples(self):
        for scenario in self.requests:
            op, request = self.describe(scenario)
            yield {
                "operationId": op.operation_id,
                "method": op.method,
                "template": op.path,
                **request,
            }


def seed_books(api):
    api.native("/issuer-pools", issuerPool={"poolId": "POOL", "poolName": "Demo issuer"},
               poolOpening={"openedOn": DAY})
    api.native("/regulatory-limits",
               regulatoryLimits={"regimeCode": "US-REGZ", "firstYearFeeCapBp": 2500, "minGraceDays": 21},
               bookOpening={"openedOn": BOOK_DAY})
    api.native("/billing-terms",
               billingTerms={"productCode": "GOLD", "purchaseAprBp": 2000, "cashAprBp": 3000,
                             "graceDays": 25, "minPaymentFloor": 2500, "minPaymentPctBp": 100, "annualFee": 3000},
               regulatoryLimits={"regimeCode": "US-REGZ"}, bookOpening={"openedOn": BOOK_DAY})
    api.native("/interest-incomes", interestIncome={"bookId": "INT"},
               feeIncome={"bookId": "FEE"}, bookOpening={"openedOn": BOOK_DAY})
    api.native("/dispute-suspenses", disputeSuspense={"suspenseId": "SUSP"}, opening={"openedOn": DAY})
    for network in ("NET1", "NET-DEMO", "NET-GL"):
        api.native("/network-settlements", networkSettlement={"networkId": network},
                   positionOpening={"openedOn": DAY})
    for clearing in ("MAIN", "SWEEP-DEMO", "SWEEP-RETRIEVE"):
        api.native("/payment-clearings", paymentClearing={"clearingId": clearing}, opening={"openedOn": DAY})


def open_account(api, account, product="GOLD", opened_on=DAY):
    api.bian("cardaccount.openCardAccount", **{
        "ACCOUNT-NEW": account, "GOLD": product, DAY: opened_on,
    })


def account_status(api, account, status):
    api.bian("cardaccount.changeAccountStatus", **{"ACCOUNT-PENDING": account, "ACTIVE": status})


def issue_card(api, account, serial, *, activate=True):
    result = api.bian("carddevice.issueCard", **{"DEMO1": account, "950": str(serial)})
    card = result["IssuedDeviceAdministrationReference"]["DeviceIdentification"]["DeviceIdentification"]["IdentifierValue"]
    if activate:
        api.bian("carddevice.activateCard", variables={"unactivated_card": card})
    return card


def open_trading_books(api, account):
    api.native("/card-balances", cardBalance={"accountId": account}, positionOpening={"openedOn": DAY})
    # The first daily capture must be on the opening date.
    api.bian("cardbilling.openBillingAccount", **{"ACCOUNT-PLAN": account, BOOK_DAY: DAY})
    api.native("/payment-accounts", paymentAccount={"accountId": account}, opening={"openedOn": DAY})


def trading_account(api, account, serial):
    open_account(api, account)
    account_status(api, account, "ACTIVE")
    open_trading_books(api, account)
    return issue_card(api, account, serial)


def payment(api, account, reference, amount, received_on, next_business_on, clearing="MAIN"):
    api.bian("cardpayment.applyPayment", **{
        "PAYMENT-DEMO": account, "PAYMENT-NEW": reference, "1200": str(amount),
        DAY: received_on, day_after(1): next_business_on, "MAIN": clearing,
    })


def authorize(api, account, card, auth, amount):
    # The BIAN Execute route replaces the native resource route of authorize.
    api.call("PUT", f"/cardauth/CardAuthorization/{auth}/Execute", {
        "CardTransactionRecord": {
            "FinancialTransactionFromAccount": {"AccountIdentification": {"AccountIdentification": {"IdentifierValue": account}}},
            "CardTransactionCategory": {"Cardtransactioncategorytypevalues": "5411"},
            "Amount": {"AmountValue": str(amount)},
            "CardTransactionDateTime": {"DateTimeContent": DAY}},
        "CardTransactionIssuedDeviceReference": {"DeviceIdentification": {"DeviceIdentification": {"IdentifierValue": card}}}})


def close_cycle(api, account, purchases=30000):
    # The BIAN Billing Execute route replaces the native close-cycle route.
    api.call("PUT", f"/cardbilling/CreditCard/{account}/Billing/{account}-STMT/Execute", {
        "BillingParameters": {"PaymentDescription": "GOLD",
                              "PaymentCardArrangementIdentifier": {"IdentifierValue": "INT"},
                              "PaymentDate": {"PaymentDate": {"DateTimeContent": DAY}}},
        "BillingTransaction": {"TotalCharge": {"AmountValue": str(purchases)}}})


def purchase(api, account, card, txn, amount):
    auth = f"{txn}-AUTH"
    authorize(api, account, card, auth, amount)
    api.native("/card-transactions/post-transaction",
               cardTransaction={"txnId": txn, "accountId": account, "cardNumber": card,
                                "typeCode": "01", "categoryCode": "5411", "amount": amount,
                                "postedOn": DAY, "authId": auth},
               card={"cardNumber": card}, cardAccount={"accountId": account}, cardBalance={"accountId": account},
               cardLine={"accountId": account}, billingAccount={"accountId": account},
               billingTerms={"productCode": "GOLD"}, cardAgreement={"accountId": account},
               pendingAuthorization={"authId": auth}, networkSettlement={"networkId": "NET1"},
               feeIncome={"bookId": "FEE"})


def seed_party(api):
    api.bian("party.registerParty", **{"PARTY-NEW": "PARTY-DEMO"})
    api.bian("party.registerParty", **{"PARTY-NEW": "PARTY-RESTRICTION"})
    for rating in ("RATING-DEMO", "RATING-REVIEW"):
        api.bian("cardrating.assessCustomerCredit", **{"RATING-NEW": rating})
    api.bian("cardrating.requestRatingReview", **{"RATING-DEMO": "RATING-REVIEW"})
    api.bian("cardrating.captureCreditAlert", **{"ALERT-DEMO": "ALERT-READ"})
    api.bian("cardrating.captureInternalCreditReport", **{"REPORT-DEMO": "REPORT-READ"})
    api.bian("partyauthentication.evaluatePartyAuthentication", **{"AUTHENTICATION-NEW": "AUTHENTICATION-DEMO"})
    for grant in ("ACCESS-DEMO", "ACCESS-REVOKE"):
        api.bian("cardentitlement.grantCardAccess", **{"ACCESS-NEW": grant})
    api.bian("cardentitlement.requestCardAccess", **{"ACCESS-APP-NEW": "ACCESS-APP"})
    api.bian("partyauthentication.issueAuthenticationChallenge", **{"CHALLENGE-NEW": "CHALLENGE-DEMO"})


def reward_award(api, account, txn, earned_on, amount):
    # The BIAN Award/Initiate route replaces the native reward-lots route of awardPoints.
    api.call("POST", f"/cardrewards/RewardPointsAwardsAndRedemption/{account}/Award/Initiate", {
        "Spp": {"transactionReference": txn, "categoryCode": "5411", "amount": str(amount), "earnedOn": earned_on,
                "poolReference": "REWARD-POOL", "productCode": "DEMO-PRODUCT"}})


def seed_products(api):
    api.bian("cardproduct.registerCardProduct", **{"NEW-PRODUCT": "DEMO-PRODUCT"})
    api.bian("cardeligibility.registerEligibilityPolicy", **{"POLICY-NEW": "POLICY-DEMO"})
    api.bian("cardeligibility.assessCardEligibility", **{"ELIGIBILITY-NEW": "ELIGIBILITY-DEMO"})
    for assessment in ("ELIGIBILITY-GRANT", "ELIGIBILITY-USE", "ELIGIBILITY-REVIEW", "ELIGIBILITY-DECIDE"):
        api.bian("cardeligibility.assessCardEligibility", **{"ELIGIBILITY-NEW": assessment, "6": "24"})
    api.bian("cardeligibility.grantCardEligibility", **{"ELIGIBILITY-GRANT": "ELIGIBILITY-USE"})
    api.bian("cardeligibility.requestEligibilityReview", **{"ELIGIBILITY-REVIEW": "ELIGIBILITY-DECIDE"})
    for offer in ("OFFER-DEMO", "OFFER-TERMINATE", "OFFER-FULFIL", "OFFER-ALIAS", "OFFER-VIEW", "OFFER-REFER"):
        api.bian("cardoffer.proposeCardOffer", **{"OFFER-NEW": offer})
    for offer in ("OFFER-FULFIL", "OFFER-VIEW"):
        api.bian("cardoffer.respondToCardOffer", **{"OFFER-DEMO": offer})
    api.bian("cardoffer.acknowledgeOfferDisclosure", **{"DISCLOSURE-NEW": "DISCLOSURE-DEMO"})
    for revision in ("1", "2"):
        api.bian("cardproduct.publishProductRevision", **{"3": revision})
    for account in ("TERMS-GRANT", "TERMS-GRANT2", "TERMS-SCHEDULE", "TERMS-ALIAS", "TERMS-APPLY", "TERMS-REJECT", "TERMS-NOTICE"):
        api.bian("cardproduct.offerOpeningDisclosure", **{"TERMS-DISCLOSE": account})
        open_account(api, account, "DEMO-PRODUCT", BOOK_DAY)
        if account not in ("TERMS-GRANT", "TERMS-GRANT2"):
            api.bian("cardproduct.recordCardAgreement", **{"TERMS-GRANT": account})
        if account in ("TERMS-APPLY", "TERMS-REJECT"):
            api.bian("cardproduct.scheduleTermsChange", **{"TERMS-SCHEDULE": account})
    api.bian("cardoffer.fulfilCardOffer", **{"OFFER-FULFIL": "OFFER-VIEW"})
    for product in ("LISTING-UPDATE", "LISTING-REQUEST"):
        api.bian("cardproduct.registerCardProduct", **{"NEW-PRODUCT": product})
    api.bian("cardrewards.maintainRewardProgram")
    api.bian("cardrewards.openPointsAccount", **{"REWARDS-NEW": "REWARDS-DEMO"})
    api.native("/points-pools", pointsPool={"poolId": "REWARD-POOL"}, poolOpening={"openedOn": BOOK_DAY})
    api.native("/reward-rules/DEMO-PRODUCT/ALL/maintain",
               ruleChange={"multiplierPct": 100, "maintainedBy": "TEST-OPS"})
    reward_award(api, "REWARDS-DEMO", "REWARDS-AWARD", DAY, 20000)
    # A second points account: dated lots for the expiry examples, lots for the reversal examples and lots for the redemptions.
    api.bian("cardrewards.openPointsAccount", **{"REWARDS-NEW": "REWARDS-ALIAS"})
    for txn, earned_on in (("OLD-1", "2025-01-05"), ("OLD-2", "2025-02-05"), ("OLD-3", "2025-03-05"),
                           ("REV-1", DAY), ("REV-2", DAY), ("RED-1", DAY), ("RED-2", DAY)):
        reward_award(api, "REWARDS-ALIAS", txn, earned_on, 20000)
    for account in ("AUTO-CANCEL", "AUTO-READ"):
        api.bian("cardautopay.setupAutopay", **{"AUTO-NEW": account})
    api.bian("cardgl.openGlAccount", **{"1900": "1100"})
    api.bian("cardgl.openGlAccount", **{"1900": "2100", "ASSET": "LIABILITY", "Test receivables": "Demo payable"})


def seed_credit_card(api):
    for account in ("ACCOUNT-PENDING", "ACCOUNT-PLAN", "EXPIRY-DEMO"):
        open_account(api, account)
    for account in ("PAYMENT-DEMO", "REFUND-DEMO"):
        open_account(api, account)
        account_status(api, account, "ACTIVE")
        open_trading_books(api, account)
    payment(api, "PAYMENT-DEMO", "PAYMENT-READY", 1500, DAY, day_after(1))
    payment(api, "REFUND-DEMO", "REFUND-BALANCE", 2000, DAY, day_after(1))


def seed_authorizations(api):
    account = "DEMO1"
    card = trading_account(api, account, 900)
    api.ids["primary_card"] = card
    api.ids["spare_card"] = issue_card(api, account, 901)
    api.ids["unactivated_card"] = issue_card(api, account, 902, activate=False)
    api.ids["replaceable_card"] = issue_card(api, account, 903)
    api.ids["delivery_card"] = issue_card(api, account, 904, activate=False)
    api.ids["return_card"] = issue_card(api, account, 905, activate=False)
    # Fresh cards for the alias routes of the same lifecycle steps (each step runs once per card).
    api.ids["alias_activate_card"] = issue_card(api, account, 906, activate=False)
    api.ids["alias_activate_card2"] = issue_card(api, account, 907, activate=False)
    api.ids["alias_replace_card"] = issue_card(api, account, 908)
    api.bian("carddevice.updateCardTracking", variables={"delivery_card": api.ids["return_card"]})
    for auth in ("AUTH-FLAG", "AUTH-EXPIRY", "AUTH-FRAUD", "AUTH-REVIEW"):
        authorize(api, account, card, auth, 1200)
    for check in ("CHECK-PENDING", "CHECK-COMPLETE"):
        api.bian("cardauth.requestDeviceReview", **{"CHECK-NEW": check})
    api.bian("cardauth.recordDeviceReview", **{"CHECK-PENDING": "CHECK-COMPLETE"})
    api.native("/stand-in-allowances",
               allowanceOpening={"accountId": account, "businessDate": DAY, "dailyCap": 50000,
                                 "transactionCap": 20000})
    api.bian("cardstandin.authorizeStandIn", **{"STANDIN-NEW": "STANDIN-READY"})
    api.bian("cardauth.flagFraud", **{"AUTH-FLAG": "AUTH-FRAUD"})
    for key in ("fraud_assessment", "fraud_confirmation", "fraud_to_open", "fraud_case", "fraud_determined",
                "fraud_amend", "fraud_escalate", "fraud_evidence", "fraud_evidence_sent"):
        result = api.bian("cardfraudevaluation.evaluateCardFraud")
        ref = api.ids[key] = result["x-spp-evaluation-reference"]
        if key in ("fraud_to_open", "fraud_case", "fraud_determined", "fraud_amend"):
            api.native("/fraud-findings", fraudReview={"evaluationRef": ref, "analystRef": "DEMO-ANALYST",
                       "evidenceRef": "DEMO-EVIDENCE", "reviewedOn": DAY, "verdict": "CONFIRMED"})
    api.bian("cardfraudevaluation.requestFraudConfirmation",
             variables={"fraud_assessment": api.ids["fraud_confirmation"]})
    for key in ("fraud_case", "fraud_determined", "fraud_amend"):
        api.bian("cardfraudresolution.openFraudCase", variables={"fraud_to_open": api.ids[key]})
    for key in ("fraud_determined", "fraud_amend"):
        api.bian("cardfraudresolution.determineFraudCase", variables={"fraud_case": api.ids[key]})
    # Analyst handling before a verdict: one flagged evaluation is triaged (to escalate), one has an evidence request (to receive).
    api.bian("cardfrauddiagnosis.triageFraudSignal", variables={"fraud_assessment": api.ids["fraud_escalate"]})
    api.bian("cardfrauddiagnosis.requestFraudEvidence", variables={"fraud_evidence": api.ids["fraud_evidence_sent"]})


def seed_disputes(api):
    card = api.ids["primary_card"]
    purchase(api, "DEMO1", card, "DISPUTE-NEW-TXN", 9000)
    for key in ("dispute_open", "dispute_chargeback", "dispute_network", "dispute_receivable"):
        txn = key.upper().replace("_", "-") + "-TXN"
        purchase(api, "DEMO1", card, txn, 9000)
        result = api.bian("carddispute.openDispute", **{"DISPUTE-NEW-TXN": txn})
        api.ids[key] = result["x-spp-case-reference"]
    terms = "DEMO-NETWORK-TERMS"
    api.native("/network-dispute-terms",
               networkDisputeTerms={"termsId": terms, "issuerReviewDays": 10,
                                    "preArbitrationResponseDays": 10, "arbitrationFilingDays": 10},
               networkTermsSetting={"effectiveOn": DAY})
    for key, network_case in (("dispute_network", "DEMO-NETWORK"), ("dispute_receivable", "DEMO-RECEIVABLE")):
        dispute_id = api.ids[key]
        api.bian("carddispute.acknowledgeDispute", **{api.ids["dispute_open"]: dispute_id})
        api.bian("carddispute.raiseChargeback", **{api.ids["dispute_chargeback"]: dispute_id,
                                                 "DEMO-CHARGEBACK": network_case})
        api.native("/network-cases", networkCase={"disputeId": dispute_id, "termsId": terms},
                   disputeCase={"disputeId": dispute_id}, disputeState={"disputeId": dispute_id},
                   networkOpening={"filedOn": DAY, "chargebackAmount": 7000})
        api.native(f"/network-cases/{dispute_id}/receive-representment",
                   representmentNotice={"receivedOn": DAY, "amount": 1000})
        api.native("/dispute-outcomes", disputeCase={"disputeId": dispute_id},
                   disputeState={"disputeId": dispute_id}, disputeSuspense={"suspenseId": "SUSP"},
                   interestIncome={"bookId": "INT"}, feeIncome={"bookId": "FEE"},
                   resolution={"resolvedOn": DAY, "creditedAmount": 7000, "aprBps": 0})
    api.bian("carddispute.closeNetworkCase", **{api.ids["dispute_network"]: api.ids["dispute_receivable"]})
    for txn in ("CLAIM-NEW-TXN", "CLAIM-READY-TXN"):
        purchase(api, "DEMO1", card, txn, 9000)
    api.bian("carddispute.openIssuerClaim", **{"CLAIM-NEW-TXN": "CLAIM-READY-TXN"})


def age_account(api, account, as_of):
    # The BIAN Initiate route replaces the native age-account route.
    api.call("POST", "/carddelinquency/DelinquentAccountHandling/Initiate", {
        "ProductInstanceReference": {"ProductAgreementIdentification": {"IdentifierValue": account}},
        "Date": {"DateTimeContent": as_of},
        "SppProfile": {"ChargeOffDays": "180", "PenaltyDays": "60", "NoticeDays": "45", "CureCount": "6"}})


def seed_collections(api):
    api.native("/charge-off-losses", chargeOffLoss={"lossId": "LOSS-DEMO"}, lossOpening={"openedOn": DAY})
    for serial, account in enumerate(("PASTDUE-DEMO", "PLAN-PAY", "PLAN-REAGE", "CHARGEOFF-DEMO",
                                      "RECOVERY-DEMO", "AGENCY-READY", "PENALTY-PLAN", "PENALTY-REVIEW",
                                      "PLAN-AMEND", "AGENCY-RECALL"), 910):
        card = trading_account(api, account, serial)
        purchase(api, account, card, account + "-TXN", 30000)
        api.native(f"/billing-accounts/{account}/capture-daily-balance",
                   cardBalance={"accountId": account},
                   dayCapture={"accountId": account, "captureId": account + "-CAP", "asOf": DAY},
                   dailyCapture={"asOf": DAY})
        close_cycle(api, account)
        days = (220,) if account in ("CHARGEOFF-DEMO", "RECOVERY-DEMO", "AGENCY-READY", "AGENCY-RECALL") else (30,)
        if account.startswith("PENALTY-"):
            days = (30, 120, 170)
        for age in days:
            age_account(api, account, day_after(age))

    # An open cycle for the Billing Execute example (the cycle is closed by the replayed operation).
    account = "CYCLE-DEMO"
    card = trading_account(api, account, 930)
    purchase(api, account, card, account + "-TXN", 30000)
    api.native(f"/billing-accounts/{account}/capture-daily-balance",
               cardBalance={"accountId": account},
               dayCapture={"accountId": account, "captureId": account + "-CAP", "asOf": DAY},
               dailyCapture={"asOf": DAY})

    contact_on = day_after(40)
    contact = api.call("POST", "/carddelinquency/DelinquentAccountHandling/PASTDUE-DEMO/Contact/Initiate", {
        "ContactDate": {"DateTimeContent": contact_on},
        "CorrespondenceInstanceReference": {"IdentifierValue": "DEMO-NOTICE"}})
    notice = contact["SppProfile"]
    api.ids["contact_ref"] = f"{notice['OldestUnpaidDueOn']}:{notice['MilestoneDays']}"

    for account in ("CHARGEOFF-DEMO", "RECOVERY-DEMO"):
        account_status(api, account, "FROZEN")
    api.bian("carddelinquency.chargeOff", **{"CHARGEOFF-DEMO": "RECOVERY-DEMO"})
    recovery = api.bian("carddelinquency.recoverAfterChargeOff")
    api.ids["recovery_sequence"] = str(recovery["SppProfile"]["RecoverySequence"])
    for account in ("PLAN-PAY", "PLAN-AMEND"):
        api.bian("carddelinquency.openCollectionPlan", **{"PASTDUE-DEMO": account})
    api.bian("carddelinquency.placeWithAgency", **{"AGENCY-READY": "AGENCY-RECALL"})
    payment(api, "PLAN-PAY", "PLAN-PAYMENT", 1000, day_after(60), day_after(61), "SWEEP-DEMO")
    api.bian("carddelinquency.recordPromiseToPay", **{"PASTDUE-DEMO": "PLAN-PAY", "PTP-NEW": "PTP-DEMO"})

    op, request = api.describe("carddelinquency.openCollectionPlan", **{"PASTDUE-DEMO": "PLAN-REAGE"})
    request["body"]["SppProfile"] = {"InstallmentCount": 3, "PlanKind": "WORKOUT"}
    request["path"] = f"/{op.domain}" + request["path"]
    api.call(op.method, **request)
    for number, days in enumerate((60, 90, 120), 1):
        reference = f"REAGE-P{number}"
        payment(api, "PLAN-REAGE", reference, 1000, day_after(days), day_after(days + 1))
        api.bian("carddelinquency.recordPlanInstallment",
                 **{"PLAN-PAY": "PLAN-REAGE", "PLAN-PAYMENT": reference, day_after(60): day_after(days)})


def seed_clearing(api):
    for network in ("NET-DEMO", "NET-GL"):
        api.native("/network-clearings", networkClearing={"networkId": network},
                   networkOpening={"openedOn": DAY, "tolerancePct": 20})
    api.native("/issuer-fundings", issuerFunding={"fundId": "FUND-DEMO"}, networkOpening={"openedOn": DAY})
    # The recorded presentment that the clearing capture and matching views read (the Initiate example
    # replays a second one so each example runs once).
    api.call("POST", "/cardledger/CardClearing/Initiate", {
        "CardTransactionNetworkReference": {"CardNetwork": "NET-DEMO"},
        "SppProfile": {"RecordReference": "DEMO-PRESENTMENT", "FileReference": "CLEAR-FILE", "RecordType": "PRESENTMENT",
                       "PostedOn": DAY, "CardNumber": api.ids["primary_card"], "MerchantCategoryCode": "5411",
                       "FeeBookReference": "FEE"},
        "CardTransactionLocationReference": {"LocationName": {"Name": "TEST STORE"}},
        "CardTransactionAmount": {"AmountValue": "5000"}})
    api.bian("cardclearing.settleWithNetwork",
             **{"SETTLE-NEW": "SETTLE-DEMO", "SETTLE-NEW-FILE": "SETTLE-FILE"})
    payment(api, "PAYMENT-DEMO", "SWEEP-RETRIEVE-PAYMENT", 1000, DAY, day_after(1), "SWEEP-RETRIEVE")
    api.bian("cardclearing.sweepPaymentClearing", **{"PAYMENT-SWEEP-DEMO": "SWEEP-READY",
                                                   "SWEEP-DEMO": "SWEEP-RETRIEVE"})


def seed_behaviour_i(api):
    # Keep the preview unplanned and give Exchange its own outstanding payment.
    for account, serial in (("AUTO-PREVIEW", 970), ("AUTO-OUTCOME", 972)):
        card = trading_account(api, account, serial)
        purchase(api, account, card, account + "-TXN", 30000)
        api.native(f"/billing-accounts/{account}/capture-daily-balance",
                   cardBalance={"accountId": account},
                   dayCapture={"accountId": account, "captureId": account + "-CAP", "asOf": DAY},
                   dailyCapture={"asOf": DAY})
        close_cycle(api, account)
        api.bian("cardautopay.setupAutopay", **{"AUTO-NEW": account})
    api.native("/autopay-instructions/AUTO-OUTCOME/plan-autopay", billingAccount={"accountId": "AUTO-OUTCOME"})
    # A points account on the card account DEMO1 (purchases posted): the redemption quote reads its card balance.
    api.bian("cardrewards.openPointsAccount", **{"REWARDS-NEW": "DEMO1"})
    reward_award(api, "DEMO1", "QUOTE-AWARD", DAY, 20000)
    # An annual fee in the open cycle to waive.
    account = "WAIVE-DEMO"
    trading_account(api, account, 971)
    api.bian("cardbilling.assessFee", **{"DEMO1": account})


def publish(destination, examples, fill_dist):
    # nginx uses the examples as its readiness marker. Publish them after the fill assets.
    destination.parent.mkdir(parents=True, exist_ok=True)
    with tempfile.NamedTemporaryFile(mode="w", encoding="utf-8", dir=destination.parent, delete=False) as stream:
        temporary = Path(stream.name)
    try:
        temporary.write_text(json.dumps(examples, indent=2) + "\n", encoding="utf-8")
        if fill_dist is not None:
            subprocess.run(
                [sys.executable, str(HERE / "build-fill.py"),
                 "--dist", str(fill_dist), "--seed-examples", str(temporary)],
                check=True,
            )
        temporary.chmod(0o644)
        temporary.replace(destination)
    finally:
        temporary.unlink(missing_ok=True)


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--port", type=int, default=os.environ.get("SANDBOX_APP_PORT", "18192"))
    parser.add_argument("--output", type=Path, default=HERE / "seed-examples.json")
    parser.add_argument("--fill-dist", type=Path,
                        help="refresh chat-fill assets in this Swagger distribution before publishing examples")
    args = parser.parse_args()

    api = Sandbox(args.port)
    api.wait()
    seed_books(api)
    seed_party(api)
    seed_products(api)
    seed_credit_card(api)
    seed_authorizations(api)
    seed_disputes(api)
    seed_collections(api)
    seed_clearing(api)
    seed_behaviour_i(api)
    examples = list(api.examples())
    publish(args.output, examples, args.fill_dist)
    print(f"Published {len(examples)} BIAN operation examples to {args.output}", flush=True)


if __name__ == "__main__":
    main()
