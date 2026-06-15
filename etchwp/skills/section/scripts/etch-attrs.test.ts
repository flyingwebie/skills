import { test, expect } from "bun:test";
import { encodeContext, makeRef, generateAttrs } from "./etch-attrs";

// These two base64 strings are real Etch builder output supplied by the user.
// They are the contract this helper must reproduce exactly.
test("encodeContext reproduces Etch's exact bytes — Section", () => {
  expect(encodeContext("Section", "evm5ug8")).toBe(
    "eyJuYW1lIjoiU2VjdGlvbiIsInN0cnVjdHVyZVN0YXRlIjoib3BlbiIsInJlZiI6ImV2bTV1ZzgifQ==",
  );
});

test("encodeContext reproduces Etch's exact bytes — Container", () => {
  expect(encodeContext("Container", "xoqwptz")).toBe(
    "eyJuYW1lIjoiQ29udGFpbmVyIiwic3RydWN0dXJlU3RhdGUiOiJvcGVuIiwicmVmIjoieG9xd3B0eiJ9",
  );
});

test("makeRef returns 7-char [a-z0-9], unique within a run", () => {
  const used = new Set<string>();
  const refs = Array.from({ length: 1000 }, () => makeRef(used));
  for (const r of refs) expect(r).toMatch(/^[a-z0-9]{7}$/);
  expect(new Set(refs).size).toBe(refs.length);
});

test("generateAttrs round-trips: decode → {name, structureState:'open', ref}", () => {
  const spec = [
    { element: "section", name: "Section Hero" },
    { element: "container", name: "Container" },
  ];
  const lines = generateAttrs(spec);
  expect(lines.length).toBe(2);

  const refs = new Set<string>();
  lines.forEach((line, i) => {
    const element = line.match(/data-etch-element="([^"]+)"/)?.[1];
    const ctx = line.match(/data-etch-context="([^"]+)"/)?.[1];
    expect(element).toBe(spec[i].element);

    const decoded = JSON.parse(Buffer.from(ctx!, "base64").toString("utf8"));
    expect(decoded.name).toBe(spec[i].name);
    expect(decoded.structureState).toBe("open");
    expect(decoded.ref).toMatch(/^[a-z0-9]{7}$/);
    refs.add(decoded.ref);
  });
  expect(refs.size).toBe(2); // refs unique across the batch
});
