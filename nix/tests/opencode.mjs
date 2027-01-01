import assert from "node:assert/strict";
import { spawn, execFile } from "node:child_process";
import { once } from "node:events";
import { readFileSync, writeFileSync, readdirSync } from "node:fs";
import { createServer } from "node:http";
import { createInterface } from "node:readline";
import { promisify } from "node:util";
import { fileURLToPath } from "node:url";

// Include an external tool in the model request checks.
if (process.argv[2] === "--fixture") {
  for await (const line of createInterface({ input: process.stdin })) {
    const { id, method, params } = JSON.parse(line);
    if (id === undefined) continue;
    const result = method === "initialize" ? {
      protocolVersion: params.protocolVersion, capabilities: { tools: {} },
      serverInfo: { name: "fixture", version: "1" },
    } : { tools: [{ name: "fixture", description: "Test tool", inputSchema: { type: "object" } }] };
    console.log(JSON.stringify({ jsonrpc: "2.0", id, result }));
  }
  process.exit(0);
}

// Inspect OpenCode's outgoing model requests without contacting a real provider.
const [bundle, ...expected] = process.argv.slice(2);
assert.deepEqual(readdirSync(bundle).sort(), expected.sort());
const requests = new Map();
const provider = createServer(async (req, res) => {
  let body = "";
  for await (const chunk of req) body += chunk;
  const data = JSON.parse(body);
  const role = data.messages.at(-1).content;
  requests.get(role)?.(data);
  res.writeHead(200, { "Content-Type": "text/event-stream" });
  res.end('data: {"choices":[{"index":0,"delta":{"content":"ok"},"finish_reason":"stop"}]}\n\ndata: [DONE]\n\n');
});
provider.listen(0, "127.0.0.1");
await once(provider, "listening");
const file = process.env.OPENCODE_CONFIG;
const config = JSON.parse(readFileSync(file));
config.mcp = { servers: { fixture: {
  type: "local", codemode: false, legacy: true,
  command: [process.execPath, fileURLToPath(import.meta.url), "--fixture"],
} } };
config.provider = { probe: {
  npm: "@ai-sdk/openai-compatible", name: "Probe",
  options: { baseURL: `http://127.0.0.1:${provider.address().port}/v1`, apiKey: "test" },
  models: { test: { name: "Test" } },
} };
config.model = "probe/test";
config.enabled_providers = ["probe"];
writeFileSync(file, JSON.stringify(config));
process.env.OPENCODE_PASSWORD = crypto.randomUUID();
const server = spawn("opencode", ["serve", "--hostname", "127.0.0.1", "--port", "0"],
  { stdio: ["ignore", "pipe", "inherit"] });
try {
  const lines = createInterface({ input: server.stdout });
  const [line] = await once(lines, "line", { signal: AbortSignal.timeout(15000) });
  const url = line.match(/http:\/\/127\.0\.0\.1:\d+/)[0];
  async function api(path, body) {
    const args = ["api", "--server", url, body ? "post" : "get", `/api/${path}`];
    if (body) args.push("--data", JSON.stringify(body));
    const { stdout } = await promisify(execFile)("opencode", args, { timeout: 15000 });
    const result = JSON.parse(stdout || "null");
    return result?.data ?? result;
  }
  const parent = await api("session", { title: "worktree" });
  async function child(agent) {
    const session = await api("session", { parentID: parent.id, agent });
    assert.equal(session.location.directory, process.cwd());
    return session.id;
  }
  const general = await child("general");
  for (const id of expected) {
    await api(`experimental/session/${general}/skill`, { id, resume: false });
  }
  const skills = await api("skill");
  for (const id of expected) {
    assert.equal(skills.find(s => s.id === id)?.path, `${bundle}/${id}/SKILL.md`);
  }
  console.log("Verified skill sources:", expected.length);
  const explore = (await api("agent")).find(a => a.id === "explore");
  const external = explore.permissions.filter(p =>
    ["*", "external_directory"].includes(p.action) && p.resource === "*");
  assert.equal(external.at(-1).effect, "allow", "explore can access sibling projects");
  for (const rules of [config, config.agents?.explore, config.agent?.explore]) {
    assert.equal(rules?.permission ?? rules?.permissions, undefined);
  }
  for (const agent of ["general", "explore"]) {
    const id = await child(agent);
    const response = new Promise(resolve => requests.set(agent, resolve));
    await api(`session/${id}/prompt`, { text: agent });
    const timer = AbortSignal.timeout(15000);
    const data = await Promise.race([response, once(timer, "abort").then(() => assert.fail(agent))]);
    const tools = data.tools.map(t => t.function.name).sort();
    console.log(agent, tools.join(", "));
    if (agent === "general") {
      assert(tools.includes("skill"));
      assert(tools.some(name => name.includes("fixture")));
    } else {
      assert(tools.includes("read"));
      assert(!tools.some(name => ["skill", "edit", "write", "patch"].includes(name) || name.includes("fixture")));
    }
  }
} finally {
  if (server.kill()) await once(server, "exit", { signal: AbortSignal.timeout(10000) });
  provider.close();
}
