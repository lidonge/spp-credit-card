# BIAN 14.0 API sandbox

The credit-card sandbox implements BIAN 14.0 semantic API shapes for 222
operations. Coverage is published in the
[operation catalog](../sandbox/bian/operations.csv). APP interface adapters
map HTTP routes, JSON fields and business rejections to existing S++ scenarios.
Swagger uses the project's annotated copies of the pinned BIAN 14.0 OpenAPI
contracts.

## Try an operation

1. Follow the [local sandbox instructions](../sandbox/README.md) and open
   `http://127.0.0.1:18191/bian/`.
2. Choose **CreditCard**, select **Try it out** on
   `GET /CreditCard/{creditcardid}/Retrieve`, and enter `DEMO1` as the card
   account ID.
3. Select **Execute**. Swagger displays the status and a response schema
   validation badge when a schema is available. The examples panel shows path,
   query and body values for each operation.

## Coverage

The catalog lists 408 operations across 27 service domains. Local conformance
replays synthetic requests against a fresh BIAN jar and validates each request
and 2xx response using the upstream contracts. The integration run passed
222 of 222 implemented operations. The proxy returns HTTP 501 for the 186
remaining catalog operations. See the [service-domain mapping](bian-mapping.md)
for broader business coverage.

## Autopay receipts

`GET /PaymentOrderInitiation/{paymentorderinitiationid}/OrderInitiation/{orderinitiationid}/Retrieve`
previews the latest statement by statement ID. For a local debit the preview gives the
amount available for direct transfer and a blank `Spp.paymentId`. For external funding
`Spp.paymentId` identifies the payment that `planAutopay` creates. For `Exchange`, use the card account as `paymentorderinitiationid` and the
planned payment ID as `orderinitiationid`. The account must own the payment.

```http
PUT /PaymentOrderInitiation/AUTO-OUTCOME/OrderInitiation/AUTO-AUTO-OUTCOME-STMT/Exchange
Content-Type: application/json

{"PaymentOrderProcedureInstanceStatus":{"StatusReason":"CONFIRM"}}
```

The request accepts `CONFIRM`, `RETURN` or `RESTORE`. The response gives the payment ID in
`PaymentOrderProcedureInstanceReference.IdentifierValue` and its resulting status in
`PaymentOrderProcedureInstanceStatus.StatusReason`. See the [autopay rules](../spp/README.md#autopay-payments-and-receipts).

## Where the sandbox differs

| Gap | Sandbox behavior |
| --- | --- |
| G1 | One scenario can serve multiple BIAN operations through separate APP blocks. When the parent and child IDs bind to the same scenario field, both values must match, as in `/CardAuthorization/AUTH-1/FraudCheck/AUTH-1/Retrieve`. |
| G4 | Enum input is case-insensitive. Where documented, amount strings use minor units. Some operations include sandbox fields required by their underlying scenarios. |
| G5 | APP cannot project individual array elements. Operations that return a list, such as the clearing file summary or reward lots, return HTTP 501. `CreditCard.RetrieveBilling` returns the statement header without its lines. Scenarios that require a caller-supplied list, such as overdraft interest with daily balances, remain unavailable because the route starts the list empty. |
| G6 | An unidentified participant can return HTTP 400 with `PARTICIPANT_NOT_IDENTIFIED` where the BIAN operation describes HTTP 404. Business errors use `application/problem+json`. |
| G8 | Some nested paths require separate parent and child ID bindings that the underlying scenarios lack. For example, updating a regulatory term by regime code cannot also identify its sales agreement. |

BIAN is a trademark of its owner.
