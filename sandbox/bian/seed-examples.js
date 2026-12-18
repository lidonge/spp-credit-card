const seedStatus = document.getElementById("seed-status");
const seedRecords = document.getElementById("seed-records");
const seedExamples = document.getElementById("seed-examples");
const seedDomain = document.getElementById("seed-domain");
const seedRequests = document.getElementById("seed-requests");

function element(tag, text) {
  const node = document.createElement(tag);
  node.textContent = text;
  return node;
}

function queryString(request) {
  return request.query ? "?" + new URLSearchParams(request.query) : "";
}

function showSeedRequests(requests) {
  seedRequests.replaceChildren();
  for (const request of requests) {
    if (request.path.split("/")[1] !== seedDomain.value) continue;
    const item = document.createElement("details");
    item.append(element("summary", `${request.operationId} · ${request.method} ${request.path}${queryString(request)}`));
    const inputs = Object.fromEntries(
      request.template.split("/").flatMap((segment, index) =>
        segment.startsWith("{") ? [[segment.slice(1, -1), request.path.split("/")[index]]] : []
      )
    );
    Object.assign(inputs, request.query);
    if (Object.keys(inputs).length) {
      item.append(element("p", Object.entries(inputs).map(([name, value]) => `${name} = ${value}`).join(" · ")));
    }
    if (Object.hasOwn(request, "body")) {
      item.append(element("pre", JSON.stringify(request.body, null, 2)));
    }
    seedRequests.append(item);
  }
}

async function loadSeedExamples() {
  try {
    const response = await fetch("seed-examples.json", { cache: "no-store" });
    if (!response.ok) throw new Error(`HTTP ${response.status}`);
    const requests = await response.json();
    const records = [
      ["Party", "GET", "/PartyReferenceDataDirectory/{partyreferencedatadirectoryid}/Retrieve"],
      ["Card account", "GET", "/CreditCard/{creditcardid}/Retrieve"],
      ["Issued device", "GET", "/CreditCard/{creditcardid}/IssuedDevice/{issueddeviceid}/Retrieve", "issueddeviceid"],
      ["Device for activation", "PUT", "/CreditCard/{creditcardid}/IssuedDevice/{issueddeviceid}/Request", "issueddeviceid"],
      ["Device for status reporting", "PUT", "/IssuedDeviceTracking/{issueddevicetrackingid}/InternalNotification/{internalnotificationid}/Capture"],
      ["Repayment", "GET", "/CreditCard/{creditcardid}/Repayment/{repaymentid}/Retrieve", "repaymentid"],
      ["Billing statement", "PUT", "/CreditCard/{creditcardid}/Billing/{billingid}/Update", "billingid"],
      ["Dispute", "GET", "/CardCase/{cardcaseid}/Retrieve"],
      ["Product", "GET", "/ProductDirectory/{productdirectoryid}/Retrieve"],
    ];
    for (const [label, method, template, parameter] of records) {
      const request = requests.find(example => example.template === template && example.method === method);
      if (!request) continue;
      const index = parameter ? template.split("/").indexOf(`{${parameter}}`) : 2;
      const id = request.path.split("/")[index];
      const value = document.createElement("dd");
      if (method === "GET") {
        const link = element("a", id);
        link.href = "." + request.path + queryString(request);
        value.append(link);
      } else {
        value.append(element("code", id));
      }
      seedRecords.append(element("dt", label), value);
    }
    const domains = [...new Set(requests.map(request => request.path.split("/")[1]))].sort();
    for (const domain of domains) seedDomain.add(new Option(domain, domain));
    seedDomain.value = domains.includes("PartyReferenceDataDirectory") ? "PartyReferenceDataDirectory" : domains[0];
    seedDomain.addEventListener("change", () => showSeedRequests(requests));
    showSeedRequests(requests);
    seedStatus.textContent = `${requests.length} request examples are ready.`;
    seedRecords.hidden = false;
    seedExamples.hidden = false;
  } catch {
    seedStatus.textContent = "Seed data is temporarily unavailable. Reload after the sandbox starts.";
  }
}

loadSeedExamples();
