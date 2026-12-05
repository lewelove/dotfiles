import type { ExtensionAPI } from "@earendil-works/pi-coding-agent";

// const ALLOW_FALLBACKS = false;
const ALLOW_FALLBACKS = true;

const TIER_SUFFIX = /:(fp8|fp4|mxfp4|flex|nitro|floor)$/;

const PROVIDER_PINS: Record<
  string,
  { order: string[]; tier?: string; allowFallbacks?: boolean }
> = {
  "deepseek/deepseek-v4.1-flash-1017": {
    order: [
      // "pearl-research/fp8",
      // "deepinfra/fp8",
      "cohere/fp8",
      // "pareto-inference/fp8",
    ],
    tier: "fp8",
  },
  "google/gemini-4-neon": {
    order: ["google-ai-studio/flex"],
    allowFallbacks: false,
  },
};

type ChatPayload = { model?: string } & Record<string, unknown>;

export default function (pi: ExtensionAPI) {
  pi.on("before_provider_request", (event) => {
    const payload = event.payload as ChatPayload;
    const model = (payload.model ?? "").replace(TIER_SUFFIX, "");
    const pin = PROVIDER_PINS[model];

    if (!pin) {
      return;
    }

    return {
      ...payload,
      model: pin.tier ? `${model}:${pin.tier}` : model,
      provider: {
        order: pin.order,
        allow_fallbacks: pin.allowFallbacks ?? ALLOW_FALLBACKS,
      },
    };
  });
}
