import * as fs from "node:fs";
import * as path from "node:path";
import { getAgentDir, type ExtensionAPI } from "@earendil-works/pi-coding-agent";
import {
  Input,
  Key,
  fuzzyFilter,
  getSelectPageIndex,
  matchesKey,
  truncateToWidth,
  visibleWidth,
} from "@earendil-works/pi-tui";

const TARGET_MODEL = "deepseek/deepseek-v4.1-flash-1214";
const TARGET_NAME = "DeepSeek v4.1 Flash 1214";
const ENDPOINTS_URL = `https://openrouter.ai/api/v1/models/${TARGET_MODEL}/endpoints`;
const ZDR_URL = "https://openrouter.ai/api/v1/endpoints/zdr";
const STATE_PATH = path.join(getAgentDir(), "pin-openrouter-provider-tui.json");
const CACHE_PATH = path.join(getAgentDir(), "pin-openrouter-provider-tui-cache.json");
const AUTH_PATH = path.join(getAgentDir(), "auth.json");
const MAX_VISIBLE = 12;

type Endpoint = {
  provider_name?: string;
  tag?: string;
  quantization?: string;
  pricing?: {
    prompt?: string;
    completion?: string;
    input_cache_read?: string;
  };
  throughput_last_30m?: { p90?: number } | null;
  max_completion_tokens?: number | null;
};

type ZdrEndpoint = {
  model_id?: string;
  tag?: string;
  safety_retention?: boolean;
};

type ZdrStatus = "yes" | "safety" | "no";
type ZdrFilter = "all" | "only";

type Row = {
  name: string;
  tag: string;
  quantization: string;
  input: number | null;
  output: number | null;
  cacheHit: number | null;
  throughput: number | null;
  zdr: ZdrStatus;
  maxCompletionTokens?: number;
};

type SortKey = "input" | "output" | "cacheHit" | "throughput";
type PinResult = { kind: "pin"; row: Row } | { kind: "clear" } | null;
type SavedPin = { tag?: unknown; maxCompletionTokens?: unknown };

type ChatTool = {
  function?: { strict?: boolean } & Record<string, unknown>;
} & Record<string, unknown>;

type ChatPayload = {
  model?: string;
  tools?: ChatTool[];
  max_tokens?: number;
  max_completion_tokens?: number;
} & Record<string, unknown>;

/** Turn off strict tool mode. Some pinned endpoints reject it. */
function withoutStrictTools(tools: ChatTool[] | undefined): ChatTool[] | undefined {
  return tools?.map((tool) => {
    if (tool.function?.strict !== true) return tool;
    return { ...tool, function: { ...tool.function, strict: false } };
  });
}

function toPerMillion(value: string | undefined): number | null {
  if (!value) return null;
  const parsed = Number(value);
  return Number.isFinite(parsed) ? parsed * 1_000_000 : null;
}

function formatPrice(value: number | null, digits: number): string {
  if (value === null) return "-";
  return `$${value.toFixed(digits)}`;
}

function formatThroughput(value: number | null): string {
  if (value === null) return "-";
  return `${Math.round(value)} t/s`;
}

function zdrIcon(status: ZdrStatus): string {
  if (status === "yes") return "✓";
  if (status === "safety") return "⚠";
  return "✗";
}

function readState(): { tag: string; maxCompletionTokens?: number } | null {
  try {
    const raw = JSON.parse(fs.readFileSync(STATE_PATH, "utf8")) as SavedPin;
    if (typeof raw.tag !== "string" || raw.tag.length === 0) return null;
    return {
      tag: raw.tag,
      maxCompletionTokens:
        typeof raw.maxCompletionTokens === "number" && Number.isFinite(raw.maxCompletionTokens)
          ? raw.maxCompletionTokens
          : undefined,
    };
  } catch {
    return null;
  }
}

function writeState(state: { tag: string | null; maxCompletionTokens?: number }): void {
  fs.writeFileSync(STATE_PATH, `${JSON.stringify(state, null, 2)}\n`);
}

function readCache(): Row[] | null {
  try {
    const raw = JSON.parse(fs.readFileSync(CACHE_PATH, "utf8")) as { rows?: unknown };
    if (!Array.isArray(raw.rows)) return null;
    const rows: Row[] = [];
    for (const entry of raw.rows) {
      if (typeof entry !== "object" || entry === null) continue;
      const row = entry as Partial<Row>;
      if (typeof row.name !== "string" || typeof row.tag !== "string") continue;
      rows.push({
        name: row.name,
        tag: row.tag,
        quantization: typeof row.quantization === "string" ? row.quantization : "unknown",
        input: typeof row.input === "number" ? row.input : null,
        output: typeof row.output === "number" ? row.output : null,
        cacheHit: typeof row.cacheHit === "number" ? row.cacheHit : null,
        throughput: typeof row.throughput === "number" ? row.throughput : null,
        zdr: row.zdr === "yes" || row.zdr === "safety" || row.zdr === "no" ? row.zdr : "no",
        maxCompletionTokens:
          typeof row.maxCompletionTokens === "number" ? row.maxCompletionTokens : undefined,
      });
    }
    return rows;
  } catch {
    return null;
  }
}

function writeCache(rows: Row[]): void {
  fs.writeFileSync(CACHE_PATH, `${JSON.stringify({ rows }, null, 2)}\n`);
}

function rowsSignature(rows: Row[]): string {
  return JSON.stringify(
    [...rows]
      .sort((a, b) => a.tag.localeCompare(b.tag))
      .map((row) => [
        row.tag,
        row.name,
        row.quantization,
        row.input,
        row.output,
        row.cacheHit,
        row.throughput,
        row.zdr,
        row.maxCompletionTokens ?? null,
      ]),
  );
}

function readOpenRouterKey(): string | undefined {
  try {
    const raw = JSON.parse(fs.readFileSync(AUTH_PATH, "utf8")) as {
      openrouter?: { key?: unknown };
    };
    return typeof raw.openrouter?.key === "string" ? raw.openrouter.key : undefined;
  } catch {
    return undefined;
  }
}

async function fetchRows(): Promise<Row[]> {
  const apiKey = readOpenRouterKey();
  const headers: Record<string, string> = apiKey ? { Authorization: `Bearer ${apiKey}` } : {};
  const [response, zdrResponse] = await Promise.all([
    fetch(ENDPOINTS_URL, { headers, signal: AbortSignal.timeout(10_000) }),
    fetch(ZDR_URL, { signal: AbortSignal.timeout(10_000) }),
  ]);
  if (!response.ok) {
    throw new Error(`OpenRouter returned HTTP ${response.status}`);
  }
  if (!zdrResponse.ok) {
    throw new Error(`OpenRouter ZDR list returned HTTP ${zdrResponse.status}`);
  }
  const payload = (await response.json()) as { data?: { endpoints?: Endpoint[] } };
  const zdrPayload = (await zdrResponse.json()) as { data?: ZdrEndpoint[] };
  const endpoints = payload.data?.endpoints ?? [];

  const safetyByTag = new Map<string, boolean>();
  for (const entry of zdrPayload.data ?? []) {
    if (entry.model_id === TARGET_MODEL && typeof entry.tag === "string") {
      safetyByTag.set(entry.tag, entry.safety_retention === true);
    }
  }

  const rows = endpoints.flatMap((endpoint) => {
    const tag = endpoint.tag;
    if (typeof tag !== "string" || tag.length === 0) return [];
    const safetyRetention = safetyByTag.get(tag);
    const zdr: ZdrStatus =
      safetyRetention === undefined ? "no" : safetyRetention ? "safety" : "yes";
    return [
      {
        name: endpoint.provider_name?.trim() || tag,
        tag,
        quantization: endpoint.quantization ?? "unknown",
        input: toPerMillion(endpoint.pricing?.prompt),
        output: toPerMillion(endpoint.pricing?.completion),
        cacheHit: toPerMillion(endpoint.pricing?.input_cache_read),
        throughput:
          typeof endpoint.throughput_last_30m?.p90 === "number"
            ? endpoint.throughput_last_30m.p90
            : null,
        zdr,
        maxCompletionTokens:
          typeof endpoint.max_completion_tokens === "number" && endpoint.max_completion_tokens > 0
            ? endpoint.max_completion_tokens
            : undefined,
      },
    ];
  });
  if (rows.length === 0) throw new Error(`OpenRouter returned no endpoints for ${TARGET_NAME}`);
  return rows;
}

function sortRows(rows: Row[], key: SortKey, ascending: boolean): Row[] {
  return [...rows].sort((left, right) => {
    const a = left[key];
    const b = right[key];
    if (a === null && b === null) return left.name.localeCompare(right.name);
    if (a === null) return 1;
    if (b === null) return -1;
    const difference = ascending ? a - b : b - a;
    return difference !== 0 ? difference : left.name.localeCompare(right.name);
  });
}

function sortLabel(key: SortKey): string {
  if (key === "input") return "input";
  if (key === "output") return "output";
  if (key === "throughput") return "throughput";
  return "cache hit";
}

export default function (pi: ExtensionAPI) {
  pi.on("before_provider_request", (event) => {
    const payload = event.payload as ChatPayload;
    const model = payload.model ?? "";
    if (model !== TARGET_MODEL && !model.startsWith(`${TARGET_MODEL}:`)) return;

    const saved = readState();
    if (!saved) return;

    const maxTokensPatch: Partial<ChatPayload> = {};
    for (const key of ["max_tokens", "max_completion_tokens"] as const) {
      const value = payload[key];
      if (
        saved.maxCompletionTokens !== undefined &&
        value !== undefined &&
        value > saved.maxCompletionTokens
      ) {
        maxTokensPatch[key] = saved.maxCompletionTokens;
      }
    }

    return {
      ...payload,
      ...(payload.tools ? { tools: withoutStrictTools(payload.tools) } : {}),
      ...maxTokensPatch,
      provider: {
        order: [saved.tag],
        allow_fallbacks: false,
      },
    };
  });

  pi.registerCommand("pin", {
    description: `Pin one OpenRouter provider for ${TARGET_NAME}`,
    handler: async (_args, ctx) => {
      if (ctx.mode !== "tui") {
        ctx.ui.notify("/pin requires interactive mode", "error");
        return;
      }

      const cachedRows = readCache();
      const currentTag = readState()?.tag ?? null;

      const result = await ctx.ui.custom<PinResult>((tui, theme, keybindings, done) => {
        const searchInput = new Input({
          placeholder: "search name or handle",
          placeholderStyle: (text) => theme.fg("dim", text),
        });
        let rows: Row[] = cachedRows ?? [];
        let loading = cachedRows === null;
        let errorMessage: string | null = null;
        let notice: string | null = null;
        let noticeTimer: ReturnType<typeof setTimeout> | undefined;
        let closed = false;
        let sortKey: SortKey = "input";
        let ascending = true;
        let zdrFilter: ZdrFilter = "only";
        let selectedIndex = 0;
        let filtered: Row[] = [];
        let cachedWidth: number | undefined;
        let cachedLines: string[] | undefined;
        let focused = true;
        searchInput.focused = true;

        const finish = (value: PinResult) => {
          closed = true;
          if (noticeTimer) clearTimeout(noticeTimer);
          done(value);
        };

        const getFiltered = (): Row[] => {
          const byZdr = zdrFilter === "all" ? rows : rows.filter((row) => row.zdr !== "no");
          const query = searchInput.getValue();
          const matched = query
            ? fuzzyFilter(byZdr, query, (row) => `${row.name} ${row.tag} ${row.quantization}`)
            : byZdr;
          return sortRows(matched, sortKey, ascending);
        };

        const invalidate = () => {
          cachedWidth = undefined;
          cachedLines = undefined;
          searchInput.invalidate();
        };

        const refresh = (resetSelection: boolean) => {
          filtered = getFiltered();
          if (resetSelection) selectedIndex = 0;
          selectedIndex = Math.min(selectedIndex, Math.max(0, filtered.length - 1));
          invalidate();
          tui.requestRender();
        };

        filtered = getFiltered();

        fetchRows()
          .then((freshRows) => {
            const previousSignature = cachedRows ? rowsSignature(cachedRows) : null;
            const nextSignature = rowsSignature(freshRows);
            writeCache(freshRows);
            if (closed) return;

            const changed = previousSignature !== null && previousSignature !== nextSignature;
            rows = freshRows;
            loading = false;
            errorMessage = null;
            if (changed) {
              notice = "Provider list updated.";
              if (noticeTimer) clearTimeout(noticeTimer);
              noticeTimer = setTimeout(() => {
                notice = null;
                invalidate();
                tui.requestRender();
              }, 5000);
            }
            refresh(false);
          })
          .catch((error) => {
            if (closed) return;
            const message = error instanceof Error ? error.message : String(error);
            loading = false;
            errorMessage = `Could not load OpenRouter endpoints: ${message}`;
            invalidate();
            tui.requestRender();
          });

        return {
          capturesViewportInput: true,
          get focused() {
            return focused;
          },
          set focused(value: boolean) {
            focused = value;
            searchInput.focused = value;
            invalidate();
          },
          invalidate,
          dispose() {
            closed = true;
            if (noticeTimer) clearTimeout(noticeTimer);
          },
          render(width: number): string[] {
            if (cachedLines && cachedWidth === width) return cachedLines;

            const lines: string[] = [];
            const arrow = ascending ? "↑" : "↓";
            const title = theme.fg("accent", `Pin provider for ${TARGET_NAME}`);
            const status = errorMessage
              ? theme.fg("error", errorMessage)
              : notice
                ? theme.fg("success", notice)
                : "";
            if (status) {
              const fittedStatus = truncateToWidth(
                status,
                Math.max(1, width - visibleWidth(title) - 1),
              );
              const gap = Math.max(1, width - visibleWidth(title) - visibleWidth(fittedStatus));
              lines.push(`${title}${" ".repeat(gap)}${fittedStatus}`);
            } else {
              lines.push(title);
            }
            lines.push("");
            lines.push(...searchInput.render(width));
            lines.push("");
            lines.push(
              theme.fg(
                "muted",
                `    ${"Name".padEnd(20)} ${"Handle".padEnd(30)} ${"$/M in".padStart(8)} ${"$/M out".padStart(8)} ${"$/M CH".padStart(8)} ${"P90 t/s".padStart(8)} ${"ZDR".padStart(4)}`,
              ),
            );

            if (filtered.length === 0) {
              lines.push(
                theme.fg("muted", loading ? "    Loading providers..." : "    No matching providers"),
              );
            } else {
              const startIndex = Math.max(
                0,
                Math.min(selectedIndex - Math.floor(MAX_VISIBLE / 2), filtered.length - MAX_VISIBLE),
              );
              const endIndex = Math.min(startIndex + MAX_VISIBLE, filtered.length);
              for (let i = startIndex; i < endIndex; i++) {
                const row = filtered[i]!;
                const selected = i === selectedIndex;
                const pinned = row.tag === currentTag;
                const prefix = pinned
                  ? theme.fg("success", selected ? "→ " : "  ")
                  : selected
                    ? theme.fg("accent", "→ ")
                    : "  ";
                const mark = pinned ? theme.fg("success", "✓ ") : "  ";
                const name = row.name.length > 20 ? `${row.name.slice(0, 19)}…` : row.name.padEnd(20);
                const tag = row.tag.length > 30 ? `${row.tag.slice(0, 29)}…` : row.tag.padEnd(30);
                const input = formatPrice(row.input, 3).padStart(8);
                const output = formatPrice(row.output, 2).padStart(8);
                const cacheHit = formatPrice(row.cacheHit, 4).padStart(8);
                const throughput = formatThroughput(row.throughput).padStart(8);
                const zdr = zdrIcon(row.zdr).padStart(4);
                const text = `${name} ${tag} ${input} ${output} ${cacheHit} ${throughput} ${zdr}`;
                const styled = pinned
                  ? theme.fg("success", text)
                  : selected
                    ? theme.fg("accent", text)
                    : theme.fg("text", text);
                lines.push(`${prefix}${mark}${styled}`);
              }
              if (startIndex > 0 || endIndex < filtered.length) {
                lines.push(theme.fg("muted", `    (${selectedIndex + 1}/${filtered.length})`));
              }
            }

            lines.push("");
            lines.push(
              theme.fg(
                "muted",
                `sort: ${sortLabel(sortKey)} ${arrow} · zdr: ${zdrFilter} · current: ${currentTag ?? "none"}`,
              ),
            );
            lines.push(
              theme.fg(
                "dim",
                "type search · Enter pin · Esc cancel · Ctrl+I in · Ctrl+O out · Ctrl+C cache · Ctrl+T t/s · Ctrl+Z zdr · Ctrl+X clear",
              ),
            );

            cachedWidth = width;
            cachedLines = lines.map((line) => truncateToWidth(line, width));
            return cachedLines;
          },
          handleInput(data: string): void {
            if (keybindings.matches(data, "tui.select.up")) {
              if (filtered.length === 0) return;
              selectedIndex = selectedIndex === 0 ? filtered.length - 1 : selectedIndex - 1;
              invalidate();
              tui.requestRender();
              return;
            }

            if (keybindings.matches(data, "tui.select.down")) {
              if (filtered.length === 0) return;
              selectedIndex = selectedIndex === filtered.length - 1 ? 0 : selectedIndex + 1;
              invalidate();
              tui.requestRender();
              return;
            }

            const pageIndex = getSelectPageIndex(
              keybindings,
              data,
              selectedIndex,
              filtered.length,
              MAX_VISIBLE,
            );
            if (pageIndex !== undefined) {
              selectedIndex = pageIndex;
              invalidate();
              tui.requestRender();
              return;
            }

            if (matchesKey(data, Key.ctrl("i"))) {
              if (sortKey === "input") ascending = !ascending;
              else {
                sortKey = "input";
                ascending = true;
              }
              refresh(false);
              return;
            }

            if (matchesKey(data, Key.ctrl("o"))) {
              if (sortKey === "output") ascending = !ascending;
              else {
                sortKey = "output";
                ascending = true;
              }
              refresh(false);
              return;
            }

            if (matchesKey(data, Key.ctrl("c"))) {
              if (sortKey === "cacheHit") ascending = !ascending;
              else {
                sortKey = "cacheHit";
                ascending = true;
              }
              refresh(false);
              return;
            }

            if (matchesKey(data, Key.ctrl("t"))) {
              if (sortKey === "throughput") ascending = !ascending;
              else {
                sortKey = "throughput";
                ascending = false;
              }
              refresh(false);
              return;
            }

            if (matchesKey(data, Key.ctrl("z"))) {
              zdrFilter = zdrFilter === "all" ? "only" : "all";
              refresh(true);
              return;
            }

            if (matchesKey(data, Key.ctrl("x"))) {
              finish({ kind: "clear" });
              return;
            }

            if (keybindings.matches(data, "tui.select.confirm")) {
              const row = filtered[selectedIndex];
              if (row) finish({ kind: "pin", row });
              return;
            }

            if (keybindings.matches(data, "tui.select.cancel")) {
              finish(null);
              return;
            }

            const previousQuery = searchInput.getValue();
            searchInput.handleInput(data);
            if (searchInput.getValue() !== previousQuery) {
              refresh(true);
            }
          },
        };
      });

      if (!result) return;

      if (result.kind === "clear") {
        writeState({ tag: null });
        ctx.ui.notify(`Cleared the ${TARGET_NAME} provider pin`, "info");
        return;
      }

      writeState({ tag: result.row.tag, maxCompletionTokens: result.row.maxCompletionTokens });
      ctx.ui.notify(`Pinned ${result.row.name} (${result.row.tag})`, "info");
    },
  });
}
