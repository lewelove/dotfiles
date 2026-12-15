import type { ExtensionAPI } from "@earendil-works/pi-coding-agent";

// const ALLOW_FALLBACKS = false;
const ALLOW_FALLBACKS = true;

const TIERS = ["fp8", "fp4", "mxfp4", "flex", "nitro", "floor"];
const TIER_SUFFIX = /:(fp8|fp4|mxfp4|flex|nitro|floor)$/;

const PROVIDER_PINS: Record<
  string,
  {
    order: string[];
    allowFallbacks?: boolean;
    strictTools?: boolean;
    maxTokens?: number;
  }
> = {
  "deepseek/deepseek-v4.1-flash-1017": {
    order: [
      // "pearl-research/fp8",
      // "deepinfra/fp8",
      "cohere/fp8",
      // "pareto-inference/fp8",
    ],
  },
  "deepseek/deepseek-v4.1-flash-1214": {
    order: [
      "deepinfra/fp8",
      // "parasail/fp8",
      // "crusoe/fp8",
      // "relace/fp4",
    ],
    allowFallbacks: false,
    // DeepInfra allows at most 393216 output tokens.
    maxTokens: 393216,
  },
  "google/gemini-4-neon": {
    order: ["google-ai-studio/flex"],
    allowFallbacks: false,
  },
};

/** Reads the tier from the first provider: "crusoe/fp8" gives "fp8". */
function tierOf(order: string[]): string | undefined {
  const suffix = order[0]?.split("/")[1];
  return suffix && TIERS.includes(suffix) ? suffix : undefined;
}

type ChatTool = {
  function?: { strict?: boolean } & Record<string, unknown>;
} & Record<string, unknown>;

type ChatPayload = {
  model?: string;
  tools?: ChatTool[];
  max_tokens?: number;
  max_completion_tokens?: number;
} & Record<string, unknown>;

/** Turn off strict tool mode. Pinned endpoints often do not support it. */
function withoutStrictTools(tools: ChatTool[] | undefined): ChatTool[] | undefined {
  return tools?.map((tool) => {
    if (tool.function?.strict !== true) return tool;
    return { ...tool, function: { ...tool.function, strict: false } };
  });
}

export default function (pi: ExtensionAPI) {
  pi.on("before_provider_request", (event) => {
    const payload = event.payload as ChatPayload;
    const model = (payload.model ?? "").replace(TIER_SUFFIX, "");
    const pin = PROVIDER_PINS[model];

    if (!pin) {
      return;
    }

    const tier = tierOf(pin.order);
    const tools = pin.strictTools ? payload.tools : withoutStrictTools(payload.tools);

    // Lower the output limit if the pinned provider allows less.
    const maxTokensPatch: Partial<ChatPayload> = {};
    const limit = pin.maxTokens;
    for (const key of ["max_tokens", "max_completion_tokens"] as const) {
      const value = payload[key];
      if (limit !== undefined && value !== undefined && value > limit) {
        maxTokensPatch[key] = limit;
      }
    }

    return {
      ...payload,
      ...(payload.tools ? { tools } : {}),
      ...maxTokensPatch,
      model: tier ? `${model}:${tier}` : model,
      provider: {
        order: pin.order,
        allow_fallbacks: pin.allowFallbacks ?? ALLOW_FALLBACKS,
      },
    };
  });
}
