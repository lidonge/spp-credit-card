/* Validation uses the pinned spec currently loaded in Swagger UI. */
window.BianSchema = (function () {
  // BIAN 14.0 uses format labels such as Text and DataType as annotations.
  const ajv = new window.ajv7({ allErrors: true, strict: false, validateFormats: false });
  const validators = new WeakMap();
  const documents = new WeakMap();
  const jsonMedia = /^(?:application\/json|[^/]+\/[^/]+\+json)$/;

  function resolve(spec, entry) {
    const seen = new Set();
    while (entry?.$ref) {
      const ref = entry.$ref;
      if (!ref.startsWith("#/") || seen.has(ref)) throw new Error("Unsupported reference " + ref);
      seen.add(ref);
      entry = ref.slice(2).split("/").reduce((node, segment) =>
        node?.[decodeURIComponent(segment).replace(/~1/g, "/").replace(/~0/g, "~")], spec);
      if (!entry) throw new Error("Missing reference " + ref);
    }
    return entry;
  }

  function validator(spec, schema) {
    if (!validators.has(spec)) validators.set(spec, new Map());
    const cache = validators.get(spec);
    if (!cache.has(schema)) {
      // Definitions stay at their original JSON pointers, including recursive references.
      cache.set(schema, ajv.compile({ components: spec.components, allOf: [schema] }));
    }
    return cache.get(schema);
  }

  function check(props) {
    const { response, path, method, specSelectors } = props;
    const status = String(response.get("status"));
    if (!/^\d{3}$/.test(status)) return { state: "unavailable", detail: "No HTTP response received." };

    const immutableSpec = specSelectors.specJson();
    // Cache the plain document with the immutable spec as its key.
    if (!documents.has(immutableSpec)) documents.set(immutableSpec, immutableSpec.toJS());
    const spec = documents.get(immutableSpec);
    const responses = spec.paths?.[path]?.[method]?.responses || {};
    const entry = resolve(spec, responses[status] || responses[status[0] + "XX"] || responses.default);
    if (!entry) return { state: "unavailable", detail: "HTTP " + status + " has no response schema." };

    const headers = response.get("headers")?.toJS() || {};
    const contentType = Object.entries(headers).find(([name]) => name.toLowerCase() === "content-type")?.[1];
    const media = String(contentType || "").split(";")[0].trim().toLowerCase();
    const content = entry.content || {};
    const declared = Object.keys(content);
    const matched = [media, media.split("/")[0] + "/*", "*/*"].find((type) =>
      Object.hasOwn(content, type));
    const jsonTypes = declared.filter((type) => jsonMedia.test(type));
    const selected = matched || (jsonTypes.length === 1 ? jsonTypes[0] : undefined);
    const schema = content[selected]?.schema;
    if (!schema) {
      return { state: "unavailable", detail: "No body schema for " + (media || "this response") + "." };
    }

    const notes = matched ? [] : ["Expected " + selected + ", received " + (media || "no Content-Type") + "."];
    let body = response.get("text");
    if (jsonMedia.test(media) || jsonMedia.test(selected)) {
      try {
        body = JSON.parse(body);
      } catch {
        return { state: "invalid", detail: "The response body is not valid JSON.", notes };
      }
    }
    const validate = validator(spec, schema);
    if (validate(body)) return { state: "valid", notes };
    const errors = validate.errors.slice(0, 8).map(({ instancePath, message }) => (instancePath || "/") + " " + message);
    if (validate.errors.length > errors.length) errors.push("More schema errors in this response.");
    return { state: "invalid", notes: [...notes, ...errors] };
  }

  function validateRequest(spec, operation, body) {
    const request = resolve(spec, operation.requestBody);
    const schema = request?.content?.["application/json"]?.schema;
    return !schema || validator(spec, schema)(body);
  }

  function plugin({ React }) {
    const h = React.createElement;
    return {
      wrapComponents: {
        liveResponse: (Original) => (props) => {
          let result;
          try {
            result = check(props);
          } catch (error) {
            result = { state: "unavailable", detail: error.message };
          }
          return h(React.Fragment, null,
            h("div", { className: "bian-schema-result", role: "status" },
              h("strong", { className: "bian-schema-badge " + result.state },
                "BIAN 14.0 schema: " + result.state),
              result.detail && h("p", null, result.detail),
              result.notes?.length ? h("ul", null, result.notes.map((note, index) =>
                h("li", { key: index }, note))) : null),
            h(Original, props));
        }
      }
    };
  }

  return { plugin, validateRequest };
})();
