# Admin Components & Conventions

## Page & Layout Components

- **Navbar**: Unified, no variant props. 10 links + Projects dropdown. Receives `company` and `services` (filtered by `isProjectType !== false`) props from layout.
- **Footer**: 5-column grid + service areas bar. Custom SVG icons for non-lucide platforms. Receives `company`, `socialLinks`, `services` (filtered by `showOnServicesPage !== false`), `areas` props from layout.
- **Page components** (`components/pages/`): All `'use client'`. Receive `locale` and `company` props. Do NOT render Navbar or Footer.
- **Root layout** (`app/layout.tsx`): Pass-through that exports `metadata` and `viewport`. Does not render `<html>/<body>` — delegates to locale layout.
- **Locale layout** (`app/[locale]/layout.tsx`): Server Component with `<html lang={locale}>` and `<body>`, fetches shared data via `Promise.all`, renders Navbar/Footer.
- **Admin** (`app/admin/`): Auth-protected dashboard with CRUD for 14 content types. Mobile-responsive via `admin-responsive.css`.

## Admin Form Components

- **ImagePairEditor** (`components/admin/ImagePairEditor.tsx`): Visual editor for before/after image pairs with collapsible SEO metadata. Shows first 3 pairs (`COLLAPSE_THRESHOLD = 3`) with "Show All (N)" toggle; hidden form inputs always render for ALL pairs. Drag-and-drop upload with gold spinner. Accepts optional `slug` prop for SEO-friendly naming. Uses `pairsRef` pattern for async upload gap. Shared `parseImagePairs()` in `lib/admin/form-utils.ts`. Each pair includes optional `beforeVideoUrl`/`afterVideoUrl` fields rendered via compact `VideoUrlInput` components below the image zones.
- **ImageUrlInput** (`components/admin/ImageUrlInput.tsx`): URL input with drag-and-drop upload, image preview. SEO-friendly naming (`{slug}-{imageRole}-{ts}.{ext}`). Detached file picker to bypass `<fieldset disabled>`.
- **VideoUrlInput** (`components/admin/VideoUrlInput.tsx`): Same pattern as ImageUrlInput but for video files. Accepts MP4/WebM/MOV via `VIDEO_ACCEPT` constant (max 1 GB). Shows `<video controls preload="metadata">` preview. Uses `uploadVideoDirect()`. Supports `onChange` callback for controlled mode and `compact` prop for smaller UI when embedded inside other editors (e.g., ImagePairEditor). Used by CompanyForm (hero video), ProjectForm (hero video), SiteForm (hero video), and ImagePairEditor (before/after video per pair).
- **BilingualInput** (`components/admin/BilingualInput.tsx`): Dual-mode bilingual text input with EN/ZH flag labels. Optional `maxLength` with color-coded counter (gray < 80%, gold 80-100%, red at limit). SEO field limits: metaTitle=70, metaDescription=155, focusKeyword=50.
- **BilingualTextarea** (`components/admin/BilingualTextarea.tsx`): Dual-mode bilingual textarea. Controlled mode (`valueEn`/`onChangeEn`) for AI-populated fields, uncontrolled mode (`defaultValueEn`/`defaultValueZh`).
- **SearchableSelect**: Type-to-filter dropdown with keyboard navigation and ARIA — used for related project in BlogPostForm and linked site in ProjectForm.
- **FormField**: Label + input wrapper with optional tooltip.

## Toast & Form State

- **ToastProvider**: Context-based toasts: `'success'` (green), `'error'` (red), `'warning'` (gold). Auto-dismisses 4s. Global `unhandledrejection` listener.
- **useFormToast**: Watches `useActionState` state changes → fires toasts. Shows bilingual warning on `state.renamedSlug`.

## Media Upload (Presigned S3 URL Flow)

All admin uploads use presigned S3 URLs, uploading directly from the browser to storage (originally to bypass Vercel's body size limit — historical rationale; prod is self-hosted since mid-2026, but the direct-to-storage design is retained):
1. Client calls `uploadImageDirect()` or `uploadVideoDirect()` (`lib/admin/upload-client.ts`)
2. Requests presigned PUT URL from `POST /admin/api/upload`
3. Uploads directly from browser to S3

API route validates auth, file metadata. Images: max 50 MB, JPEG/PNG/WebP/SVG/GIF. Video: max 1 GB, MP4/WebM/MOV. `customKey` sanitized server-side. Presigned URLs expire after 10 minutes (images) or 60 minutes (video). `ContentLength` is omitted from presigned URLs to avoid R2 signature mismatches.

**S3 client** (`lib/admin/s3.ts`): Singleton with `requestChecksumCalculation: 'WHEN_REQUIRED'` (R2 rejects CRC32 on presigned URLs). Exports `deleteS3Object(publicUrl)` for cleaning up replaced uploads. Shared constants in `lib/admin/upload-constants.ts`.

## Batch Upload

`app/admin/(dashboard)/batch-upload/`: ZIP upload that auto-creates sites, projects, image pairs, external products, and blog posts. Uses a **client-orchestrated** architecture where the browser handles ZIP extraction and image uploads, calling small server endpoints for AI metadata, DB saves, and blog generation. No single server call exceeds ~15s, avoiding Vercel timeout issues.

**Two modes:**
- **Sites** (whole-house with site containers)
- **Standalone** (individual projects under `STANDALONE_SITE_SLUG`)

**Client-orchestrated pipeline:**
1. **Extract** — Browser extracts ZIP via `extractZipInBrowser()` (`client-zip-extractor.ts`), producing a `ClientManifest` + `imageDataMap`
2. **Upload** — Browser uploads images directly to S3 via presigned URLs (`presign-batch/` endpoint, batches of 20). Per-image retry (3 attempts). S3 keys generated client-side with timestamp + random component
3. **Generate** — Browser calls `generate-metadata/` per entity for AI metadata (`SiteDescription` or `ProjectDescription`). Failures use fallback metadata
4. **Save** — Browser calls `save-site/` (sites mode) or `save-standalone-projects/` (standalone mode, batches of 5) to persist to DB
5. **Blog** (optional) — Browser calls `generate-blog/` per entity

**Pipeline phase decomposition** (`BatchUploadClient.tsx`): `handleSubmit` orchestrates calls to extracted phase functions (`uploadImages()`, `generateMetadata()`, `saveEntities()`, `generateBlogs()`) sharing state via `PipelineCtx` interface. Guarded React state setters prevent updates after unmount. Fire-and-forget `patchJob()` updates server for polling compatibility.

**Folder name handling in AI prompts:** Root-level folder names (e.g., "1171-van") are excluded from AI prompts when `notes.txt` exists, since they are often internal codes. Sub-folder names (e.g., "Kitchen", "Bathroom") are always included as useful context for service type detection. Without notes, the folder name is used as the only context. The ZIP filename is **not** sent to the AI (since 2026-12-10 — the old `Reference/PO number: <zip name>` hint made the model write "26-76" into titles/slugs); only its PO token is used, for scrubbing and for the PO Number field. If the AI title was nothing but a PO ("26-76", "PO-8171"), the scrub leaves it empty and the same-language fallback title is used instead, so titles and alt texts are never blank. The notes help text tells staff PO numbers are internal only.

**Unsupported image formats:** HEIC, HEIF, TIFF, BMP, and RAW files are detected during ZIP parsing and tracked in a `skippedFiles` array. A warning is surfaced in the job results listing up to 10 skipped filenames (with "and N more" for overflow).

**ZIP structure:**
- Sites mode: nested (top folder = site, subfolders = projects), single-folder, or flat layout
- Standalone mode: each top-level folder = project (subfolders flattened)
- Before/after pairing: hyphens or spaces, case-insensitive
- Company photo naming (since 2026-12-10, `lib/batch/photo-naming.ts`): `YY-PO <scope> <N><A|B>` — e.g. `26-76 Kitchen 1A.jpg` (A = after / 施工后) and `26-76 Kitchen 1B.jpg` (B = before / 施工前). Paired by **scope + N** (scope compared case-insensitively, runs of space/`_`/`-` collapsed), so `Kitchen 1A` and `Bathroom 1A` in one folder don't collide. **Only `A` (after) and `B` (before) pair; any other letter (e.g. `26-76 Kitchen 1C.jpg`) is uploaded as a single standalone after photo.** Old `before-N`/`after-N` naming still works unchanged. Pair order: legacy pairs (index = N), then company pairs (scope first-seen, then N; sequential indices), then standalone images
- **PO number kept out of public URLs:** S3 keys for company-format files are built from scope + `before`/`after` + N only (`{slug}-{scope}-{before|after}-{N}-{ts}{rand}-{seq}.{ext}`), never from the raw filename; a leading `YY-PO` token is also stripped from any other filename and from the folder-derived slug prefix (`buildKeyStem()`)
- **PO number kept out of AI prompts and titles:** site/project folder names keep their raw value for lookups (notes/products, service detection, error messages), but `publicFolderName()` strips the leading `YY-PO` before the name enters the AI metadata prompt, the fallback site title, or the fallback slug. A folder named only `26-76` gets no name in the prompt and the generic "Whole House Renovation / 全屋装修" fallback title — never an empty title
- **PO number scrubbed from AI output** (`lib/batch/po-sanitize.ts`): every public field (slug, titles, descriptions, challenge/solution, badge, excerpt, meta title/description, keywords, city) in EN and ZH, and the before/after alt texts, are scrubbed after the AI review step (`optimizeProjectDescription` / `optimizeSiteDescription`) and again before the DB write (`saveProjectFromUrls`, `save-site`). Removes labelled POs (`PO 26-76`, `PO#1234`, `PO编号：8171`, `采购单号`/`订单号`) and the exact PO tokens of this upload (ZIP/folder/notes/AI poNumber) everywhere; titles/slugs/alt text additionally lose any bare `NN-NNNN` token. Years, dates, phone numbers, prices and unit ranges (`10-12 weeks`) are kept. Prompts carry `NO_PO_IN_PUBLIC_TEXT_RULE`
- **PO Number field** stores only the PO: AI-extracted value (as-is, trimmed to the `YY-PO` token if it starts with one) → `YY-PO` token of the ZIP name → of the folder name → empty. `26-76 Bathroom.zip` → `26-76`; `PO-8171` → `PO-8171`; `2828-van` / `Kitchen reno` → empty (previously the whole ZIP basename was stored)
- `hero.jpg` → hero image; `product-N.jpg` → matched to `products.txt`
- Products files: `URL | Label EN | Label ZH` with `#` comments

**AI schema resilience:** `ProjectDescriptionSchema` and `SiteDescriptionSchema` use `.default('')` for all non-critical fields (SEO, badge, excerpt, etc.). Core fields (`slug`, `titleEn/Zh`, `descriptionEn/Zh`) remain required. This prevents ZodError when GPT-4o-mini omits optional fields from the JSON response. AI metadata failures are logged via `console.error` in `generateProjectMetadata()` / `generateSiteMetadata()`. Empty SEO fields are auto-derived from title/description by `fillMissingSeoFields()` (runs in both `validateProjectDescription` and `optimizeSiteDescription`).

**Stale detection:** `STALE_PROCESSING_MS` (15 min), `STALE_PENDING_MS` (30 min). Stale status is persisted to DB on detection. Timeout errors use `__TIMEOUT_*__` markers resolved client-side.

**API endpoints** (`api/[jobId]/`):
- `presign-batch/` — Batch presigned S3 URLs (up to `PRESIGN_BATCH_SIZE=20`). S3 key validation: character allowlist regex, prefix check, extension check
- `generate-metadata/` — Per-entity AI metadata. Validates `folderName` type/length
- `save-site/` — Save site + child projects. Validates project item shapes. Batched image pair inserts
- `save-standalone-projects/` — Save standalone projects (max 20 items). Uses `ensureStandaloneSite()`
- `generate-blog/` — Per-entity blog generation
- `PATCH [jobId]/` — Client-driven progress updates. Validates numeric fields, dates, UUID arrays

## AI Features

- **AIContentEditor**: Tabbed blog content editor (paste/EN/ZH tabs), AI optimization via GPT-4o, DOMPurify for preview, zod validation.
- **AIFieldGenerator\<T\>**: Generic component (notes textarea + generate button). `AIProjectGenerator` and `AISiteGenerator` are thin wrappers. Generates service type, slug, titles, descriptions, badges, excerpts, PO number, budget, duration, space type, service scopes, and SEO metadata from freeform notes. Slugs are descriptive. Positioned at top of forms. The admin action (`optimizeProjectDescriptionAction`) loads available service types from DB via `getServiceTypeMap()` and passes all deduplicated scopes (`ALL_SCOPES` from `lib/admin/constants.ts`) to `optimizeProjectDescription()`. Output is validated by a hybrid pipeline (programmatic scope/serviceType/slug/SEO-fallback checks + lightweight AI review with dynamic valid-types prompt) inside `optimizeProjectDescription()` — see architecture doc for details. `ProjectForm.handleAIGenerate` applies all AI fields including `selectedScopes` (resolved to en/zh pairs via `SCOPE_EN_TO_ZH`).
- **AI blog generation** (`lib/ai/blog-generator.ts`): Generates bilingual case study blog posts from project/site data via GPT-4o. Validates with Zod, truncates SEO fields, sanitizes/deduplicates slugs. Triggered from admin site detail page.
- **AI social posts** (`lib/ai/social-post-generator.ts`): Bilingual content for Instagram, Facebook, Xiaohongshu. WAI-ARIA Tabs for platform switching. Image picker from source entity. `StatusCell` uses optimistic state with error rollback.

## Reusable Admin Components

- **Tooltip**: Hover help icons.
- **DragHandleIcon**: 6-dot drag indicator SVG.
- **ConfirmDialog**: Native `<dialog>`, focus trap, `variant` prop (`'danger'` or `'warning'`), `items` list prop.
- **AdminPageHeader**: Bilingual title, single/multiple actions, optional `backHref`.
- **ToggleButton**: Bilingual Yes/No toggle with pending state.
- **DataTable**: Sortable/searchable with pagination, `dragReorder` prop for row reordering.

## House Stack UI

Unified site/project management. Roof = site, floors = project layers. Drag-and-drop reordering, keyboard nav (Alt+Up/Down), inline delete. Supports `?project=<id>` deep-linking and `?new`.

## Admin Layout & Navigation

- **AdminLocaleProvider**: Client-side locale + sidebar state. TopBar: EN/ZH switcher, hamburger (mobile), logout with ConfirmDialog. Persists in localStorage.
- **DashboardShell**: Sidebar drawer (slide-out mobile, always visible desktop). `admin-responsive.css` overrides at 768px.
- **Sidebar**: 4 collapsible groups (Portfolio, Content, CRM, Settings) + Dashboard link. State persists in localStorage. Full ARIA accessibility.
- **Dashboard**: 4 grouped stat sections with lucide-react icons. Red notification dot for new contacts.

## Admin Patterns

- **Pre-save warnings**: `ProjectForm`, `SiteForm`, `BlogPostForm` check empty optional fields → `ConfirmDialog` with `variant="warning"`.
- **Collapsible list sections**: First 3 items shown, "Show All (N)" toggle. Hidden inputs always render. Used by ServiceForm for both tags and benefits sections.
- **Service visibility flags**: ServiceForm includes a "Visibility" `FormField` with two labeled checkboxes (`showOnServicesPage`, `isProjectType`) using bilingual translation keys. Server actions parse via `formData.get('name') === 'on'`.
- **List page pattern**: Edit (`GOLD`) + Delete (`ERROR`) actions, `ConfirmDialog` via `deleteId` state.
- **Batch operations** (Contacts): Checkbox column + "Select All" in `DataTable.headerAction`. Batch action bar appears on selection with count, select/deselect toggle, status dropdown, and delete button. `effectiveSelectedIds` (synchronous `useMemo`) prunes selection against current filter to prevent stale IDs. `ConfirmDialog` lists item names via `items` prop. Server actions use `inArray()` with `MAX_BATCH_SIZE = 100` and full UUID validation.
- **Landing page previews**: FAQs, Services, Areas, Badges, Designs, Partners, About pages include homepage-mirroring preview sections.
- **CompanyForm sections**: 4 labeled groups (Business Info, Location, Legal, Marketing). Includes `VideoUrlInput` for hero video and `ImageUrlInput` for hero poster image below the logo field. Save action deletes replaced S3 objects via `deleteS3Object()` (fire-and-forget).
- **Slug validation**: `isValidSlug()` rejects consecutive hyphens. Regex: `/^[a-z0-9]+(-[a-z0-9]+)*$/`. All entity slugs (services, blog posts, projects, sites, service areas) are editable on both create and update. Update actions call `ensureUniqueSlug(slug, conflictingSlugs, currentSlug)` to auto-append `-2`, `-3` on collision while preserving the current slug.
- **Nullable select dropdowns**: Service type, location city, and space type dropdowns include an empty `<option value="">` placeholder. Server actions convert empty strings to `null` before DB insert. Service types come from the `services` DB table, not hardcoded lists.

## Custom Hooks

- **useDragReorder**: Drag-and-drop with optimistic UI, server sync, mountedRef cleanup. `DRAG_THRESHOLD_PX` = 5px.
- **useIsMobile**: SSR-safe mobile detection (768px breakpoint).
- **useSaveWarning**: Pre-save warning dialog state. `requestSave(fd, missing)` shows dialog or submits via `startTransition`.
- **useBeforeUnload**: `beforeunload` listener when `dirty` is true. Reset on successful save.
- **useFullscreenModal**: Scroll lock, focus trap, keyboard nav (Escape/Arrow keys), return focus on close.

## Public Components

- **ProductLink**: External product links with hover image preview. `size` prop ('sm'/'md').
- **ProjectModal**: Image-pairs gallery with click-to-toggle before/after. Touch swipe, keyboard nav, slide animation. Supports video per pair side (renders `<video controls>` when video exists). Video-only pairs show a `Video` icon placeholder in thumbnails.
- **DisplayProject type** (`lib/types.ts`): Extended project for display. Represents regular projects or sites as "Whole House" with aggregated data.
- **ContactForm**: Reusable with optional `large` prop for elderly users. Server error via `result.message`.
- **Structured data**: Added in server page route files, not client components. Rating from Google Reviews API. 13 schema types. Shared `parseAddress()` utility.
