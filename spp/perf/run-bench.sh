#!/bin/bash
# Steady-state bench of authorize, postTransaction, applyPayment (single thread). Build the generated project with scripts/build-test.sh (twice: default APP and APP with scenarioPath: direct in cardauth, cardledger, cardpayment, cardaccount), copy target/classes, target/test-classes and the test classpath jars to e3b/{default,direct}/ and e3b/lib, javac spp/perf/CardPerf.java into e3b/perfcls. Test scope only; not part of the platform.
export JAVA_HOME=$HOME/sppj/jdk/jdk-25.0.5.1+2; J=$JAVA_HOME/bin/java
B=$HOME/sppj/r6/e3b; OUT=$HOME/sppj/r6/results; mkdir -p $OUT
{ date; grep -m1 "model name" /proc/cpuinfo; $J -version 2>&1 | head -1; uptime; } > $OUT/env.txt
run() { name=$1; v=$2; shift 2; echo "== $name $v $(date +%T)" >> $OUT/raw.txt
  flock $HOME/e3-gate.lock taskset -c 2,3 $J -Xms2g -Xmx2g -cp "$B/perfcls:$B/$v/classes:$B/$v/test-classes:$B/lib/*" com.servpp.service.test.CardPerf "$@" 2>&1 | grep -E "ROLL|RESULT|Exception|Caused" >> $OUT/raw.txt; }
for r in 1 2 3; do
  echo "##### round $r $(uptime)" >> $OUT/raw.txt
  for s in authorize post payment; do
    for v in default direct; do run $s-$v $v gen $s 60000 20000 2000; done
  done
  run authorize-floor default floor x 60000 20000 2000
done
echo DONE >> $OUT/raw.txt
