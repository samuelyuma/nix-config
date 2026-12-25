import { execFile } from "node:child_process";
import { randomUUID } from "node:crypto";
import fs from "node:fs";
import net from "node:net";
import os from "node:os";
import path from "node:path";
import { promisify } from "node:util";

const execFileAsync = promisify(execFile);

const HC_BIN = process.env.HC_BIN || "hc";
const HERDR_APP_BIN = process.env.HERDR_APP_BIN || "herdr-app";
const ENV_PATH =
  process.env.HERDR_DISCORD_ENV ||
  path.join(
    os.homedir(),
    ".config",
    "herdr",
    "plugins",
    "config",
    "herdr-discord-presence",
    ".env",
  );
const POLL_MS = 10_000;

function readConfig() {
  const cfg = {
    clientId: "",
    largeImageKey: "",
    largeImageText: "",
    buttonLabel: "",
    buttonUrl: "",
  };
  let raw = "";
  try {
    raw = fs.readFileSync(ENV_PATH, "utf8");
  } catch {
    return cfg;
  }
  for (const line of raw.split(/\r?\n/)) {
    const trimmed = line.trim();
    if (!trimmed || trimmed.startsWith("#")) continue;
    const eq = trimmed.indexOf("=");
    if (eq === -1) continue;
    const key = trimmed.slice(0, eq).trim();
    let val = trimmed.slice(eq + 1).trim();
    if (
      (val.startsWith('"') && val.endsWith('"')) ||
      (val.startsWith("'") && val.endsWith("'"))
    ) {
      val = val.slice(1, -1);
    }
    if (key === "DISCORD_CLIENT_ID") cfg.clientId = val;
    if (key === "DISCORD_LARGE_IMAGE_KEY") cfg.largeImageKey = val;
    if (key === "DISCORD_LARGE_IMAGE_TEXT") cfg.largeImageText = val;
    if (key === "DISCORD_BUTTON_LABEL") cfg.buttonLabel = val;
    if (key === "DISCORD_BUTTON_URL") cfg.buttonUrl = val;
  }
  return cfg;
}

function findDiscordSocket() {
  const dirs = [
    process.env.XDG_RUNTIME_DIR,
    process.env.TMPDIR,
    process.env.TMP,
    process.env.TEMP,
    "/tmp",
  ].filter(Boolean);

  for (const dir of dirs) {
    for (let i = 0; i < 10; i++) {
      const candidate = path.join(dir, `discord-ipc-${i}`);
      try {
        if (fs.existsSync(candidate)) return candidate;
      } catch {
        // Ignore unreadable paths.
      }
    }
  }
  return null;
}

function encodeFrame(op, payload) {
  const body = Buffer.from(JSON.stringify(payload), "utf8");
  const header = Buffer.alloc(8);
  header.writeInt32LE(op, 0);
  header.writeInt32LE(body.length, 4);
  return Buffer.concat([header, body]);
}

function clip(text, max) {
  return text.length > max ? `${text.slice(0, max - 1)}…` : text;
}

async function execJson(bin, args) {
  const { stdout } = await execFileAsync(bin, args, { timeout: 5_000 });
  return JSON.parse(stdout);
}

async function buildActivity(cfg, startTimestamp) {
  let appStatus;
  try {
    appStatus = await execJson(HERDR_APP_BIN, ["status"]);
  } catch {
    return null;
  }

  let hcData;
  try {
    hcData = await execJson(HC_BIN, ["ls", "--json"]);
  } catch {
    return {
      details: "Herdr",
      state: "running",
      timestamps: { start: startTimestamp },
      instance: false,
    };
  }

  const terminals = Array.isArray(hcData?.terminals) ? hcData.terminals : [];
  const agents = terminals.filter((t) => t.state === "live" && t.status);

  let details = "Herdr";
  let state = "idle";

  if (agents.length > 0) {
    const working = agents.filter((a) => a.status === "working").length;
    const focused =
      agents.find((a) => a.address === appStatus?.agent) ??
      agents.find((a) => a.status === "working") ??
      agents[0];
    const spaceName =
      typeof focused.where === "string"
        ? focused.where.split(" / ")[0].trim()
        : "";
    const cwdName =
      typeof focused.cwd === "string"
        ? focused.cwd.split("/").filter(Boolean).pop() || ""
        : "";
    details = spaceName && spaceName !== "~" ? spaceName : cwdName || "Herdr";
    const name = focused.agent || "agent";
    const status = focused.status || "running";
    state =
      agents.length === 1
        ? `${name} · ${status}`
        : `${name} · ${status} · ${working}/${agents.length} working`;
  }

  const activity = {
    details: clip(details, 128),
    state: clip(state, 128),
    timestamps: { start: startTimestamp },
    instance: false,
  };

  if (cfg.largeImageKey) {
    activity.assets = {
      large_image: cfg.largeImageKey,
      ...(cfg.largeImageText
        ? { large_text: clip(cfg.largeImageText, 128) }
        : {}),
    };
  }

  if (cfg.buttonLabel && cfg.buttonUrl) {
    activity.buttons = [
      { label: clip(cfg.buttonLabel, 32), url: cfg.buttonUrl },
    ];
  }

  return activity;
}

class DiscordIpc {
  constructor(clientId) {
    this.clientId = clientId;
    this.socket = null;
    this.ready = false;
    this.buffer = Buffer.alloc(0);
    this.lastKey = "";
  }

  async connect() {
    if (this.socket && this.ready) return true;
    const socketPath = findDiscordSocket();
    if (!socketPath) return false;

    return await new Promise((resolve) => {
      const sock = net.createConnection(socketPath);
      this.socket = sock;
      this.ready = false;
      this.buffer = Buffer.alloc(0);
      this.lastKey = "";

      const finish = (ok) => {
        if (!ok) {
          this.disconnect();
        }
        resolve(ok);
      };

      const timeout = setTimeout(() => finish(false), 4_000);

      sock.once("connect", () => {
        sock.write(encodeFrame(0, { v: 1, client_id: this.clientId }));
      });

      sock.on("data", (chunk) => {
        this.buffer = Buffer.concat([this.buffer, chunk]);
        while (this.buffer.length >= 8) {
          const op = this.buffer.readInt32LE(0);
          const len = this.buffer.readInt32LE(4);
          if (this.buffer.length < 8 + len) break;
          const body = this.buffer.subarray(8, 8 + len).toString("utf8");
          this.buffer = this.buffer.subarray(8 + len);
          if (op === 1) {
            try {
              const msg = JSON.parse(body);
              if (msg.evt === "READY") {
                this.ready = true;
                clearTimeout(timeout);
                finish(true);
              }
            } catch {
              // Ignore malformed frames.
            }
          } else if (op === 2) {
            clearTimeout(timeout);
            finish(false);
          }
        }
      });

      sock.on("error", () => {
        clearTimeout(timeout);
        finish(false);
      });

      sock.on("close", () => {
        clearTimeout(timeout);
        this.socket = null;
        this.ready = false;
        this.lastKey = "";
      });
    });
  }

  setActivity(activity) {
    if (!this.socket || !this.ready) return;
    const key = activity ? JSON.stringify({ d: activity.details, s: activity.state }) : "null";
    if (key === this.lastKey) return;
    this.lastKey = key;
    this.socket.write(
      encodeFrame(1, {
        cmd: "SET_ACTIVITY",
        args: { pid: process.pid, activity },
        nonce: randomUUID(),
      }),
    );
  }

  disconnect() {
    if (this.socket) {
      try {
        this.socket.destroy();
      } catch {
        // Ignore close errors.
      }
      this.socket = null;
    }
    this.ready = false;
    this.lastKey = "";
  }
}

async function main() {
  let cfg = readConfig();
  if (!cfg.clientId) {
    console.error(`herdr-discord-presence: DISCORD_CLIENT_ID missing in ${ENV_PATH}`);
  }
  const startTimestamp = Math.floor(Date.now() / 1000);
  let client = cfg.clientId ? new DiscordIpc(cfg.clientId) : null;

  const shutdown = () => {
    if (client) {
      client.setActivity(null);
      client.disconnect();
    }
    process.exit(0);
  };
  process.on("SIGINT", shutdown);
  process.on("SIGTERM", shutdown);

  const tick = async () => {
    const nextCfg = readConfig();
    if (!nextCfg.clientId) {
      if (client) {
        client.disconnect();
        client = null;
      }
      cfg = nextCfg;
      return;
    }
    if (nextCfg.clientId !== cfg.clientId || !client) {
      if (client) client.disconnect();
      cfg = nextCfg;
      client = new DiscordIpc(cfg.clientId);
    } else {
      cfg = nextCfg;
    }

    const activity = await buildActivity(cfg, startTimestamp);
    if (!activity) {
      if (client.ready) client.setActivity(null);
      return;
    }

    if (!client.ready) {
      const ok = await client.connect();
      if (!ok) return;
    }
    client.setActivity(activity);
  };

  let tickRunning = false;
  await tick();
  setInterval(() => {
    if (tickRunning) return;
    tickRunning = true;
    tick()
      .catch((err) => {
        console.error("herdr-discord-presence tick error:", err?.message || err);
      })
      .finally(() => {
        tickRunning = false;
      });
  }, POLL_MS);
}

main().catch((err) => {
  console.error("herdr-discord-presence fatal:", err?.message || err);
  process.exit(1);
});
