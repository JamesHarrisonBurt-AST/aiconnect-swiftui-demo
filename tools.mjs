// All data is fictional; tools have no side effects, credentials, or network access.
const release = Object.freeze({
  name: "Northstar 2.4", environment: "fictional demo", crashFreeSessions: 99.92,
  crashFreeTarget: 99.90, p95LaunchMs: 760, launchTargetMs: 900,
  openBlockers: ["VoiceOver focus after modal dismissal", "Rollback drill not signed off"],
  owners: { mobile: "Mobile team", quality: "QA team", rollout: "Release lead" }
});
const checks = Object.freeze([
  { area: "accessibility", check: "VoiceOver focus after modal dismissal", state: "blocked", priority: "P0", evidence: "Focus returns to an offscreen element." },
  { area: "accessibility", check: "Dynamic Type", state: "pass", priority: "P1", evidence: "No clipping in accessibility sizes in sample report." },
  { area: "accessibility", check: "Reduce Motion", state: "pass", priority: "P1", evidence: "Motion is suppressed in sample report." },
  { area: "rollout", check: "Rollback drill", state: "pending", priority: "P0", evidence: "Release lead sign-off not recorded." },
  { area: "performance", check: "Launch latency", state: "pass", priority: "P1", evidence: "760 ms against 900 ms budget." },
  { area: "performance", check: "Crash-free sessions", state: "pass", priority: "P0", evidence: "99.92% against 99.90% target." }
]);
const options = Object.freeze([
  { name: "Immediate full release", exposurePercent: 100, reversible: false, note: "High blast radius; not suitable while P0 checks are incomplete." },
  { name: "Staged rollout", exposurePercent: 5, reversible: true, note: "Pause before each stage. Stop if crash-free drops below 99.90% or p95 launch exceeds 900 ms." },
  { name: "Internal pilot", exposurePercent: 0, reversible: true, note: "Release internally while P0 issues are resolved and rollback drill completes." }
]);
const schema = (properties = {}, required = []) => ({type:"object", properties, required, additionalProperties:false});
const definitions = [
  {name:"get_release_brief", description:"Get the fictional Northstar release metrics, owners, and blockers.", inputSchema:schema()},
  {name:"get_quality_checks", description:"Read fictional quality checks by area, or all checks.", inputSchema:schema({area:{type:"string",enum:["all","accessibility","rollout","performance"]}},["area"])},
  {name:"compare_rollout_options", description:"Read fictional rollout options and health gates; no deployment action.", inputSchema:schema()}
];
function validate(args, allowed, required = []) {
  if (args === null || typeof args !== "object" || Array.isArray(args)) throw new Error("Expected an argument object");
  if (Object.keys(args).some(key => !allowed.includes(key))) throw new Error("Unexpected argument");
  if (required.some(key => !Object.hasOwn(args,key))) throw new Error("Missing required argument");
}
export function createToolSource(onTrace = () => {}) {
  return {
    async listTools() { return structuredClone(definitions); },
    async callTool(name, args = {}) {
      const started = performance.now();
      let status = "ok";
      try {
        switch(name) {
          case "get_release_brief":
            validate(args, []);
            return JSON.stringify(release);
          case "get_quality_checks": {
            validate(args,["area"],["area"]);
            if (!["all","accessibility","rollout","performance"].includes(args.area)) throw new Error("Invalid area");
            return JSON.stringify(checks.filter(item => args.area === "all" || item.area === args.area));
          }
          case "compare_rollout_options":
            validate(args, []);
            return JSON.stringify(options);
          default: throw new Error("Unknown tool");
        }
      } catch (error) { status = "rejected"; throw error; }
      finally {
        // Never trace arguments or conversation text.
        const known = definitions.some(item => item.name === name);
        try {
          onTrace({name:known ? name : "unknown_tool",status,durationMs:Math.round(performance.now()-started)});
        } catch { /* telemetry cannot change a tool result */ }
      }
    }
  };
}
