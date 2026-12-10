# S++ sources

Five domains (`cardproduct`, `cardaccount`, `carddevice`, `cardauth`, `cardledger`); see
[the BIAN map](../docs/bian-map.md). `src` holds SPP, APP and PHY, `tests` the native `.spptest`
suites (`tests/pending` holds suites parked on an SDK defect). Build and test with
`scripts/build-test.sh` (needs JDK 25 and the Basic CLI jar, see the script header).

The quantum-bearing credit line (`CardLine`: available, held, used) is its own entity, separate from
the `CardAccount` master, as in the BIAN map. Other domains read it through a `Reference`.
