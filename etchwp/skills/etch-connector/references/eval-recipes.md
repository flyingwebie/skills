# Eval Recipes — tested bodies for `etch-connector eval`

> Each recipe is a complete eval body (runs as an async function in bridge safe mode — `etch.*` + standard JS only, no `window`/`document`). Run with:
> `npx @digital-gravy/etch-connector eval -t <tab> -f <scratchpad>/script.js`
> None of these call `etch.saveAsync()` — saving happens only when the user explicitly asks (see `public-api.md`, persistence model). Wrap canvas work in the `etch.ai` presence pattern (see `connector-cli.md`).

## 0. Handshake / sanity check

```js
return {
  apiVersion: etch.apiVersion,
  version: etch.version,
  activePostId: etch.navigation.getActivePostId(),
  editingTemplate: etch.navigation.isEditingTemplate(),
};
```

## 1. Detect AutomaticCSS (authoritative)

The `acss` entry in `etch.skills.list()` exists **only when ACSS is installed** on the site. Sentinel `:root` variables are the secondary signal.

```js
let skills = null;
try { skills = etch.skills.list(); } catch (e) { /* registry unavailable — fall back to sentinels */ }
const acssSkill = skills?.find((s) => s.name === "acss") ?? null;
const vars = etch.styles.listVariables();
const sentinels = ["--space-m", "--radius", "--primary"].filter((v) => v in vars);

// The skills registry is AUTHORITATIVE: when it answers, sentinels don't get a vote.
// A non-ACSS theme can define --primary/--radius, so sentinels alone would false-positive.
const acssPresent = skills ? Boolean(acssSkill) : sentinels.length >= 2;
return {
  acssPresent,
  decidedBy: skills ? "skills-registry" : "sentinels",
  viaSkill: Boolean(acssSkill),
  skillMetadata: acssSkill?.metadata ?? null,       // may carry acss version info
  skillReferences: acssSkill?.references ?? [],
  sentinelsFound: sentinels,
  allSkills: skills?.map((s) => s.name) ?? null,
};
```

Follow-up when present — read Etch's own ACSS conventions and obey them:

```js
const acss = etch.skills.get("acss");
return { content: acss?.content ?? null, references: acss?.references ?? [] };
```

## 2. Read the current document structure

```js
const tree = etch.blocks.getTree();
const outline = (b, d = 0) => [
  `${"  ".repeat(d)}${b.type}${b.type === "etch/element" ? `<${b.tag}>` : ""} ${b.styles?.join(".") ?? ""} #${b.id}`,
  ...(b.children ?? []).flatMap((c) => outline(c, d + 1)),
];
return tree.flatMap((b) => outline(b)).join("\n");
```

## 3. Create a Section > Container scaffold (Etch's non-negotiable root pattern)

The section/container pair carries Etch's default layout styles — never hand-roll widths, side padding, or inter-section margins.

```js
const el = (tag, attributes = {}, children = [], name) => ({
  type: "etch/element", version: 1, tag, attributes,
  context: name ? { name, structureState: "open" } : {},
  children,
});
const text = (t) => ({ type: "etch/text", version: 1, context: {}, children: [], text: t });

const sectionId = etch.blocks.create(
  el("section", { "data-etch-element": "section" }, [
    el("div", { "data-etch-element": "container" }, [
      el("h2", {}, [text("Heading placeholder")]),
      el("p", {}, [text("Body placeholder")]),
    ], "Container"),
  ], "New Section")
);
return { sectionId };
// NOTE: classes cannot be authored in the JSON (attributes.class is silently
// dropped; styles is read-only). Add them afterwards — see recipe 4.
```

## 4. Add classes to created blocks (the only way classes work)

```js
const args = { sectionClass: "about-section", containerClass: "about-section__container" }; // adjust
const [sectionId] = etch.blocks.find({ attribute: "data-etch-element" }); // or use the id from recipe 3
const section = etch.blocks.getJson(sectionId);
etch.blocks.addClass(sectionId, args.sectionClass);
const container = section.children.find(
  (c) => c.type === "etch/element" && c.attributes?.["data-etch-element"] === "container"
);
if (container) etch.blocks.addClass(container.id, args.containerClass);
return { classed: [sectionId, container?.id] };
// ACSS mode: addClass each utility class too (e.g. "section--m", "grid--3").
// Existing class names re-link to their style records automatically.
```

## 5. Create/attach custom CSS (only when no ACSS utility covers it)

```js
// Buffered — visible immediately in the builder, persisted only on user-requested save.
const styleId = etch.styles.create(
  ".about-section__grid",
  "display: grid; grid-template-columns: repeat(auto-fit, minmax(var(--grid-min, 18rem), 1fr)); gap: var(--grid-gap);"
);
return { styleId };
// ACSS hard gate: every design value here must be an ACSS var(--token) — no hardcoded values.
```

## 6. Create a component with props

```js
const id = await etch.components.createAsync("Team Card"); // persists immediately
await etch.components.updateAsync(id, {
  description: "Card with photo, name, role",
  properties: [
    { name: "Name",  key: "name",  type: { primitive: "string" }, default: "Jane Doe" },
    { name: "Role",  key: "role",  type: { primitive: "string" }, default: "Designer" },
    { name: "Photo", key: "photo", type: { primitive: "string", specialized: "wpMediaId" } },
  ],
  blocks: [
    // Reminder: updateAsync({blocks}) requires styles: [] on every element block.
    { type: "etch/element", version: 1, tag: "article", attributes: {}, styles: [], context: {}, children: [
      { type: "etch/dynamic-image", version: 1, styles: [],
        attributes: { mediaId: "{props.photo}", useSrcSet: "true", alt: "{props.name}" },
        context: {}, children: [] },
      { type: "etch/element", version: 1, tag: "h3", attributes: {}, styles: [], context: {}, children: [
        { type: "etch/text", version: 1, context: {}, children: [], text: "{props.name}" } ] },
    ] },
  ],
});
return { componentId: id };
```

## 7. Place a component instance

```js
const args = { key: "TeamCard", parentId: null, props: { name: "Ada", role: "Engineer", photo: "10" } };
const def = etch.components.list().find((c) => c.key === args.key);
if (!def) throw new Error(`component ${args.key} not found`);
const instanceId = etch.blocks.create(
  { type: "etch/component", version: 1, componentId: def.id, attributes: args.props, context: {}, children: [] },
  args.parentId
);
return { instanceId };
// Media props take the numeric WP media ID as a string ("10"), never a URL.
```

## 8. Verify what you built (bridge-mode structural check)

```js
const args = { blockClass: "about-section", expectClasses: ["section--m"] };
const [id] = etch.blocks.find({ class: args.blockClass });
if (!id) return { ok: false, reason: `no block with class ${args.blockClass}` };
const missing = args.expectClasses.filter((c) => !etch.blocks.hasClass(id, c));
return { ok: missing.length === 0, missing };
```

For visual/computed verification use the CDP commands instead (Chrome started with `--remote-debugging-port=9222`):

```bash
npx @digital-gravy/etch-connector shot --cdp -t etch -s .about-section -o about.png
npx @digital-gravy/etch-connector computed --cdp -t etch -s .about-section --props padding-block,gap,max-width
# ACSS check: computed padding should equal the token's resolved value, not a hardcoded literal.
```

## 9. Undo a mistake

```js
if (etch.history.canUndo()) { etch.history.undo(); return "undone"; }
return "nothing to undo";
```

## 10. Save — ONLY on explicit user request

```js
await etch.saveAsync(); // persists buffered blocks/styles/loops
return "saved";
```
