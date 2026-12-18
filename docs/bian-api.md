# BIAN 14.0 API sandbox

The credit-card sandbox implements BIAN 14.0 semantic API shapes for 126
operations; coverage is published in the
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
126 of 126 implemented operations. The proxy returns HTTP 501 for the 282
remaining catalog operations. See the [service-domain mapping](bian-mapping.md)
for broader business coverage.

## Where the sandbox differs

| Gap | Sandbox behavior |
| --- | --- |
| G1 | Aliases without an APP binding return HTTP 501. The catalog lists the primary route where applicable. |
| G4 | Enum input is case-insensitive. Where documented, amount strings use minor units. Some operations include sandbox fields required by their underlying scenarios. |
| G5 | Some collection responses lack a BIAN projection, such as the clearing file summary. |
| G6 | An unidentified participant can return HTTP 400 with `PARTICIPANT_NOT_IDENTIFIED` where the BIAN operation describes HTTP 404. Business errors use `application/problem+json`. |
| G8 | Some nested paths require separate parent and child ID bindings that the underlying scenarios lack. For example, updating a regulatory term by regime code cannot also identify its sales agreement. |

BIAN is a trademark of its owner.
