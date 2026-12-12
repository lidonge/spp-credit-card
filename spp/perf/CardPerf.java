package com.servpp.service.test;

import static com.servpp.service.test.SppTestRun.obj;
import static com.servpp.service.test.SppTestRun.list;

import com.servpp.service.runtime.BusinessChecks;
import com.servpp.service.server.DefaultServiceContainer;
import java.lang.reflect.Method;
import java.math.BigDecimal;
import java.util.Arrays;
import java.util.Map;
import java.util.UUID;

/**
 * Single-thread steady-state timing of three hot scenarios of the open credit card platform
 * (generated code, H2 in memory, caller JVM): authorize, postTransaction, applyPayment.
 * Not a test; lives in the test scope of the generated project. The setup mirrors the native tests
 * (same fakes for other domains, same fixtures); the timed loop calls the service ingress directly,
 * without the test harness' traces and conservation scans.
 * Usage: CardPerf gen authorize|post|payment warm n [blockSize]
 */
public final class CardPerf {
    static BigDecimal bd(String s) { return new BigDecimal(s); }
    static final BigDecimal HUGE = new BigDecimal("1000000000000000");

    public static void main(String[] a) throws Exception {
        String which = a[1];
        if (a[0].equals("floor")) { floor(Integer.parseInt(a[2]), Integer.parseInt(a[3]), a.length > 4 ? Integer.parseInt(a[4]) : 1000); return; }
        int warm = Integer.parseInt(a[2]), n = Integer.parseInt(a[3]), block = a.length > 4 ? Integer.parseInt(a[4]) : 1000;
        String domain = switch (which) { case "authorize" -> "cardauth"; case "post" -> "cardledger"; default -> "cardpayment"; };
        String scenario = switch (which) { case "authorize" -> "authorize"; case "post" -> "postTransaction"; default -> "applyPayment"; };
        try (var t = SppTestRun.functional("perf", which, domain, "cardplatform", null, 1)) {
            t.scenario(scenario);
            switch (which) {
                case "authorize" -> {
                    t.fake("carddevice.findCard", obj("cardNumber", "4111110000000013", "accountId", "A1", "status", "ACTIVE", "expiresOn", "2029-12-01"));
                    t.fake("cardaccount.findCardAccount", obj("accountId", "A1", "status", "ACTIVE", "cashLimit", bd("1000")));
                    t.fake("cardaccount.findCardLine", obj("accountId", "A1", "available", bd("5000"), "held", bd("0"), "used", bd("0")));
                    t.given("CardLine", "A1", obj("accountId", "A1", "available", HUGE));
                    t.fake("cardaccount.placeHold", obj("transfers", list(obj("from", "cardLine.available", "to", "cardLine.held", "amount", bd("2500")))));
                }
                case "post" -> {
                    t.journey();
                    t.request("cardpayment.openPaymentAccount", obj("paymentAccount", obj("accountId", "A1"), "opening", obj("openedOn", "2026-12-01")));
                    t.expectAccepted();
                    t.request("openLedgerPosition", obj("cardBalance", obj("accountId", "A1"), "positionOpening", obj("openedOn", "2026-12-01")));
                    t.expectAccepted();
                    t.request("openNetworkPosition", obj("networkSettlement", obj("networkId", "NET1"), "positionOpening", obj("openedOn", "2026-12-01")));
                    t.expectAccepted();
                    t.fake("carddevice.findCard", obj("cardNumber", "4111110000000013", "accountId", "A1", "expiresOn", "2029-12-01"));
                    t.fake("cardaccount.findCardAccount", obj("accountId", "A1"));
                    t.fake("cardaccount.findCardLine", obj("accountId", "A1", "available", bd("5000"), "held", bd("0"), "used", bd("0")));
                    t.given("CardLine", "A1", obj("accountId", "A1", "available", HUGE));
                }
                default -> {
                    t.fake("cardproduct.findCardAgreement", obj());
                    t.request("openPaymentClearing", obj("paymentClearing", obj("clearingId", "MAIN"), "opening", obj("openedOn", "2026-01-01")));
                    t.expectAccepted();
                    t.request("openPaymentAccount", obj("paymentAccount", obj("accountId", "A1"), "opening", obj("openedOn", "2026-01-01")));
                    t.expectAccepted();
                    t.fake("cardbilling.findBillingTerms", obj("productCode", "GOLD", "purchaseAprBp", bd("1999"), "cashAprBp", bd("2499"), "transferAprBp", bd("0")));
                    t.given("CardLine", "A1", obj("accountId", "A1", "available", HUGE, "held", bd("0"), "used", HUGE));
                    t.fake("cardaccount.findCardLine", obj("accountId", "A1", "available", bd("100000"), "held", bd("0"), "used", bd("200000")));
                    t.fake("cardbilling.findBillingAccount", obj("accountId", "A1", "productCode", "GOLD", "lastStatementId", "S1", "lastMinimumDue", bd("7000")));
                    t.given("CardBalance", "A1", obj("accountId", "A1", "openedOn", "2026-01-01", "fees", HUGE, "interest", HUGE, "billedPurchase", HUGE, "cyclePurchase", HUGE,
                            "billedCash", HUGE, "cycleCash", HUGE, "billedTransfer", HUGE, "cycleTransfer", HUGE, "creditBalance", bd("0")));
                    t.fake("cardledger.findCardBalance", obj("accountId", "A1", "fees", bd("2500"), "interest", bd("4000"), "billedPurchase", bd("100000"), "cyclePurchase", bd("30000"),
                            "billedCash", bd("20000"), "cycleCash", bd("0"), "billedTransfer", bd("50000"), "cycleTransfer", bd("0"), "creditBalance", bd("0")));
                }
            }
            Method resolve = SppTestRun.class.getDeclaredMethod("resolveService", String.class); resolve.setAccessible(true);
            Method build = SppTestRun.class.getDeclaredMethod("buildRequest", String.class, Map.class); build.setAccessible(true);
            String qualified = (String) resolve.invoke(t, scenario);
            int total = warm + n;
            Object[] reqs = new Object[total];
            for (int i = 0; i < total; i++) reqs[i] = build.invoke(t, qualified, participants(which, i));
            if (Boolean.getBoolean("perf.check")) {
                t.request(scenario, participants(which, -1));
                t.expectAccepted();
                for (String path : System.getProperty("perf.check.paths", "").split(",")) if (!path.isEmpty())
                    System.out.println("CHECK " + path + " = " + t.replyValue(path));
            }
            var service = DefaultServiceContainer.getInstance().getService(qualified);
            var appField = SppTestRun.class.getDeclaredField("app"); appField.setAccessible(true);
            var app = (SppTestApp) appField.get(t);
            app.runtime.install();
            if (Boolean.getBoolean("perf.sqltrace")) {
                var f = SppTestApp.class.getDeclaredField("jdbcUrl"); f.setAccessible(true);
                try (var c = java.sql.DriverManager.getConnection((String) f.get(app)); var st = c.createStatement()) { st.execute("SET TRACE_LEVEL_SYSTEM_OUT 2");
                    try (var rs = st.executeQuery("SCRIPT NODATA")) { while (rs.next()) System.out.println("DDL " + rs.getString(1).replace('\n', ' ')); } }
            }
            long[] ns = new long[total]; int bad = 0; String firstBad = null;
            for (int i = 0; i < total; i++) {
                Object req = reqs[i];
                BusinessChecks.restoreScenarioResult(null);
                long t0 = System.nanoTime();
                com.servpp.service.runtime.RemoteServiceIngress.execute(service, req,
                        "spp-test", com.servpp.service.idempotency.BusinessIdempotencyManager.businessTraceId(req).orElseGet(() -> UUID.randomUUID().toString()));
                ns[i] = System.nanoTime() - t0;
                var r = BusinessChecks.scenarioResult();
                if (r != null && !r.passed()) { bad++; if (firstBad == null) firstBad = r.code(); }
            }
            report(which, ns, warm, n, block, bad, firstBad);
        }
        System.exit(0);
    }

    /** Hand-written floor of authorize: same tables and statements as the generated runtime, plain JDBC on H2 in memory. */
    static void floor(int warm, int n, int block) throws Exception {
        try (java.sql.Connection c = java.sql.DriverManager.getConnection("jdbc:h2:mem:ccfloor;DB_CLOSE_DELAY=-1")) {
            c.setAutoCommit(false);
            try (java.sql.Statement s = c.createStatement()) {
                s.execute("CREATE MEMORY TABLE CARDPLATFORM_JOURNAL(TRANSACTION_ID VARCHAR(128) NOT NULL, BOUNDARY_SERVICE_ID VARCHAR(512) NOT NULL, STATUS VARCHAR(32) NOT NULL, SEQUENCE_NO INTEGER NOT NULL, GROUP_ID VARCHAR(256) NOT NULL, ATTRIBUTE_ID VARCHAR(512) NOT NULL, OBJECT_ID VARCHAR(512) NOT NULL, BEFORE_VALUE VARCHAR(4096) NOT NULL, DELTA_VALUE VARCHAR(4096) NOT NULL, AFTER_VALUE VARCHAR(4096) NOT NULL, PRIMARY KEY(TRANSACTION_ID, SEQUENCE_NO))");
                s.execute("CREATE MEMORY TABLE CARDPLATFORM_VALUE(ATTRIBUTE_ID VARCHAR(512) NOT NULL, OBJECT_ID VARCHAR(512) NOT NULL, GROUP_ID VARCHAR(256) NOT NULL, BOUNDARY_SERVICE_ID VARCHAR(512) NOT NULL, TRANSACTION_ID VARCHAR(128) NOT NULL, CURRENT_VALUE VARCHAR(4096) NOT NULL, PRIMARY KEY(ATTRIBUTE_ID, OBJECT_ID))");
                s.execute("CREATE MEMORY TABLE CARD_ACCOUNT(ACCOUNTID VARCHAR(50) NOT NULL, CUSTOMERID VARCHAR(50), PRODUCTCODE VARCHAR(50), GROUPID VARCHAR(50), STATUS VARCHAR(50), OPENEDON DATE, OPENINGREVISIONNO INTEGER, EXPIRESON DATE, LASTLIMITDECREASEON DATE, LIMITBEFOREDECREASE BIGINT, CREDITLIMIT BIGINT, CASHLIMIT BIGINT, SPP_VERSION BIGINT DEFAULT 0 NOT NULL, PRIMARY KEY(ACCOUNTID))");
                s.execute("CREATE MEMORY TABLE CARD_LINE(ACCOUNTID VARCHAR(50) NOT NULL, SPP_VERSION BIGINT DEFAULT 0 NOT NULL, PRIMARY KEY(ACCOUNTID))");
                s.execute("CREATE MEMORY TABLE CARD_DEVICE(CARDNUMBER VARCHAR(50) NOT NULL, ACCOUNTID VARCHAR(50), HOLDERNAME VARCHAR(50), ISSUEDON DATE, EXPIRESON DATE, STATUS VARCHAR(50), ACTIVATEDON DATE, SEQUENCE INTEGER, REPLACESCARD VARCHAR(50), SPP_VERSION BIGINT DEFAULT 0 NOT NULL, PRIMARY KEY(CARDNUMBER))");
                s.execute("CREATE MEMORY TABLE PENDING_AUTHORIZATION(AUTHID VARCHAR(50) NOT NULL, ACCOUNTID VARCHAR(50), CARDNUMBER VARCHAR(50), MERCHANTID VARCHAR(50), MERCHANTCATEGORY VARCHAR(50), AMOUNT BIGINT, CASH BOOLEAN, AUTHORIZEDON DATE, OUTCOME VARCHAR(50), REASON VARCHAR(50), RESPONSECODE VARCHAR(50), HELDAMOUNT BIGINT, HOLDSTATUS VARCHAR(50), EXPIRESON DATE, FRAUD BOOLEAN, SPP_VERSION BIGINT DEFAULT 0 NOT NULL, PRIMARY KEY(AUTHID))");
                s.execute("CREATE INDEX PA_ACC ON PENDING_AUTHORIZATION(ACCOUNTID)");
                s.execute("CREATE INDEX PA_HOLD ON PENDING_AUTHORIZATION(HOLDSTATUS)");
                s.execute("CREATE INDEX PA_EXP ON PENDING_AUTHORIZATION(EXPIRESON)");
                s.execute("CREATE INDEX PA_BYACC ON PENDING_AUTHORIZATION(ACCOUNTID)");
                s.execute("CREATE INDEX PA_BYDUE ON PENDING_AUTHORIZATION(HOLDSTATUS, EXPIRESON)");
                s.execute("INSERT INTO CARD_LINE(ACCOUNTID) VALUES ('A1')");
                s.execute("INSERT INTO CARDPLATFORM_VALUE VALUES ('CardLine.available','A1','g','b','t','1000000000000000'),('CardLine.held','A1','g','b','t','0')");
                c.commit();
            }
            var selPa = c.prepareStatement("select p.* from PENDING_AUTHORIZATION p where p.authId = ? order by p.authId");
            var selDev = c.prepareStatement("select p.* from CARD_DEVICE p where p.cardNumber = ? order by p.cardNumber");
            var selAcc = c.prepareStatement("select p.* from CARD_ACCOUNT p where p.accountId = ? order by p.accountId");
            var selLine = c.prepareStatement("select p.* from CARD_LINE p where p.accountId = ? order by p.accountId");
            var insPa = c.prepareStatement("insert into PENDING_AUTHORIZATION (authId, accountId, cardNumber, merchantId, merchantCategory, amount, cash, authorizedOn, outcome, reason, responseCode, heldAmount, holdStatus, expiresOn, fraud) values (?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?)");
            var lock = c.prepareStatement("select current_value from cardplatform_value where attribute_id = ? and object_id = ? for update");
            var jin = c.prepareStatement("insert into cardplatform_journal (transaction_id, boundary_service_id, status, sequence_no, group_id, attribute_id, object_id, before_value, delta_value, after_value) values (?, ?, ?, ?, ?, ?, ?, ?, ?, ?)");
            var upd1 = c.prepareStatement("update cardplatform_value set group_id = ?, boundary_service_id = ?, transaction_id = ?, current_value = ? where attribute_id = ? and object_id = ? and ? >= ?");
            var upd2 = c.prepareStatement("update cardplatform_value set group_id = ?, boundary_service_id = ?, transaction_id = ?, current_value = ? where attribute_id = ? and object_id = ?");
            int total = warm + n; long[] ns = new long[total];
            java.math.BigDecimal avail = new java.math.BigDecimal("1000000000000000"), held = java.math.BigDecimal.ZERO, amt = new java.math.BigDecimal("2500");
            java.sql.Date d1 = java.sql.Date.valueOf("2026-12-01"), d2 = java.sql.Date.valueOf("2026-12-08");
            for (int i = 0; i < total; i++) {
                long t0 = System.nanoTime();
                String id = "AU" + i, tx = UUID.randomUUID().toString();
                selPa.setString(1, id); try (var r = selPa.executeQuery()) { r.next(); }
                selDev.setString(1, "4111110000000013"); try (var r = selDev.executeQuery()) { r.next(); }
                selAcc.setString(1, "A1"); try (var r = selAcc.executeQuery()) { r.next(); }
                selLine.setString(1, "A1"); try (var r = selLine.executeQuery()) { r.next(); }
                insPa.setString(1, id); insPa.setString(2, "A1"); insPa.setString(3, "4111110000000013"); insPa.setNull(4, java.sql.Types.VARCHAR); insPa.setString(5, "5411");
                insPa.setLong(6, 2500); insPa.setBoolean(7, false); insPa.setDate(8, d1); insPa.setString(9, "APPROVED"); insPa.setString(10, "NONE"); insPa.setString(11, "00");
                insPa.setLong(12, 2500); insPa.setString(13, "OPEN"); insPa.setDate(14, d2); insPa.setBoolean(15, false); insPa.executeUpdate();
                lock.setString(1, "CardLine.available"); lock.setString(2, "A1"); try (var r = lock.executeQuery()) { r.next(); avail = new java.math.BigDecimal(r.getString(1)); }
                lock.setString(1, "CardLine.held"); try (var r = lock.executeQuery()) { r.next(); held = new java.math.BigDecimal(r.getString(1)); }
                java.math.BigDecimal na = avail.subtract(amt), nh = held.add(amt);
                jin.setString(1, tx); jin.setString(2, "cardDb"); jin.setString(3, "COMMITTED"); jin.setInt(4, 0); jin.setString(5, "placeHold"); jin.setString(6, "CardLine.available"); jin.setString(7, "A1");
                jin.setString(8, avail.toPlainString()); jin.setString(9, amt.negate().toPlainString()); jin.setString(10, na.toPlainString()); jin.executeUpdate();
                jin.setInt(4, 1); jin.setString(6, "CardLine.held"); jin.setString(8, held.toPlainString()); jin.setString(9, amt.toPlainString()); jin.setString(10, nh.toPlainString()); jin.executeUpdate();
                lock.setString(1, "CardLine.available"); try (var r = lock.executeQuery()) { r.next(); r.getString(1); }
                upd1.setString(1, "placeHold"); upd1.setString(2, "cardDb"); upd1.setString(3, tx); upd1.setString(4, na.toPlainString()); upd1.setString(5, "CardLine.available"); upd1.setString(6, "A1");
                upd1.setBigDecimal(7, na); upd1.setBigDecimal(8, java.math.BigDecimal.ZERO); upd1.executeUpdate();
                lock.setString(1, "CardLine.held"); try (var r = lock.executeQuery()) { r.next(); r.getString(1); }
                upd2.setString(1, "placeHold"); upd2.setString(2, "cardDb"); upd2.setString(3, tx); upd2.setString(4, nh.toPlainString()); upd2.setString(5, "CardLine.held"); upd2.setString(6, "A1"); upd2.executeUpdate();
                c.commit();
                ns[i] = System.nanoTime() - t0;
                avail = na; held = nh;
            }
            report("authorize-floor", ns, warm, n, block, 0, null);
        }
        System.exit(0);
    }

    static void report(String which, long[] ns, int warm, int n, int block, int bad, String firstBad) {
        int total = warm + n;
        StringBuilder roll = new StringBuilder();
        for (int s = 0; s + block <= total; s += block) {
            long[] b = Arrays.copyOfRange(ns, s, s + block); Arrays.sort(b);
            roll.append(s / block).append(':').append(b[block / 2] / 1000.0).append(' ');
        }
        System.out.println("ROLL " + which + " blockUs(median) " + roll);
        long[] w = Arrays.copyOfRange(ns, warm, total); long sum = 0; for (long x : w) sum += x;
        Arrays.sort(w);
        System.out.println("RESULT scenario=" + which + " warm=" + warm + " n=" + n + " mean_ns=" + (sum / n) + " median_ns=" + w[n / 2]
                + " p99_ns=" + w[(int) (n * 0.99)] + " failures=" + bad + (firstBad == null ? "" : " firstFailure=" + firstBad));
    }

    static Map<String, Object> participants(String which, int i) {
        return switch (which) {
            case "authorize" -> obj("pendingAuthorization", obj("authId", "AU" + i, "accountId", "A1", "cardNumber", "4111110000000013", "merchantCategory", "5411", "amount", bd("2500"), "cash", false, "authorizedOn", "2026-12-01"),
                    "card", obj("cardNumber", "4111110000000013"), "cardAccount", obj("accountId", "A1"));
            case "post" -> obj("cardTransaction", obj("txnId", "T" + i, "accountId", "A1", "cardNumber", "4111110000000013", "typeCode", "01", "categoryCode", "5411", "amount", bd("700"), "postedOn", "2026-12-02"),
                    "card", obj("cardNumber", "4111110000000013"), "cardAccount", obj("accountId", "A1"), "cardBalance", obj("accountId", "A1"), "networkSettlement", obj("networkId", "NET1"));
            default -> obj("payment", obj("paymentId", "P" + i, "accountId", "A1", "amount", bd("40000"), "receivedOn", "2026-12-05", "channel", "ACH"),
                    "paymentClearing", obj("clearingId", "MAIN"), "billingAccount", obj("accountId", "A1"), "billingTerms", obj("productCode", "GOLD"));
        };
    }
}
