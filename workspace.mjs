import { createToolSource } from "./tools.mjs";
const chat = document.querySelector("aiconnect-chat");
const events = document.querySelector("#events");
const status = document.querySelector("#sdk-status");
const fallback = document.querySelector("#sdk-fallback");
const initial = "No calls yet. Ask the reviewer about the release.";
function clearTrace() {
  const li = document.createElement("li");
  li.id = "empty";
  li.textContent = initial;
  events.replaceChildren(li);
}
document.querySelector("#clear").addEventListener("click", clearTrace);
document.querySelector("#retry").addEventListener("click", () => location.reload());
chat.tools = createToolSource(entry => {
  document.querySelector("#empty")?.remove();
  const li = document.createElement("li");
  li.className = entry.status === "rejected" ? "rejected" : "";
  li.textContent = entry.name + " · " + entry.status + " · " + entry.durationMs + "ms";
  events.prepend(li);
  while (events.children.length > 30) events.lastElementChild.remove();
});
const script = document.createElement("script");
script.src = "https://cdn.jsdelivr.net/npm/@tensorpass/aiconnect-elements@0.1.30/dist/aiconnect-elements.js";
script.async = true;
const unavailable = () => {
  status.textContent = "SDK unavailable";
  status.classList.remove("ok");
  status.classList.add("warn");
  fallback.hidden = false;
  chat.hidden = true;
};
const timer = setTimeout(unavailable, 15000);
script.addEventListener("error", () => { clearTimeout(timer); unavailable(); });
customElements.whenDefined("aiconnect-chat").then(() => {
  clearTimeout(timer);
  status.textContent = "SDK loaded";
  status.classList.remove("warn");
  status.classList.add("ok");
  fallback.hidden = true;
  chat.hidden = false;
});
document.head.append(script);
