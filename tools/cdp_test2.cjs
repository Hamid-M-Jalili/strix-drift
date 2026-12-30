// CDP test v2: load game, dismiss overlay, hold W, read Godot state via console bridge.
const DEBUG_PORT = process.env.CDP_PORT || 18800;
const GAME_URL = process.env.GAME_URL || "http://127.0.0.1:8099/web/index.html";

async function main() {
  const res = await fetch(`http://127.0.0.1:${DEBUG_PORT}/json/new?${encodeURIComponent(GAME_URL)}`, { method: "PUT" });
  if (!res.ok) throw new Error(`json/new failed: ${res.status}`);
  const target = await res.json();
  console.log("TARGET:", target.id);

  const ws = new WebSocket(target.webSocketDebuggerUrl);
  let msgId = 0;
  const pending = new Map();
  const consoleLines = [];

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
      }, 20000);
    });

  ws.onmessage = (ev) => {
    const msg = JSON.parse(typeof ev.data === "string" ? ev.data : ev.data.toString());
    if (msg.id && pending.has(msg.id)) {
      const { resolve, reject } = pending.get(msg.id);
      pending.delete(msg.id);
      if (msg.error) reject(new Error(JSON.stringify(msg.error)));
      else resolve(msg.result);
    } else if (msg.method === "Runtime.consoleAPICalled") {
      const text = msg.params.args.map((a) => a.value ?? a.description ?? "").join(" ");
      consoleLines.push(text);
      if (/STATE:|ERROR|SCRIPT ERROR/.test(text)) console.log("[game]", text.slice(0, 400));
    } else if (msg.method === "Runtime.exceptionThrown") {
      console.log("[EXCEPTION]", JSON.stringify(msg.params.exceptionDetails).slice(0, 400));
    }
  };

  await new Promise((resolve, reject) => {
    ws.onopen = resolve;
    ws.onerror = reject;
  });
  await send("Runtime.enable");
  await send("Page.enable");

  console.log("booting engine (12s)...");
  await new Promise((r) => setTimeout(r, 12000));

  // Dismiss overlay with a real click at page center
  await send("Input.dispatchMouseEvent", { type: "mousePressed", x: 640, y: 360, button: "left", clickCount: 1 });
  await send("Input.dispatchMouseEvent", { type: "mouseReleased", x: 640, y: 360, button: "left", clickCount: 1 });
  await new Promise((r) => setTimeout(r, 500));

  // Hold W for 3 seconds
  console.log("holding W for 3s...");
  await send("Input.dispatchKeyEvent", { type: "rawKeyDown", windowsVirtualKeyCode: 87, code: "KeyW", key: "w" });
  await send("Input.dispatchKeyEvent", { type: "keyDown", windowsVirtualKeyCode: 87, code: "KeyW", key: "w", text: "w" });
  await new Promise((r) => setTimeout(r, 3000));
  await send("Input.dispatchKeyEvent", { type: "keyUp", windowsVirtualKeyCode: 0, code: "KeyW", key: "w" });
  await new Promise((r) => setTimeout(r, 1500));

  const shot = await send("Page.captureScreenshot", { format: "png" });
  require("fs").writeFileSync("/tmp/drift-shot3.png", Buffer.from(shot.data, "base64"));
  console.log("shot3 saved");

  const stateLines = consoleLines.filter((l) => l.startsWith("STATE:"));
  console.log("STATE LINES:", stateLines.length);
  stateLines.slice(-3).forEach((l) => console.log(l.slice(0, 300)));

  ws.close();
  console.log("DONE");
  process.exit(0);
}

main().catch((e) => {
  console.error("FAIL:", e.message);
  process.exit(1);
});
