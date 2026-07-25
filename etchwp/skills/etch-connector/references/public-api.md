# Etch Public API (`etch.*`) — Condensed Reference

> Distilled from https://docs.etchwp.com/public-api/* (scraped 2026-07-25). Contract version `0.x` — experimental; prefer feature detection (`typeof etch.blocks.someMethod === "function"`) over version checks. Full pages live in `../../../docs/etchwp-docs.md` (`_public-api_*` sections).
> In bridge mode reference `etch.*` directly (no `window`). Every mutation routes through the builder's guarded paths, so undo/redo keeps working.

## Persistence model — the one rule that loses data when you get it wrong

| Namespaces | Persistence |
|---|---|
| `etch.blocks`, `etch.styles`, `etch.loops` | **Buffered** in the editor — reach the DB only via `await etch.saveAsync()` (same save as the UI) |
| `etch.stylesheets`, `etch.components`, `etch.fields` | Every mutating method is `*Async` and **persists immediately** |

**NEVER call `etch.saveAsync()` (or otherwise persist) unless the user explicitly asks to save.** Authored changes stay live in the builder until then — tell the user their changes are unsaved and let them decide.

## Errors

All API errors are `EtchApiError` with a machine-readable `code`: `BLOCK_NOT_FOUND`, `WRONG_BLOCK_TYPE`, `READONLY`, `INVALID_ARGUMENT`, `LOOP_NOT_FOUND`, `STYLE_NOT_FOUND`, `STYLESHEET_NOT_FOUND`, `COMPONENT_NOT_FOUND`, `POST_NOT_FOUND`, `OPERATION_FAILED`, `NOT_AVAILABLE`.

## etch.blocks — the core

Read/select: `select(id)`, `deselect()`, `getSelectedId()`, `getJson(id)` (block + subtree with `id`/`parentId`), `getTree()` (whole document), `find({type?, class?, attribute?})` → ids.

Mutate: `create(json, parentId?, index?)` → id, `delete(id)`, `duplicate(id)` → id, `move(id, newParentId, index?)`, `replace(id, json)` → id, `update(id, {name?, hidden?, attributes?, text?})`, `copy(id)` → CopyObject, `pasteAsync(payload, targetId?, index?)` → id.

Text/attrs/classes: `setText(id, text)` (text blocks), `rename(id, name)`, `get/set/removeAttribute(id, key, value?)`, `addClass(id, cls)`, `removeClass(id, cls)`, `hasClass(id, cls)`.

Rules that break silently if ignored:
- **Classes are the read-only `styles` array, not an attribute.** `attributes.class` in authored JSON is silently dropped; `styles` is rejected on authoring. Assign classes with `etch.blocks.addClass()` — an existing class name re-links to its style record automatically (styling preserved).
- Parent/child validity is enforced: text block, void element (`img`), or text container given a block-level child → `WRONG_BLOCK_TYPE` (applies to `create`, `move`, indexed `pasteAsync`).
- Component instance props ARE its `attributes`: set at `create()`/`replace()`, or `etch.blocks.update(instanceId, { attributes: { image: "10" } })`.
- Editing a component's internal tree: `enterComponentEditMode()` → mutate → `saveComponentEditModeAsync()` → `exitComponentEditMode()`.
- `copy()`/`pasteAsync()` bundle referenced styles/loops/components and re-map them on paste — no clipboard involved; the CopyObject is plain JSON you can store.

### Block JSON (authoring union, discriminated on `type`)

Common: `{ type, version: 1, context: {name?, structureState?, hidden?}, children: [], script?, options? }`.
Variants: `etch/text {text}` · `etch/element {tag, attributes}` · `etch/dynamic-element {attributes}` (tag in `attributes.tag`) · `etch/dynamic-image {attributes}` (`mediaId`, `useSrcSet`, `maximumSize`) · `etch/svg {attributes}` (`src`, `stripColors`) · `etch/loop {itemId, target?, indexId?, loopId?, loopParams?}` · `etch/condition {conditionString}` · `etch/component {componentId, attributes}` · `etch/slot-content {slotName}` · `etch/slot-placeholder {slotName}` · `etch/post-content` · `etch/raw-html {content, unsafe}` · `etch/passthrough {gutenbergBlock}`.

Authoring conventions (from the connector manual — the builder won't render otherwise):
- **Sections**: top-level section = element `tag:"section"` with `data-etch-element="section"`, containing exactly ONE `div` with `data-etch-element="container"`; all content goes inside the container. The pair carries Etch's default layout styles (section spacing, gutter, constrained centered width) — do NOT hand-roll wrapper widths/max-widths/side padding.
- **Images**: ALWAYS `etch/dynamic-image`, never `etch/element` with `tag:"img"`. Bind by WP media ID: `attributes: { mediaId: "{props.image}", useSrcSet: "true", alt: "…" }`. The backing component prop must be `{ primitive: "string", specialized: "wpMediaId" }` (`"image"` is the URL picker — wrong for mediaId). No `etch.media` API — resolve URL → id via WP REST: `curl 'http://<site>/?rest_route=/wp/v2/media&per_page=100&_fields=id,source_url'`.
- `updateAsync({ blocks })` on components requires `styles: []` on every element block (validation differs from `blocks.create()`, which omits `styles` entirely).

## etch.styles — CSS rules + :root variables (buffered)

Rules: `list({type?})` → `[{id, selector, type, css}]`, `create(selector, css?)` → id, `update(id, {selector?, css?})`, `delete(id)`. The `id` from `create()` is what `blocks.addClass()` links to (class names also re-link automatically).
Variables: `listVariables(collection?)` → `{"--name": "value"}`, `getVariable(name, collection?)`, `setVariable(name, value, collection?)`, `removeVariable(name, collection?)`.

## etch.stylesheets — global stylesheets (persists immediately)

`list()`, `get(id)`, `createAsync({name, css, type?})` → id, `updateAsync(id, patch)`, `appendAsync(id, css)`, `deleteAsync(id)`. Custom media: `listCustomMedia()`, `addCustomMediaAsync(name, query)`. `type`: `"default" | "@custom-media"`.

## etch.components — definitions (persists immediately)

`list()` → summaries `{id, name, key (PascalCase), description?, properties}`, `getJson(id)` (+ `blocks` tree), `createAsync(name)` → numeric id, `updateAsync(id, {name?, key?, description?, properties?, blocks?})`, `deleteAsync(id)`.
Properties are discriminated on `type.primitive` (+ optional `type.specialized`): string (`color|url|image|select|array|wpMediaId|condition`), number (reserved), boolean, object (`group` = nested), array (`class` = CSS class list, `repeater` = repeated rows). Select options via `options: []` or `selectOptionsString` ("Label : Value" per line).

## etch.loops — data sources (buffered)

`getAll()`, `add({key, name, global, config})` → id, `update(id, loop)`, `delete(id)`, `findLoop(query)`, `setForBlock(blockId, {loopId?, target?, itemId?, indexId?, loopParams?})`.
`config`: `{type:"wp-query"|"main-query", args: WpQueryArgs}` · `{type:"wp-terms"|"wp-users", args}` · `{type:"json", data: [...]}`. `WpQueryArgs` mirrors WP_Query (open-ended; `post_type`, `posts_per_page`, `orderby`, `order`, `tax_query`, `meta_query`, `s`, …).

## etch.fields — custom fields (persists immediately)

Groups: `listGroupsAsync()`, `getGroupAsync(id)`, `createGroupAsync({label, fields, assigned_to})` → id, `updateGroupAsync`, `deleteGroupAsync`. `assigned_to`: `{post_types|post_ids|taxonomies, op:"isIn"|"isNotIn"}`.
Fields: `addFieldAsync(groupId, {label, key, type, required?})`, `updateFieldAsync`, `removeFieldAsync`. Types: `text|textarea|number|boolean|…`.
Values: `getValuesAsync(postId)`, `getValueAsync(postId, key)`, `setValueAsync(postId, key, value)`, `setValuesAsync(postId, {...})`, `deleteValueAsync(postId, key)`.

## etch.navigation — move around the builder

`goTo("builder"|"templates"|"content-hub"|"style-manager"|"loop-manager"|"asset-manager")`, `getCurrentPlace()`, `getPlaces()`, `openPostAsync(postId)`, `openTemplateAsync(templateId)`, `getActivePostId()`, `isEditingTemplate()`, `listPostsAsync(postType?)`, `listTemplatesAsync()`.

## etch.skills — bundled read-only authoring guides (synchronous)

`list()` → `[{name, description, metadata, references}]`, `get(name)` → + `content` (SKILL.md body), `getReference(name, file)` → markdown. Unknown names return `undefined` (no throw).
**Runtime-dependent set: the `acss` skill is listed only when Automatic.css is installed on the site** — this is the authoritative connected-mode ACSS detection. When present, read `etch.skills.get("acss")` and follow its conventions (progressive disclosure: `list()` → `get()` → `getReference()` only as needed).

## etch.ui / etch.history

`ui`: `get/set/toggleColorScheme()`, `isInterfaceHidden()`, `setInterfaceHidden()`, `toggleInterface()`, `exitToWordPress()`.
`history`: `undo()`, `redo()`, `canUndo()`, `canRedo()` — scripted mutations participate in undo/redo automatically.

## Top-level

`etch.saveAsync(): Promise<void>` (see persistence rule above) · `etch.apiVersion` (contract, "0.x") · `etch.version` (product) · `etch.ai` (presence overlay — see `connector-cli.md`).
