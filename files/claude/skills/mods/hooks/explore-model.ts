/**
 * Runs the built-in Explore subagent on Haiku unless the call names a model,
 * keeping its own prompt and context. Explore otherwise runs on the parent's
 * model, or Opus under Fable.
 */
import type { On } from "claude-code";

const EXPLORE_MODEL = "haiku";

export function registerExploreModel(on: On): void {
  on("agent.spawn", async (_$, e, next) => {
    if (e.subagentType !== "Explore" || e.model || e.resume) return next(e);

    return next({ ...e, model: EXPLORE_MODEL });
  });
}
