# Basic SDK notes

## FIXED: Date column + quantum-enabled application: PERSISTENCE_VERSION_CONFLICT on entity update

Fixed on Basic main b04cda8 (the quantum-store snapshot wrote a `LocalDate` as an array). The pending suites are
back in spp/tests and the workarounds are gone (`PaymentAccount.creditSince` is a Date, a return is recorded on
`Payment`). The text below is the original finding.

Found in P1 while testing cardaccount (Basic main, 2026-12-10, SDK jar built from latest/basic).

Observed: any atomic entity update (for example updateCardAccount) of an entity that has a Date
field fails with PERSISTENCE_VERSION_CONFLICT as soon as the application has a quantum store
(a Entity with a quantum field and a PHY quantumStore). The same model without the quantum store
updates fine, and the same model with the Date fields removed updates fine. The quantum fields
do not need to be on the updated row, so splitting the quantum-bearing CardLine from CardAccount
does not help (the split is still kept: it matches the BIAN map).

Cause (from JdbcAppDdlObjectTableWriter.verifyImage): the expected image holds the date as
`[2026, 1, 1]` (array form) while the table row returns `2026-01-01`, so the column compare
fails. Debug message: `col=d prev=[2026, 1, 1] actual=2026-01-01`.

Minimal repro (one domain, one application, PHY copied from cardaccount.phy with jdbcQuantum):

    Entity E { business("id") String id; business("st") St status; business("d") Date d; business("n") long n; }
    Entity Pool { business("p") String poolId; business("u") quantum long unassigned; }
    atomic calculate apply(E, Chg) { e.status = chg.target; }
    Scenario serial change(E, Chg) { findE; identify(e); apply; transaction { updateE; } }
    test: given E "X" { id="X"; status=A; d="2026-01-01"; n=5 }; request change -> rejected PERSISTENCE_VERSION_CONFLICT.
    Remove the Pool entity and the quantumStore from PHY, or remove field d: accepted.

Affected here: updateCardAccount, updatePendingAuthorization, updateCard, updateCardTransaction.
The tests that exercised them were parked in spp/tests/pending until the fix above.

## Cross-domain quantum transfers (P2 integration, 2026-12-10)

Basic main does support them in the single-process deployment: a consumer domain declares a
field-less `Role`, plays it in its APP from the owner entity (`play R by owner.Entity { ... }`,
every quantum field and the key mapped), and uses the role's quanta as endpoints of its own
quantum updates. Endpoints of all domains resolve to the one LOCAL JDBC quantum store, so one
update is one conservation check. The earlier finding "external quantum attributes belong to
their provider domain" applies to a `Reference` with quantum fields, not to a played role.
Test-tool limits found: a unit test cannot seed the owner's row of a played position
(`given Entity key` is functional-only), so quantum updates over played roles are tested in
functional tests; the owner's read must be faked; the journal of a request is netted per position.

## OPEN: SQL reserved words as field names (APP DDL does not quote)

The APP DDL does not quote column names, so a field named after an SQL reserved word (for example `limit`) fails
on H2. A fix is coming in Basic. Avoid such names for now. Names avoided here: `limit` (the credit limit field is
`creditLimit`). Check any new field name against the SQL reserved words before using it.

## P3 notes (Basic main, 2026-12-10)

### G1 FIXED: a role played by a same-domain entity can use the built-in update (Basic feat/g1-role-update, A-377)

A same-domain played role (`play OldCard by carddevice.Card {..}`) may use `update<Role>`; insert and delete stay refused. The mapped
facts are written back to the player's own row, in the same transaction, on the player's baseline; the player's other facts are kept.
Compile-time guards: the play must map the player's primary key, and a scenario may not hold a second update or delete of the same
player (it could hit the same row). Cross-domain plays are unchanged; the Spring and TS targets have no APP plays at all.

    Role OldCard { String cardNumber; String accountId; int sequence; CardStatus status; }
    play OldCard by carddevice.Card { cardNumber = cardNumber; accountId = accountId; sequence = sequence; status = status; }
    Scenario serial replaceCard(...) { ... retireOldCard; ... transaction { insertCard; updateOldCard; } }

`carddevice.replaceCard` now inserts the successor and retires the old card (status REPLACED) in one transaction; the two-call
workaround through `reportCardStatus` is gone. A mapped enum needs codes (G2), so `CardStatus` is coded with its member names.

### G2 FIXED: A role played by an entity with an uncoded enum needs a code table

Fixed on Basic branch fix/cc-sdk-gaps 1bfcc666: a field-less played role no longer inherits uncoded enum members of the player that the play does not map, so no code table is needed for them. The text below is the original finding.

FIXED in Basic 1bfcc666 (branch fix/cc-sdk-gaps): a field-less role no longer inherits the player's uncoded enum members that the
play does not map, so only mapped fields need codes. Original finding:

`play OldCard by carddevice.Card { cardNumber = cardNumber; accountId = accountId; }` fails deployment validation with
`code table required for uncoded enum member: status=status` even when `status` is not mapped, because the unmapped player
fields are mapped by name. A field-less `Role OldCard;` hits it whenever the player has an enum. Coding the enum
(`Enum CardStatus { ISSUED: "I", .. }`) makes every `fake` and `given` in other domains use the codes, so it was not done.
Expected: only mapped fields (or the role's own declared fields) take part. Workaround: the role declares only the fields it
reads (`Role OldCard { cardNumber; accountId; sequence; }`), so the rule "the old card is not already replaced" is not checked.

### G3 FIXED: A native functional test cannot request another domain's scenario

Fixed on Basic branch fix/cc-sdk-gaps 1bfcc666: a native test in an application of several domains may `request <domain>.<scenario>` for any deployed domain; cross-domain calls run for real unless faked. The lifecycle journey is now ONE real test, `spp/tests/cardjourney.spptest` (branch p3-journey). The text below is the original finding.

FIXED in Basic 1bfcc666: a test in a deployment may `request <domain>.<scenario>` for any domain deployed in its application
(cross-domain calls then run for real unless faked). The lifecycle journey is now one real test, `spp/tests/cardjourney.spptest`
(branch p3-journey). Plain domain tests keep the restriction. Original finding:

`request cardbilling.configureRegulatoryLimits { .. }` in a test of domain `cardaccount` fails with
`Service cardbilling.configureRegulatoryLimits is outside the test domain` (a same-domain qualified name is accepted). All
domains are deployed in one application, so real cross-domain execution would work; only the test runner refuses it.

    domain cardaccount; application cardplatform;
    test "x" scenario openIssuerPool { request { .. } expect accepted; request cardledger.openLedgerPosition { .. } expect accepted; }

Expected: `request <domain>.<scenario>` for any domain deployed in the test's application, so a journey runs without a
`fake`. Workaround in P3: the lifecycle journey is a chain of per-domain tests, each seeded with the previous step's end state.

### G4 FIXED: An unset numeric column makes a check fail

Fixed on Basic branch fix/cc-sdk-gaps 1bfcc666: a numeric fact with no value (left out of a request, or a stored row with no value) is 0 in native, Spring and TS; generated native code is unchanged. The text below is the original finding.

FIXED in Basic 1bfcc666: a numeric fact with no value is 0 (requests and stored rows; Spring and TypeScript targets read null as 0 too).
Original finding:

Adding a numeric field to an entity (`BillingTerms.annualFee`) made existing requests that do not set it fail in the check
that reads it with `Unsupported physical numeric value null`. Seeded `given` rows are unaffected as long as no service reads
the field. Expected: an unset `long` or `int` reads as 0 like an unset `boolean` reads as false, or a compile warning that
lists the requests missing the field. Workaround: the three configuration tests now set the new terms to 0.

## Public Basic A-369 rejects the P1–P3 scenario declarations

Public Basic `b0fe660` fails the compile step of `scripts/build-test.sh` on
platform `2fb8f63`. Reproduce with
`spp-basic check --source spp/src --environment testing --format text`.
The first diagnostic is `SPP_LEGACY_SYNTAX` at
`spp/src/cardaccount/model.spp:180:10`: `Scenario serial` is now written
`Scenario`. The baseline has 82 declarations using the former spelling.
The compiler rejects them before generation or native tests.

A-369 changes the accepted S++ syntax. Keep the platform sources intact
when diagnosing this failure. Basic `fa4ebf7` includes the same-domain role
update (G1) and predates the syntax restriction. The same platform commit
passes `scripts/build-test.sh` on that revision, with 219 native tests passing.
Basic `4fbebfe1` also passes all 219 tests, including 27 delinquency cases.
Basic `b1876a01` also passes all 219 baseline tests.
The [baseline CI run](https://github.com/lidonge/spp-credit-card/actions/runs/48677306708) used Basic `a7527748`.

## P4 APP repository predicates on Basic fa4ebf7

An APP binding using `repository clearingRecords where (networkId == reversalOf.networkId and (recordRef == reversalOf.recordRef or originalRef == reversalOf.recordRef)) using records findReversalHistory;` fails `spp-basic check` with `mismatched input '==' expecting ','` on the nested predicate. The clearing-history read uses the same predicate in its MyBatis mapper.

## Empty scalar query fakes in the compatible Basic SDK

In a one-domain functional test against Basic `a7527748`, add
`fake cardproduct.findCardAgreement returns {}` and call
`cardbilling.openBillingAccount` for a legacy account. The fake marks the
keyed reference as found even though it provides no ordinary fields. A
presence-only branch attempts to read `BillingTerms` with a null product
code. A real missing row takes the legacy branch. The workflow checks for
a nonblank billing schedule code before selecting agreement terms and
requires a recorded consent date before using consent evidence. Real
cross-domain tests cover both an existing and a missing agreement.

## Basic validates JDBC submission scopes across separate applications

On `b1876a01`, add a second LOCAL application with a single JDBC-backed domain to the same source tree,
then give the second application's PHY a different datasource URL. Run the same `check` command above.
Validation reports `localJdbc services declare different database/schema submission scopes` even when the
applications have no calls between them and each application uses one database. Changing the logical
resource name gives the same result. Keep matching PHY defaults in the joint build and supply
`cardplatform.url` separately when deploying the stand-in application on its own process.

## Cross-domain collection results need a repository-predicate query (Basic main 5e34bb28)

A consumer binds a provider's array query with `bind q to provider.q;`. The consumer's empty result array is filled only when
the provider's query is a repository-predicate query (`repository rows where (...) using records q;`). A provider query mapped
to SQL (`query rows using mybatis "mappers/x.xml#q" q;`) binds and compiles, but its rows are treated as "existing collection
members only" (ParticipantRoleBindings: a non-repository query adds the argument index to the existing collections), so rows not
already in the consumer's array are dropped and the consumer sees an empty array, silently. A provider-side result type must
also be a persisted entity with an APP primary key (`collection requires provider APP primary keys`; a Contract is refused),
so an aggregate across domains cannot be returned as a Contract. carddelinquency therefore reads the payments themselves
(`cardpayment.paymentsOf`, repository predicate) and sums in its calculate. Also: a `fake` names a service of another domain
only (`fake carddelinquency.q` in a carddelinquency test is refused).
