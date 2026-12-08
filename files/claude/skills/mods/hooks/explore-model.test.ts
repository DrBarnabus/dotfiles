import type { On } from "claude-code";
import { expect, test } from "claude-code/testing";

function stubSpawn(on: On) {
  on("agent.spawn", (_, e) => ({ model: e.model ?? "inherited", agentId: "a1" }));
}

test("the built-in Explore runs on Haiku", async ($, on) => {
  stubSpawn(on);

  const spawned = await $.agent.spawn({ prompt: "p", subagentType: "Explore" });
  expect(spawned.model).toBe("haiku");
});

test("an Explore call that names a model keeps it", async ($, on) => {
  stubSpawn(on);

  const spawned = await $.agent.spawn({ prompt: "p", subagentType: "Explore", model: "sonnet" });
  expect(spawned.model).toBe("sonnet");
});

test("other subagents keep their model", async ($, on) => {
  stubSpawn(on);

  const spawned = await $.agent.spawn({ prompt: "p", subagentType: "general-purpose" });
  expect(spawned.model).toBe("inherited");
});
