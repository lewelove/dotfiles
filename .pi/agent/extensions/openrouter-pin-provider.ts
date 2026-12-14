import type { ExtensionAPI } from "@earendil-works/pi-coding-agent";

// const ALLOW_FALLBACKS = false;
const ALLOW_FALLBACKS = true;

const TIERS = ["fp8", "fp4", "mxfp4", "flex", "nitro", "floor"];
const TIER_SUFFIX = /:(fp8|fp4|mxfp4|flex|nitro|floor)$/;

const PROVIDER_PINS: Record<
  string,
  { order: string[]; allowFallbacks?: boolean }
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
      "crusoe/fp8",
      // "relace/fp4",
    ],
    allowFallbacks: false,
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

type ChatPayload = { model?: string } & Record<string, unknown>;

export default function (pi: ExtensionAPI) {
  pi.on("before_provider_request", (event) => {
    const payload = event.payload as ChatPayload;
    const model = (payload.model ?? "").replace(TIER_SUFFIX, "");
    const pin = PROVIDER_PINS[model];

    if (!pin) {
      return;
    }

    const tier = tierOf(pin.order);

    return {
      ...payload,
      model: tier ? `${model}:${tier}` : model,
      provider: {
        order: pin.order,
        allow_fallbacks: pin.allowFallbacks ?? ALLOW_FALLBACKS,
      },
    };
  });
}
