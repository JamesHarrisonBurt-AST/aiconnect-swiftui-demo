import test from "node:test";
import assert from "node:assert/strict";
import {createToolSource} from "./tools.mjs";
test("exports exactly three read-only tool definitions", async () => {
  const source = createToolSource();
  const schemas = await source.listTools();
  assert.deepEqual(schemas.map(x=>x.name), ["get_release_brief","get_quality_checks","compare_rollout_options"]);
  assert.ok(schemas.every(x=>x.inputSchema.additionalProperties === false));
  schemas[0].name = "changed";
  assert.equal((await source.listTools())[0].name,"get_release_brief");
});
test("release metrics and blockers are grounded in sample evidence", async () => {
  const source = createToolSource();
  const release = JSON.parse(await source.callTool("get_release_brief",{}));
  assert.equal(release.name,"Northstar 2.4");
  assert.equal(release.openBlockers.length,2);
  assert.ok(release.crashFreeSessions >= release.crashFreeTarget);
});
test("quality check filter only returns requested area", async () => {
  const source = createToolSource();
  const results=JSON.parse(await source.callTool("get_quality_checks",{area:"accessibility"}));
  assert.equal(results.length,3);
  assert.ok(results.every(x=>x.area==="accessibility"));
});
test("all checks include rollout and performance", async () => {
  const results=JSON.parse(await createToolSource().callTool("get_quality_checks",{area:"all"}));
  assert.equal(results.length,6);
});
test("rollout options include reversible alternatives", async () => {
  const results=JSON.parse(await createToolSource().callTool("compare_rollout_options",{}));
  assert.ok(results.some(x=>x.reversible));
  assert.ok(results.some(x=>x.exposurePercent===0));
});
test("rejects unknown tools, malformed inputs, unsupported enum and extra keys", async () => {
  const source=createToolSource();
  for(const [name,args] of [["deploy",{}],["get_release_brief",{unexpected:1}],["get_quality_checks",{area:"private"}],["get_quality_checks",{}],["get_quality_checks",null],["get_quality_checks",[]]]) {
    await assert.rejects(()=>source.callTool(name,args));
  }
});
test("trace reveals only known tool name, status and timing", async () => {
  const trace=[];
  const source=createToolSource(x=>trace.push(x));
  await source.callTool("get_quality_checks",{area:"accessibility"});
  await assert.rejects(()=>source.callTool("secret prompt",{token:"never log"}));
  assert.deepEqual(Object.keys(trace[0]).sort(),["durationMs","name","status"]);
  assert.equal(trace[0].status,"ok");
  assert.equal(trace[1].name,"unknown_tool");
  assert.equal(trace[1].status,"rejected");
  assert.ok(!JSON.stringify(trace).includes("secret prompt"));
});
test("observer failure does not compromise tool output", async () => {
  const source=createToolSource(()=>{throw Error("observer error")});
  assert.equal(JSON.parse(await source.callTool("get_release_brief",{})).name,"Northstar 2.4");
});
