/**
 * Refuses Agent calls that ask for more effort than SUBAGENT_EFFORT_CAP, so the
 * model re-issues them within the cap. CLAUDE_CODE_SUBAGENT_EFFORT sets the
 * effort of subagents whose call and definition name none, independently of it.
 *
 * Forks are skipped, as they always run at their parent's effort, and so are
 * calls that name no effort, including agents whose definition pins one.
 */
import type { On } from "claude-code";

const EFFORT_LEVELS = ["low", "medium", "high", "xhigh", "max"] as const;
type EffortLevel = (typeof EFFORT_LEVELS)[number];

const SUBAGENT_EFFORT_CAP: EffortLevel = "xhigh";

function rank(level: EffortLevel): number {
  return EFFORT_LEVELS.indexOf(level);
}

export function registerEffortCap(on: On): void {
  on("tool.call", { tool: "Agent" }, async (_$, e, next) => {
    if (e.subagent_type === "fork" || !e.effort) return next(e);
    if (rank(e.effort) <= rank(SUBAGENT_EFFORT_CAP)) return next(e);

    return {
      deny: `Subagent effort is capped at ${SUBAGENT_EFFORT_CAP}. Re-issue the call with effort at or below ${SUBAGENT_EFFORT_CAP}, or omit effort.`,
    };
  });
}
