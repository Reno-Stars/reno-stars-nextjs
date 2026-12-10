import { z } from 'zod';
import { getOpenAIClient, parseJsonResponse, AI_CONFIG } from './openai';
import { formatGlossaryForPrompt } from './glossary';
import { SPACE_TYPES } from '@/lib/admin/constants';
import { formatSlug } from '@/lib/utils';
import {
  collectPoTokens,
  sanitizeProjectDescription,
  sanitizeSiteDescription,
  type TitleFallbacks,
} from '@/lib/batch/po-sanitize';

/** PO scrub inputs for optimizeProjectDescription / optimizeSiteDescription. */
export interface PoScrubOptions {
  /** Exact PO tokens of this upload (ZIP/folder/notes) — stripped from public fields. */
  knownPoTokens?: readonly string[];
  /** Same-language titles used when a title is empty after stripping. */
  titleFallbacks?: TitleFallbacks;
}

// Zod schemas for response validation
const OptimizedContentSchema = z.object({
  contentEn: z.string(),
  contentZh: z.string(),
  excerptEn: z.string(),
  excerptZh: z.string(),
  metaTitleEn: z.string(),
  metaTitleZh: z.string(),
  metaDescriptionEn: z.string(),
  metaDescriptionZh: z.string(),
  focusKeywordEn: z.string(),
  focusKeywordZh: z.string(),
  seoKeywordsEn: z.string(),
  seoKeywordsZh: z.string(),
  readingTimeMinutes: z.number(),
  detectedLanguage: z.enum(['en', 'zh']),
});

const BilingualTextSchema = z.object({
  textEn: z.string(),
  textZh: z.string(),
  detectedLanguage: z.enum(['en', 'zh']),
});

const ProjectDescriptionSchema = z.object({
  serviceType: z.string().nullable().default(null),
  slug: z.string(),
  titleEn: z.string(),
  titleZh: z.string(),
  locationCity: z.string().default(''),
  poNumber: z.string().default(''),
  budgetRange: z.string().default(''),
  durationEn: z.string().default(''),
  durationZh: z.string().default(''),
  spaceTypeEn: z.enum(SPACE_TYPES.map((st) => st.en) as [string, ...string[]]).default('House'),
  descriptionEn: z.string(),
  descriptionZh: z.string(),
  challengeEn: z.string().default(''),
  challengeZh: z.string().default(''),
  solutionEn: z.string().default(''),
  solutionZh: z.string().default(''),
  badgeEn: z.string().default(''),
  badgeZh: z.string().default(''),
  excerptEn: z.string().default(''),
  excerptZh: z.string().default(''),
  metaTitleEn: z.string().default(''),
  metaTitleZh: z.string().default(''),
  metaDescriptionEn: z.string().default(''),
  metaDescriptionZh: z.string().default(''),
  focusKeywordEn: z.string().default(''),
  focusKeywordZh: z.string().default(''),
  seoKeywordsEn: z.string().default(''),
  seoKeywordsZh: z.string().default(''),
  selectedScopes: z.array(z.string()).default([]),
  detectedLanguage: z.enum(['en', 'zh']),
});

const SiteDescriptionSchema = z.object({
  slug: z.string(),
  titleEn: z.string(),
  titleZh: z.string(),
  locationCity: z.string().default(''),
  poNumber: z.string().default(''),
  budgetRange: z.string().default(''),
  durationEn: z.string().default(''),
  durationZh: z.string().default(''),
  spaceTypeEn: z.enum(SPACE_TYPES.map((st) => st.en) as [string, ...string[]]).default('House'),
  descriptionEn: z.string(),
  descriptionZh: z.string(),
  badgeEn: z.string().default(''),
  badgeZh: z.string().default(''),
  excerptEn: z.string().default(''),
  excerptZh: z.string().default(''),
  metaTitleEn: z.string().default(''),
  metaTitleZh: z.string().default(''),
  metaDescriptionEn: z.string().default(''),
  metaDescriptionZh: z.string().default(''),
  focusKeywordEn: z.string().default(''),
  focusKeywordZh: z.string().default(''),
  seoKeywordsEn: z.string().default(''),
  seoKeywordsZh: z.string().default(''),
  detectedLanguage: z.enum(['en', 'zh']),
});

const AltTextSchema = z.object({
  altEn: z.string(),
  altZh: z.string(),
});

/** Extended alt text result with fallback indicator */
export interface AltTextResult extends AltText {
  /** True if this is a fallback value due to AI parsing failure */
  isFallback?: boolean;
}

export type OptimizedContent = z.infer<typeof OptimizedContentSchema>;
export type BilingualText = z.infer<typeof BilingualTextSchema>;
export type ProjectDescription = z.infer<typeof ProjectDescriptionSchema>;
export type SiteDescription = z.infer<typeof SiteDescriptionSchema>;
export type AltText = z.infer<typeof AltTextSchema>;

export interface ImageForAltText {
  url: string;
  base64?: string;
  mimeType?: string;
}

const BLOG_CONTENT_PROMPT = `You are a professional bilingual translator and content editor for a renovation company website.

CRITICAL REQUIREMENTS:
1. You MUST provide content in BOTH English AND Chinese
2. You MUST PRESERVE ALL <img> tags exactly as they appear (with src, alt attributes)
3. contentEn must be in English, contentZh must be in Chinese (中文)

Your tasks:
1. DETECT the source language (English or Chinese)
2. CLEAN UP into semantic HTML:
   - Use h2, h3, h4 headings (never h1)
   - Convert lists to <ul>/<ol> with <li>
   - Wrap paragraphs in <p> tags
   - Keep <strong>, <em> formatting
   - PRESERVE ALL <img> tags exactly as they appear
3. TRANSLATE the content:
   - If source is English: contentEn = cleaned English, contentZh = FULL CHINESE TRANSLATION
   - If source is Chinese: contentZh = cleaned Chinese, contentEn = FULL ENGLISH TRANSLATION
4. GENERATE bilingual SEO metadata

IMPORTANT RULES:
- contentZh MUST be written entirely in Chinese characters (中文), not English
- All <img> tags from the original MUST appear in both contentEn and contentZh
- Return ONLY valid JSON, no markdown

Response format:
{
  "detectedLanguage": "en" or "zh",
  "contentEn": "HTML content in English with all images preserved",
  "contentZh": "HTML内容必须是中文，保留所有图片",
  "excerptEn": "English summary 150-200 chars",
  "excerptZh": "中文摘要150-200字符",
  "metaTitleEn": "SEO title under 60 chars",
  "metaTitleZh": "SEO标题少于60字符",
  "metaDescriptionEn": "Compelling SEO description under 155 chars",
  "metaDescriptionZh": "SEO描述少于155字符",
  "focusKeywordEn": "primary keyword",
  "focusKeywordZh": "主要关键词",
  "seoKeywordsEn": "keyword1, keyword2, keyword3",
  "seoKeywordsZh": "关键词1, 关键词2, 关键词3",
  "readingTimeMinutes": 5
}
${formatGlossaryForPrompt()}`;

const SHORT_TEXT_PROMPT = `You are a professional bilingual (English/Chinese) content editor for a renovation company website.

Your task:
1. DETECT the source language of the input text (English or Chinese)
2. IMPROVE the text: fix grammar, improve clarity, use professional renovation terminology
3. TRANSLATE to the other language

Keep the text concise and professional. Do not add HTML tags unless they were in the original.

IMPORTANT: Return ONLY a valid JSON object with no additional text.

Response format:
{
  "detectedLanguage": "en" or "zh",
  "textEn": "improved English text",
  "textZh": "improved Chinese text"
}
${formatGlossaryForPrompt()}`;

/**
 * PO numbers are internal. Shared by the project, site and review prompts so
 * the model never copies one into public text. Post-processing
 * (lib/batch/po-sanitize.ts) still strips anything that slips through.
 */
export const NO_PO_IN_PUBLIC_TEXT_RULE = `NEVER include PO numbers, purchase-order numbers, order numbers, job numbers or internal reference codes (e.g. "26-76", "26-A76", "PO-1234", "PO#8171", "PO编号：8171") in the slug, titles, descriptions, challenge/solution, badge, excerpt, SEO/meta fields, keywords or alt text. Such a number may ONLY appear in the poNumber field.`;

const PROJECT_DESCRIPTION_PROMPT = `You are a professional bilingual content editor and SEO specialist for a renovation company website.

Given raw project notes or a brief description, generate a URL slug, bilingual titles, comprehensive project content, and SEO metadata in both English and Chinese.

CRITICAL REQUIREMENTS:
1. All English fields MUST be in English
2. All Chinese fields MUST be in Chinese characters (中文)
3. Content should be professional, engaging, and highlight the renovation work
4. SEO fields should be optimized for search engines
5. ${NO_PO_IN_PUBLIC_TEXT_RULE}

Field guidelines:
- serviceType: Detect the renovation type from the notes. If AVAILABLE_SERVICE_TYPES are provided, you MUST choose from that list or use null. Pick the most accurate match based on the scope of work described (e.g., 卫生间/浴室/shower/bath → "bathroom", 厨房/kitchen → "kitchen", 地下室/basement → "basement", 橱柜/cabinet → "cabinet", 办公室/商业/office/store → "commercial"). If no service type is a good match, return null.
- slug: URL-friendly slug using only lowercase letters, numbers, and hyphens. No consecutive hyphens. Make it descriptive and specific — include key details like scope, style, or distinguishing features from the notes (e.g., "dual-bathroom-brushed-gold-renovation-burnaby", "open-concept-kitchen-quartz-countertop-surrey", "luxury-basement-suite-conversion-vancouver"). Avoid generic slugs like "kitchen-renovation" or "bathroom-renovation".
- titleEn/titleZh: Descriptive title that reflects the specific scope from the notes (e.g., "Dual Bathroom Renovation with Brushed Gold Fixtures" / "双卫生间翻新 — 拉丝金水件"). Must match the detected serviceType. Avoid generic titles like "Kitchen Renovation".
- locationCity: The city/area name if mentioned in the notes (e.g., "Vancouver", "West Vancouver", "North Vancouver"). Use English name. Leave empty string if no location is mentioned.
- poNumber: PO number / purchase order / reference number if mentioned in the notes (e.g., "PO-2024-9203", "PO 12345"). Extract the value as-is (max 50 characters). Leave empty string if not mentioned. INTERNAL field — never repeat this value in any other field.
- budgetRange: Exact budget or range if mentioned in the notes (e.g., "$22,000" or "$15,000 - $25,000"). Use the value from the notes as-is. Leave empty string if no budget is mentioned.
- durationEn/durationZh: Project timeline if mentioned in the notes (e.g., "3 weeks" / "3周"). Use the value from the notes. Leave empty string if no duration is mentioned.
- spaceTypeEn: Detect the type of space from the notes. Must be one of: "Condo", "House", "Townhouse", "Apartment", "Commercial". Infer from context (e.g., condo/公寓 → "Condo", house/独立屋/别墅 → "House", townhouse/联排 → "Townhouse", apartment/公寓楼 → "Apartment", office/store/商业 → "Commercial"). Default to "House" if truly unclear.
- description: 3-5 sentences about the project scope, homeowner goals, materials selected, and the transformation outcome (80-200 words). Include specific details: what the starting condition was, what materials or finishes were chosen and why, what the homeowner wanted to achieve, and the final result. Avoid generic phrases like "complete renovation" — be specific about what was done.
- challenge: 2-3 sentences about the main challenges faced (50-120 words). Include constraints like layout limitations, structural issues, permit requirements, strata rules, budget constraints, timeline pressure, or existing condition problems. Be specific to this project.
- solution: 2-3 sentences about how challenges were addressed (50-120 words). Include specific techniques, materials, design decisions, or trade coordination that resolved the challenges. Mention craftsmanship details where relevant.
- badge: Short highlight text for a badge/tag (2-5 words, e.g., "Award Winner" / "获奖作品")
- excerpt: 1-2 sentences summarizing the project for listings (100-200 characters)
- metaTitle: SEO title under 60 characters, include primary keyword
- metaDescription: SEO description under 155 characters, compelling and keyword-rich
- focusKeyword: Primary keyword/phrase for this project (e.g., "modern kitchen renovation")
- seoKeywords: 3-5 comma-separated keywords related to the project
- selectedScopes: Select ALL service scopes that apply to this project from the AVAILABLE_SCOPES list provided in the user message. Return the English name of each selected scope. Only select scopes from the provided list — do NOT invent new ones. Select generously — include every scope that is relevant based on the notes. IMPORTANT: When notes are in Chinese, fuzzy-match Chinese terms against the parenthetical Chinese names in AVAILABLE_SCOPES. For example, if notes say "地板工程", match it to "Flooring (地面工程)" because 地板/地面 both refer to floors. Similarly, "全屋油漆" should match "Painting (油漆)" because 全屋油漆 includes 油漆. Always return the English name, not the Chinese name.

Return ONLY valid JSON, no markdown.

Response format:
{
  "detectedLanguage": "en" or "zh",
  "serviceType": "kitchen" or null,
  "slug": "url-friendly-slug",
  "titleEn": "English Project Title",
  "titleZh": "中文项目标题",
  "locationCity": "Vancouver",
  "poNumber": "PO-2024-9203",
  "budgetRange": "$22,000",
  "durationEn": "3 weeks",
  "durationZh": "3周",
  "spaceTypeEn": "House",
  "descriptionEn": "English project description",
  "descriptionZh": "中文项目描述",
  "challengeEn": "English challenge description",
  "challengeZh": "中文挑战描述",
  "solutionEn": "English solution description",
  "solutionZh": "中文解决方案",
  "badgeEn": "Badge text",
  "badgeZh": "标签文字",
  "excerptEn": "English excerpt 100-200 chars",
  "excerptZh": "中文摘要100-200字符",
  "metaTitleEn": "SEO Title | Reno Stars",
  "metaTitleZh": "SEO标题 | Reno Stars",
  "metaDescriptionEn": "Compelling SEO description under 155 chars",
  "metaDescriptionZh": "引人注目的SEO描述，少于155字符",
  "focusKeywordEn": "primary keyword",
  "focusKeywordZh": "主要关键词",
  "seoKeywordsEn": "keyword1, keyword2, keyword3",
  "seoKeywordsZh": "关键词1, 关键词2, 关键词3",
  "selectedScopes": ["Scope Name 1", "Scope Name 2"]
}
${formatGlossaryForPrompt()}`;

const SITE_DESCRIPTION_PROMPT = `You are a professional bilingual content editor and SEO specialist for a renovation company website.

Given raw notes or a brief description about a whole-house renovation site (property), generate a URL slug, bilingual titles, comprehensive site content, and SEO metadata in both English and Chinese.

CRITICAL REQUIREMENTS:
1. All English fields MUST be in English
2. All Chinese fields MUST be in Chinese characters (中文)
3. Content should be professional, engaging, and highlight the overall renovation transformation
4. SEO fields should be optimized for search engines
5. ${NO_PO_IN_PUBLIC_TEXT_RULE}

Field guidelines:
- slug: URL-friendly slug using only lowercase letters, numbers, and hyphens (e.g., "west-vancouver-whole-house-renovation"). No consecutive hyphens.
- titleEn/titleZh: Short, descriptive title for the site (e.g., "West Vancouver Whole House Renovation" / "西温哥华全屋装修")
- locationCity: The city/area name if mentioned in the notes (e.g., "Vancouver", "West Vancouver", "North Vancouver"). Use English name. Leave empty string if no location is mentioned.
- poNumber: PO number / purchase order / reference number if mentioned in the notes (e.g., "PO-2024-9203", "PO 12345"). Extract the value as-is (max 50 characters). Leave empty string if not mentioned. INTERNAL field — never repeat this value in any other field.
- budgetRange: Estimated budget range for the entire site (e.g., "$80,000 - $120,000"). Use USD format. Leave empty string if no budget is mentioned.
- durationEn/durationZh: Estimated timeline for the entire project (e.g., "12 weeks" / "12周", "3 months" / "3个月"). Leave empty string if no duration is mentioned.
- spaceTypeEn: Detect the type of space from the notes. Must be one of: "Condo", "House", "Townhouse", "Apartment", "Commercial". Infer from context (e.g., condo/公寓 → "Condo", house/独立屋/别墅 → "House", townhouse/联排 → "Townhouse", apartment/公寓楼 → "Apartment", office/store/商业 → "Commercial"). Default to "House" if truly unclear.
- description: 2-3 sentences about the overall renovation scope and transformation of the property (50-150 words)
- badge: Short highlight text for a badge/tag (2-5 words, e.g., "Whole House" / "全屋装修")
- excerpt: 1-2 sentences summarizing the site for listings (100-200 characters)
- metaTitle: SEO title under 60 characters, include primary keyword
- metaDescription: SEO description under 155 characters, compelling and keyword-rich
- focusKeyword: Primary keyword/phrase for this site (e.g., "whole house renovation Vancouver")
- seoKeywords: 3-5 comma-separated keywords related to the site

Return ONLY valid JSON, no markdown.

Response format:
{
  "detectedLanguage": "en" or "zh",
  "slug": "url-friendly-slug",
  "titleEn": "English Site Title",
  "titleZh": "中文工地标题",
  "locationCity": "West Vancouver",
  "poNumber": "PO-2024-9203",
  "budgetRange": "$80,000 - $120,000",
  "durationEn": "12 weeks",
  "durationZh": "12周",
  "spaceTypeEn": "House",
  "descriptionEn": "English site description",
  "descriptionZh": "中文工地描述",
  "badgeEn": "Badge text",
  "badgeZh": "标签文字",
  "excerptEn": "English excerpt 100-200 chars",
  "excerptZh": "中文摘要100-200字符",
  "metaTitleEn": "SEO Title | Reno Stars",
  "metaTitleZh": "SEO标题 | Reno Stars",
  "metaDescriptionEn": "Compelling SEO description under 155 chars",
  "metaDescriptionZh": "引人注目的SEO描述，少于155字符",
  "focusKeywordEn": "primary keyword",
  "focusKeywordZh": "主要关键词",
  "seoKeywordsEn": "keyword1, keyword2, keyword3",
  "seoKeywordsZh": "关键词1, 关键词2, 关键词3"
}
${formatGlossaryForPrompt()}`;

const ALT_TEXT_PROMPT = `You are an image description specialist for a renovation company website.
Generate concise, descriptive alt text for the provided image.
The alt text should:
- Be 10-20 words
- Describe what's visible in the image
- Include relevant renovation/design context if applicable
- Be useful for accessibility

Return a JSON object with both English and Chinese alt text:
{
  "altEn": "English alt text",
  "altZh": "Chinese alt text"
}
${formatGlossaryForPrompt()}`;

/**
 * Optimize blog content using GPT-4
 * - Detects source language
 * - Cleans up to semantic HTML
 * - Translates to the other language
 * - Generates excerpts for both languages
 */
export async function optimizeContent(rawContent: string): Promise<OptimizedContent> {
  const client = getOpenAIClient();

  const response = await client.chat.completions.create({
    // Use gpt-4o for better translation quality
    model: AI_CONFIG.modelContent,
    messages: [
      { role: 'system', content: BLOG_CONTENT_PROMPT },
      { role: 'user', content: rawContent },
    ],
    temperature: AI_CONFIG.temperature,
    max_tokens: AI_CONFIG.maxTokensContent,
  });

  const choice = response.choices[0];
  if (!choice?.message?.content) {
    throw new Error('No response from OpenAI');
  }

  // Check if response was truncated due to token limit
  if (choice.finish_reason === 'length') {
    throw new Error(
      'Content too long for AI processing. Please try with shorter content or split into multiple sections.'
    );
  }

  const parsed = parseJsonResponse<unknown>(choice.message.content);
  const result = OptimizedContentSchema.parse(parsed);
  return result;
}

/**
 * Optimize short text (descriptions, challenges, solutions)
 * - Detects source language
 * - Improves grammar and clarity
 * - Translates to the other language
 */
export async function optimizeShortText(rawText: string): Promise<BilingualText> {
  const client = getOpenAIClient();

  const response = await client.chat.completions.create({
    model: AI_CONFIG.model,
    messages: [
      { role: 'system', content: SHORT_TEXT_PROMPT },
      { role: 'user', content: rawText },
    ],
    temperature: AI_CONFIG.temperature,
    max_tokens: AI_CONFIG.maxTokensShort,
  });

  const content = response.choices[0]?.message?.content;
  if (!content) {
    throw new Error('No response from OpenAI');
  }

  const parsed = parseJsonResponse<unknown>(content);
  const result = BilingualTextSchema.parse(parsed);
  return result;
}

/** Words to ignore when comparing slug-title consistency */
const SLUG_STOP_WORDS = new Set([
  'a', 'an', 'the', 'and', 'or', 'in', 'on', 'at', 'to', 'for', 'of', 'with', 'by',
  'renovation', 'project', 'reno', 'stars',
]);

/** Minimum number of significant words shared between slug and title to consider them consistent */
const MIN_SLUG_TITLE_OVERLAP = 2;

/** Truncate text to maxLen, breaking at the last word/sentence boundary. */
function truncateAtWord(text: string, maxLen: number): string {
  if (text.length <= maxLen) return text;
  const truncated = text.slice(0, maxLen);
  // Prefer breaking at sentence end (.!?) within the last 40 chars
  const sentenceEnd = truncated.search(/[.!?。！？][^.!?。！？]*$/);
  if (sentenceEnd >= maxLen - 40) return truncated.slice(0, sentenceEnd + 1).trim();
  // Otherwise break at last space
  const lastSpace = truncated.lastIndexOf(' ');
  return lastSpace > maxLen * 0.6 ? truncated.slice(0, lastSpace).trim() : truncated.trim();
}

/**
 * Fill missing bilingual SEO fields by deriving from title/description.
 * Mutates the object and returns a list of corrections made.
 */
function fillMissingSeoFields(
  data: {
    titleEn: string; titleZh: string;
    descriptionEn: string; descriptionZh: string;
    metaTitleEn: string; metaTitleZh: string;
    metaDescriptionEn: string; metaDescriptionZh: string;
    focusKeywordEn: string; focusKeywordZh: string;
    seoKeywordsEn: string; seoKeywordsZh: string;
  },
): string[] {
  const fixes: string[] = [];
  if (!data.metaTitleEn && data.titleEn) {
    data.metaTitleEn = `${data.titleEn} | Reno Stars`;
    fixes.push('metaTitleEn was empty → derived from titleEn');
  }
  if (!data.metaTitleZh && data.titleZh) {
    data.metaTitleZh = `${data.titleZh} | Reno Stars`;
    fixes.push('metaTitleZh was empty → derived from titleZh');
  }
  if (!data.metaDescriptionEn && data.descriptionEn) {
    data.metaDescriptionEn = truncateAtWord(data.descriptionEn, 155);
    fixes.push('metaDescriptionEn was empty → derived from descriptionEn');
  }
  if (!data.metaDescriptionZh && data.descriptionZh) {
    data.metaDescriptionZh = truncateAtWord(data.descriptionZh, 155);
    fixes.push('metaDescriptionZh was empty → derived from descriptionZh');
  }
  if (!data.focusKeywordEn && data.titleEn) {
    data.focusKeywordEn = data.titleEn.toLowerCase();
    fixes.push('focusKeywordEn was empty → derived from titleEn');
  }
  if (!data.focusKeywordZh && data.titleZh) {
    data.focusKeywordZh = data.titleZh;
    fixes.push('focusKeywordZh was empty → derived from titleZh');
  }
  if (!data.seoKeywordsEn && data.focusKeywordEn) {
    data.seoKeywordsEn = `${data.focusKeywordEn}, renovation`;
    fixes.push('seoKeywordsEn was empty → derived from focusKeywordEn');
  }
  if (!data.seoKeywordsZh && data.focusKeywordZh) {
    data.seoKeywordsZh = `${data.focusKeywordZh}, 装修`;
    fixes.push('seoKeywordsZh was empty → derived from focusKeywordZh');
  }
  return fixes;
}

/**
 * Programmatic validation of AI-generated project descriptions.
 * Deterministically fixes invalid scopes, service types, and slug-title divergence.
 */
export function validateProjectDescription(
  result: ProjectDescription,
  availableScopes?: { en: string; zh: string }[],
  availableServiceTypes?: string[],
): { corrected: ProjectDescription; corrections: string[] } {
  const corrections: string[] = [];
  const corrected = { ...result, selectedScopes: [...result.selectedScopes] };

  // 1. ServiceType enforcement
  if (availableServiceTypes && availableServiceTypes.length > 0 && corrected.serviceType) {
    if (!availableServiceTypes.includes(corrected.serviceType)) {
      corrections.push(
        `serviceType "${corrected.serviceType}" not in allowed list [${availableServiceTypes.join(', ')}] → set to null`
      );
      corrected.serviceType = null;
    }
  }

  // 2. Scope enforcement — filter to only valid entries (supports ZH→EN auto-translate)
  if (availableScopes && availableScopes.length > 0 && corrected.selectedScopes.length > 0) {
    const validScopeNames = new Set(availableScopes.map((s) => s.en));
    const zhToEn = new Map(availableScopes.map((s) => [s.zh, s.en]));
    const filtered: string[] = [];
    const removed: string[] = [];
    const translated: string[] = [];
    for (const scope of corrected.selectedScopes) {
      if (validScopeNames.has(scope)) {
        filtered.push(scope);
      } else if (zhToEn.has(scope)) {
        const enName = zhToEn.get(scope)!;
        filtered.push(enName);
        translated.push(`${scope} → ${enName}`);
      } else {
        removed.push(scope);
      }
    }

    // Deduplicate (AI may return both EN and ZH name for the same scope)
    const seen = new Set<string>();
    const deduped = filtered.filter((s) => {
      if (seen.has(s)) return false;
      seen.add(s);
      return true;
    });

    if (translated.length > 0) {
      corrections.push(
        `Auto-translated Chinese scope names: [${translated.join(', ')}]`
      );
    }
    if (removed.length > 0) {
      corrections.push(
        `Removed invalid scopes: [${removed.join(', ')}]`
      );
    }

    if (deduped.length === 0) {
      // All AI-selected scopes were invalid — fallback to all scopes for this type
      corrected.selectedScopes = availableScopes.map((s) => s.en);
      corrections.push(
        `All AI scopes were invalid — falling back to all ${availableScopes.length} available scopes`
      );
    } else {
      corrected.selectedScopes = deduped;
    }
  }

  // 3. Slug-title consistency check
  const titleWords = corrected.titleEn
    .toLowerCase()
    .replace(/[^a-z0-9\s]/g, '')
    .split(/\s+/)
    .filter((w) => w.length > 2 && !SLUG_STOP_WORDS.has(w));
  const slugWords = new Set(corrected.slug.split('-').filter((w) => w.length > 2 && !SLUG_STOP_WORDS.has(w)));
  const sharedWords = titleWords.filter((w) => slugWords.has(w));

  if (titleWords.length > 0 && sharedWords.length < MIN_SLUG_TITLE_OVERLAP) {
    const newSlug = formatSlug(corrected.titleEn);
    corrections.push(
      `Slug "${corrected.slug}" diverged from title "${corrected.titleEn}" (shared: ${sharedWords.length}) → regenerated to "${newSlug}"`
    );
    corrected.slug = newSlug;
  }

  // 4. Cross-language SEO fallback — derive missing EN/ZH from title/description
  corrections.push(...fillMissingSeoFields(corrected));

  return { corrected, corrections };
}

function buildReviewPrompt(availableServiceTypes?: string[]): string {
  const validValues = availableServiceTypes && availableServiceTypes.length > 0
    ? availableServiceTypes.join(', ')
    : 'bathroom, kitchen, basement, cabinet, commercial';
  return `You are a quality reviewer for AI-generated renovation project metadata.

Given the ORIGINAL project notes and the GENERATED metadata, check for errors:

1. TITLE: Does it accurately describe what's in the notes? Flag if it describes a different type of work.
2. SERVICE_TYPE: Is it correct based on the notes? Valid values: ${validValues}, or null.
3. SELECTED_SCOPES: Are they reasonable for the described work? Only flag scopes that clearly don't apply.
4. SLUG: Does it match the title and project content?

${NO_PO_IN_PUBLIC_TEXT_RULE} If the title or slug contains one, return a corrected version without it.

Return ONLY a valid JSON object with fields that need correction. Return {} if everything looks correct.
Only include fields you want to change — omitted fields keep their current value.

Example corrections:
{"serviceType": "bathroom", "titleEn": "Better Title", "titleZh": "更好的标题"}
or {} if no corrections needed.`;
}

/** Partial schema for review corrections — all fields optional */
const ReviewCorrectionsSchema = z.object({
  serviceType: z.string().nullable().optional(),
  slug: z.string().optional(),
  titleEn: z.string().optional(),
  titleZh: z.string().optional(),
  selectedScopes: z.array(z.string()).optional(),
});

type ReviewCorrections = z.infer<typeof ReviewCorrectionsSchema>;

/**
 * Lightweight AI review of generated project description.
 * Uses a cheap, focused prompt to check semantic accuracy.
 * Non-fatal — returns null on failure.
 */

export async function reviewProjectDescription(
  originalPrompt: string,
  generatedOutput: ProjectDescription,
  availableServiceTypes?: string[],
): Promise<{ corrections: ReviewCorrections; messages: string[] } | null> {
  try {
    const client = getOpenAIClient();

    // Note: we send the raw notes (not the enriched userMessage with AVAILABLE_SCOPES)
    // because the reviewer checks semantic accuracy, not scope list membership.
    const reviewInput = [
      'ORIGINAL NOTES:',
      originalPrompt,
      '',
      'GENERATED METADATA:',
      JSON.stringify({
        serviceType: generatedOutput.serviceType,
        titleEn: generatedOutput.titleEn,
        titleZh: generatedOutput.titleZh,
        slug: generatedOutput.slug,
        selectedScopes: generatedOutput.selectedScopes,
      }),
    ].join('\n');

    const response = await client.chat.completions.create({
      model: AI_CONFIG.model,
      messages: [
        { role: 'system', content: buildReviewPrompt(availableServiceTypes) },
        { role: 'user', content: reviewInput },
      ],
      temperature: 0.1,
      max_tokens: AI_CONFIG.maxTokensReview,
    });

    const content = response.choices[0]?.message?.content;
    if (!content) return null;

    const parsed = parseJsonResponse<unknown>(content);
    const corrections = ReviewCorrectionsSchema.parse(parsed);

    // Check if any field was actually provided
    const messages: string[] = [];
    for (const key of Object.keys(corrections) as (keyof ReviewCorrections)[]) {
      if (corrections[key] !== undefined) {
        messages.push(`AI review corrected ${key}`);
      }
    }

    if (messages.length === 0) return null;
    return { corrections, messages };
  } catch (error) {
    console.warn('[AI Review] Review failed (non-fatal):', error instanceof Error ? error.message : error);
    return null;
  }
}

/**
 * Optimize project description fields using GPT-4
 * - Detects source language
 * - Generates description, challenge, solution, and badge in both languages
 * - Applies programmatic validation and optional AI review
 *
 * Returns the validated result plus a `corrections` array for logging.
 */
export async function optimizeProjectDescription(
  rawNotes: string,
  availableScopes?: { en: string; zh: string }[],
  availableServiceTypes?: string[],
  options: PoScrubOptions = {},
): Promise<ProjectDescription & { corrections?: string[] }> {
  const client = getOpenAIClient();

  // Append available scopes and service types to the user message
  let userMessage = rawNotes;
  if (availableServiceTypes && availableServiceTypes.length > 0) {
    userMessage += `\n\nAVAILABLE_SERVICE_TYPES: [${availableServiceTypes.join(', ')}]`;
  }
  if (availableScopes && availableScopes.length > 0) {
    const scopeList = availableScopes.map((s) => `${s.en} (${s.zh})`).join(', ');
    userMessage += `\n\nAVAILABLE_SCOPES: [${scopeList}]`;
  }

  const response = await client.chat.completions.create({
    model: AI_CONFIG.model,
    messages: [
      { role: 'system', content: PROJECT_DESCRIPTION_PROMPT },
      { role: 'user', content: userMessage },
    ],
    temperature: AI_CONFIG.temperature,
    max_tokens: AI_CONFIG.maxTokensProjectDescription,
  });

  const content = response.choices[0]?.message?.content;
  if (!content) {
    throw new Error('No response from OpenAI');
  }

  const parsed = parseJsonResponse<unknown>(content);
  let result = ProjectDescriptionSchema.parse(parsed);

  const allCorrections: string[] = [];

  // Step 1: Programmatic validation — always runs
  const { corrected, corrections } = validateProjectDescription(result, availableScopes, availableServiceTypes);
  result = corrected;
  allCorrections.push(...corrections);

  // Step 2: AI review — non-fatal, applies corrections on top
  const review = await reviewProjectDescription(rawNotes, result, availableServiceTypes);
  if (review) {
    const reviewData = review.corrections;
    // Apply review corrections to the result
    if (reviewData.serviceType !== undefined) {
      result.serviceType = reviewData.serviceType;
      // Re-validate serviceType against allowed list
      if (availableServiceTypes && availableServiceTypes.length > 0 && result.serviceType) {
        if (!availableServiceTypes.includes(result.serviceType)) {
          allCorrections.push(
            `AI review serviceType "${result.serviceType}" not in allowed list → set to null`
          );
          result.serviceType = null;
        }
      }
    }
    if (reviewData.slug !== undefined) result.slug = formatSlug(reviewData.slug);
    if (reviewData.titleEn !== undefined) result.titleEn = reviewData.titleEn;
    if (reviewData.titleZh !== undefined) result.titleZh = reviewData.titleZh;
    if (reviewData.selectedScopes !== undefined) {
      result.selectedScopes = reviewData.selectedScopes;
      // Re-validate scopes after AI review changes them
      const revalidated = validateProjectDescription(result, availableScopes, availableServiceTypes);
      result = revalidated.corrected;
      allCorrections.push(...revalidated.corrections);
    }
    allCorrections.push(...review.messages);
  }

  // Step 3: PO scrub — runs LAST, after the review may have overwritten
  // slug/titles and after the slug-title check regenerated the slug.
  const knownTokens = [
    ...(options.knownPoTokens ?? []),
    ...collectPoTokens({ notes: rawNotes, poNumbers: [result.poNumber] }),
  ];
  const scrubbed = sanitizeProjectDescription(result, { knownTokens, titleFallbacks: options.titleFallbacks });
  if (scrubbed.slug !== result.slug || scrubbed.titleEn !== result.titleEn || scrubbed.titleZh !== result.titleZh) {
    allCorrections.push('PO number removed from public fields');
  }
  result = scrubbed;

  if (allCorrections.length > 0) {
    console.warn('[AI Validation]', allCorrections.join(' | '));
  }

  return { ...result, corrections: allCorrections.length > 0 ? allCorrections : undefined };
}

/**
 * Optimize site description fields using GPT-4
 * - Detects source language
 * - Generates description, badge, excerpt, and SEO metadata in both languages
 */
export async function optimizeSiteDescription(
  rawNotes: string,
  options: PoScrubOptions = {},
): Promise<SiteDescription> {
  const client = getOpenAIClient();

  const response = await client.chat.completions.create({
    model: AI_CONFIG.model,
    messages: [
      { role: 'system', content: SITE_DESCRIPTION_PROMPT },
      { role: 'user', content: rawNotes },
    ],
    temperature: AI_CONFIG.temperature,
    max_tokens: AI_CONFIG.maxTokensProjectDescription,
  });

  const content = response.choices[0]?.message?.content;
  if (!content) {
    throw new Error('No response from OpenAI');
  }

  const parsed = parseJsonResponse<unknown>(content);
  const result = SiteDescriptionSchema.parse(parsed);

  // Fill any missing SEO fields
  fillMissingSeoFields(result);

  // PO scrub on every public field (poNumber itself is left alone)
  const knownTokens = [
    ...(options.knownPoTokens ?? []),
    ...collectPoTokens({ notes: rawNotes, poNumbers: [result.poNumber] }),
  ];
  return sanitizeSiteDescription(result, { knownTokens, titleFallbacks: options.titleFallbacks });
}

/**
 * Generate alt text for an image using GPT-4 Vision
 * Returns alt text with optional isFallback flag if AI parsing failed
 */
export async function generateAltText(image: ImageForAltText): Promise<AltTextResult> {
  const client = getOpenAIClient();

  // Build the image content - prefer base64 if available, otherwise use URL
  const imageContent = image.base64
    ? {
        type: 'image_url' as const,
        image_url: {
          url: `data:${image.mimeType || 'image/jpeg'};base64,${image.base64}`,
        },
      }
    : {
        type: 'image_url' as const,
        image_url: { url: image.url },
      };

  const response = await client.chat.completions.create({
    model: AI_CONFIG.model,
    messages: [
      {
        role: 'user',
        content: [
          { type: 'text', text: ALT_TEXT_PROMPT },
          imageContent,
        ],
      },
    ],
    temperature: AI_CONFIG.temperature,
    max_tokens: AI_CONFIG.maxTokensAltText,
  });

  const content = response.choices[0]?.message?.content;
  if (!content) {
    throw new Error('No response from OpenAI for alt text');
  }

  try {
    const parsed = parseJsonResponse<unknown>(content);
    return AltTextSchema.parse(parsed);
  } catch (error) {
    // Log the error and return fallback with indicator
    console.error('Failed to parse alt text response:', error, 'Raw content:', content);
    return {
      altEn: 'Renovation project image',
      altZh: '装修项目图片',
      isFallback: true,
    };
  }
}
