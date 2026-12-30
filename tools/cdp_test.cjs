// CDP test: load the Godot web game, check console, test keyboard input, screenshot.
const DEBUG_PORT = process.env.CDP_PORT || 18800;
const GAME_URL = process.env.GAME_URL || "http://127.0.0.1:8099/web/index.html";

async function main() {
  // Create a fresh tab pointing at the game
  const res = await fetch(`http://127.0.0.1:${DEBUG_PORT}/json/new?${encodeURIComponent(GAME_URL)}`, { method: "PUT" });
  if (!res.ok) throw new Error(`json/new failed: ${res.status} ${await res.text()}`);
  const target = await res.json();
  console.log("TARGET:", target.id, target.url);

  const ws = new WebSocket(target.webSocketDebuggerUrl);
  let msgId = 0;
  const pending = new Map();
  const events = [];

  const send = (method, params = {}) =>
    new Promise((resolve, reject) => {
      const id = ++msgId;
      pending.set(id, { resolve, reject });
      ws.send(JSON.stringify({ id, method, params }));
      setTimeout(() => {
        if (pending.has(id)) {
          pending.delete(id);
          reject(new Error(`timeout: ${method}`));
        }
      }, 30000);
    });

  ws.onmessage = (ev) => {
    const msg = JSON.parse(typeof ev.data === "string" ? ev.data : ev.data.toString());
    if (msg.id && pending.has(msg.id)) {
      const { resolve, reject } = pending.get(msg.id);
      pending.delete(msg.id);
      if (msg.error) reject(new Error(JSON.stringify(msg.error)));
      else resolve(msg.result);
    } else if (msg.method) {
      events.push(msg);
      if (msg.method === "Runtime.consoleAPICalled") {
        const text = msg.params.args.map((a) => a.value ?? a.description ?? "").join(" ");
        console.log("[console]", text.slice(0, 300));
      } else if (msg.method === "Runtime.exceptionThrown") {
        console.log("[EXCEPTION]", JSON.stringify(msg.params.exceptionDetails).slice(0, 500));
      } else if (msg.method === "Log.entryAdded") {
        console.log(`[log:${msg.params.entry.level}]`, msg.params.entry.text.slice(0, 300));
      }
    }
  };

  await new Promise((resolve, reject) => {
    ws.onopen = resolve;
    ws.onerror = reject;
  });

  await send("Runtime.enable");
  await send("Page.enable");
  await send("Log.enable");

  // Wait for the engine to boot (wasm is 32MB; give it time)
  console.log("waiting for engine boot...");
  await new Promise((r) => setTimeout(r, 12000));

  // Screenshot 1: initial state
  const shot1 = await send("Page.captureScreenshot", { format: "png" });
  require("fs").writeFileSync("/tmp/drift-shot1.png", Buffer.from(shot1.data, "base64"));
  console.log("shot1 saved");

  // Focus the canvas via JS, then dispatch keyboard events through CDP
  await send("Runtime.evaluate", {
    expression: `document.querySelector('canvas') && document.querySelector('canvas').focus(); 'focused:' + (document.activeElement && document.activeElement.tagName)`,
  }).then((r) => console.log("focus check:", JSON.stringify(r.result)));

  // Press and hold W for 2 seconds (key down, wait, key up)
  const keyW = (type, modifiers = 0) =>
    send("Input.dispatchKeyEvent", {
      type, // keyDown | keyUp | char
      windowsVirtualKeyCode: type === "keyUp" ? 0 : 87,
      nativeVirtualKeyCode: type === "keyUp" ? 0 : 87,
      key: type === "keyUp" ? "w" : "W",
      code: "KeyW",
      modifiers,
    });

  console.log("pressing W...");
  await send("Input.dispatchKeyEvent", { type: "rawKeyDown", windowsVirtualKeyCode: 87, code: "KeyW", key: "w" });
  await send("Input.dispatchKeyEvent", { type: "keyDown", windowsVirtualKeyCode: 87, code: "KeyW", key: "w", text: "w" });
  await new Promise((r) => setTimeout(r, 2500));
  await send("Input.dispatchKeyEvent", { type: "keyUp", windowsVirtualKeyCode: 0, code: "KeyW", key: "w" });

  // Screenshot 2: after holding W
  const shot2 = await send("Page.captureScreenshot", { format: "png" });
  require("fs").writeFileSync("/tmp/drift-shot2.png", Buffer.from(shot2.data, "base64"));
  console.log("shot2 saved");

  // Check game state from within the page if exposed (Godot web exposes nothing by default,
  // but we can at least check the canvas exists and page title)
  const title = await send("Runtime.evaluate", { expression: "document.title" });
  console.log("title:", JSON.stringify(title.result));

  ws.close();
  console.log("DONE");
}

main().catch((e) => {
  console.error("FAIL:", e.message);
  process.exit(1);
});
