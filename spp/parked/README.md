# Parked until converted to the played-role pattern

`carddispute`, `carddelinquency` (branch p2-dispute) and `cardrewards` (branch p2-gl) were
written against hook services hosted in other domains (stub `cardbilling`, `BilledBalance`,
`cyclePrincipal`, quanta on `CardAccount`), on the belief that a quantum update cannot move
the quanta of another domain. Basic main can (see spp/README.md, "Cross-domain value moves").
To bring a domain back into `spp/src`:

1. Replace each `Reference X from other.X { quantum ... }` and its hook `atomic update` binds by a
   field-less `Role CardBalance;` / `Role CardLine;` plus `take <own entity> as CardBalance { mapsame; }`
   and the APP `play ... by cardledger.CardBalance { ... }` / `by cardaccount.CardLine { ... }`
   (copy the blocks from spp/src/cardpayment/cardpayment.app).
2. Own the issuer positions in the domain itself: `DisputeSuspense` in carddispute,
   `ChargeOffLoss` in carddelinquency; play `InterestIncome` / `FeeIncome` from cardbilling when
   a reversal credits them. Delete `BilledBalance`, `BookMove`, `AgeingInput` and the stub domain.
3. Write each business event as one quantum update with all its legs (both spaces), e.g.
   provisional credit: `cardBalance.billedPurchase -> disputeSuspense.position : d;
   cardLine.used -> cardLine.available : d;`.
4. cardrewards: statement credit from a rewards expense position of its own to the card balance,
   not through a pseudo `REWARDS` NetworkSettlement; use the bucket names instead of `cyclePrincipal`.
5. Tests: `given CardBalance "A1" {...}`, `given CardLine "A1" {...}` plus
   `fake cardledger.findCardBalance` / `fake cardaccount.findCardLine`; then move the suite back
   to spp/tests and add `deploy <domain>;` in spp/src/cardproduct/cardproduct.app.
