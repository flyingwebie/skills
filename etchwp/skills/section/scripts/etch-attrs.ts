#!/usr/bin/env bun
// etch-attrs.ts — generate Etch builder data attributes for elements.
//
// For each {element, name} it emits:
//   data-etch-element="<element>" data-etch-context="<base64>"
// where <base64> is the URL-unsafe standard base64 of the COMPACT JSON
//   {"name":"<name>","structureState":"open","ref":"<7-char id>"}
// with that exact key order (name, structureState, ref) — this reproduces
// Etch's own encoding byte-for-byte (verified against real builder output).
//
// Usage:
//   bun etch-attrs.ts '[{"element":"section","name":"Section Hero"},{"element":"container","name":"Container"}]'
//   echo '[...]' | bun etch-attrs.ts

const ALPHABET = "abcdefghijklmnopqrstuvwxyz0123456789";

export interface EtchNode {
  element: string;
  name: string;
}

/** 7-char [a-z0-9] ref, guaranteed unique within the given `used` set. */
export function makeRef(used: Set<string> = new Set()): string {
  let ref = "";
  do {
    ref = "";
    for (let i = 0; i < 7; i++) {
      ref += ALPHABET[Math.floor(Math.random() * ALPHABET.length)];
    }
  } while (used.has(ref));
  used.add(ref);
  return ref;
}

/** base64 of compact {name, structureState, ref} — key order is load-bearing. */
export function encodeContext(name: string, ref: string, structureState = "open"): string {
  const json = JSON.stringify({ name, structureState, ref });
  return Buffer.from(json, "utf8").toString("base64");
}

/** One attribute string per node, with unique refs across the whole batch. */
export function generateAttrs(spec: EtchNode[]): string[] {
  const used = new Set<string>();
  return spec.map(({ element, name }) => {
    const ref = makeRef(used);
    const ctx = encodeContext(name, ref);
    return `data-etch-element="${element}" data-etch-context="${ctx}"`;
  });
}

if (import.meta.main) {
  const raw = (process.argv[2] ?? (await Bun.stdin.text())).trim();
  if (!raw) {
    console.error('etch-attrs: no input. Pass a JSON array of {element, name} as an argument or via stdin.');
    process.exit(1);
  }
  let spec: unknown;
  try {
    spec = JSON.parse(raw);
  } catch {
    console.error("etch-attrs: invalid JSON input. Expected an array of {element, name}.");
    process.exit(1);
  }
  if (!Array.isArray(spec) || spec.some((n) => typeof n?.element !== "string" || typeof n?.name !== "string")) {
    console.error("etch-attrs: input must be a JSON array of {element: string, name: string}.");
    process.exit(1);
  }
  for (const line of generateAttrs(spec as EtchNode[])) console.log(line);
}
