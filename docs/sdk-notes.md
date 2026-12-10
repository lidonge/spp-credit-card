# Basic SDK notes

## Date column + quantum-enabled application: PERSISTENCE_VERSION_CONFLICT on entity update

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
The tests that exercise them are parked in spp/tests/pending/*.pending (not staged by
stage-tests.py); rename to .spptest once the SDK is fixed. No SDK change was made.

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
