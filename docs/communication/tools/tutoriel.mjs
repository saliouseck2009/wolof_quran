#!/usr/bin/env node
/**
 * Edit a tutorial video: node tutoriel.mjs <folder> [--image SECONDS,SECONDS…]
 *
 * The folder holds `montage.json`, `prise.mp4` with `prise.json` (see filmer.py) and, when there is one,
 * the video made by the app. `scene/scene.html` draws each frame in a hidden Chrome; ffmpeg joins them.
 * With --image, only those moments are drawn, into <folder>/essais/, to check them quickly.
 * Needs Node 22 or later, Google Chrome and ffmpeg. The format of montage.json is in videos/README.md.
 */
import { execFileSync, spawn } from "node:child_process";
import { createReadStream, existsSync, mkdirSync, mkdtempSync, readFileSync, readdirSync, rmSync, writeFileSync } from "node:fs";
import { createServer } from "node:http";
import { tmpdir } from "node:os";
import { dirname, join, resolve } from "node:path";
import { fileURLToPath } from "node:url";

const HERE = dirname(fileURLToPath(import.meta.url)), REPO = resolve(HERE, "../../..");
const CHROME = "/Applications/Google Chrome.app/Contents/MacOS/Google Chrome";
const FPS = 60, WORKERS = 5;

const folder = resolve(process.argv[2]);
const still = process.argv[3] === "--image" ? process.argv[4].split(",").map(Number) : null;
const plan = JSON.parse(readFileSync(join(folder, "montage.json"), "utf8"));
const take = JSON.parse(readFileSync(join(folder, "prise.json"), "utf8"));
const work = mkdtempSync(join(tmpdir(), "tutoriel-"));
const run = (tool, ...parts) => execFileSync(tool, parts.map(String), { maxBuffer: 1 << 28, stdio: ["ignore", "pipe", "inherit"] }).toString();

function extract(video, name) {
  mkdirSync(join(work, name));
  run("ffmpeg", "-v", "error", "-i", join(folder, video), "-vf", "setpts=N/60/TB", "-r", 60, "-q:v", 2, join(work, name, "%05d.jpg"));
  return run("ffprobe", "-v", "error", "-select_streams", "v", "-show_entries", "frame=pts_time", "-of", "csv=p=0", join(folder, video))
    .split("\n").map(parseFloat).filter((time) => !Number.isNaN(time));
}

Object.assign(plan, { telephone: take.telephone, taille: take.taille });
plan.images = extract("prise.mp4", "prise");
for (const kind of ["gestes", "montre"]) plan[kind]?.forEach((item, index) => Object.assign(item, { ...take[kind]?.[index], ...item }));
if (plan.resultat) {
  const times = extract(plan.resultat.video, "resultat");
  Object.assign(plan.resultat, { images: times.length, cadence: (times.length - 1) / times.at(-1) });
}
// A passage of a longer film (see film.py) has no closing card, only its length.
plan.fin ??= { de: 1e9, texte: "" };
const total = plan.duree ?? plan.fin.de + plan.fin.duree;

const server = createServer((request, response) => {
  const path = decodeURIComponent(request.url.split("?")[0]);
  const file = path === "/" ? join(HERE, "scene/scene.html") : path === "/icone.png" ? join(REPO, "assets/icon/app_icon.png")
    : path.startsWith("/fonts/") ? join(REPO, path) : join(work, path);
  if (!existsSync(file)) return response.writeHead(404).end();
  const types = { html: "text/html", png: "image/png", jpg: "image/jpeg", ttf: "font/ttf" };
  response.writeHead(200, { "content-type": types[file.split(".").pop()] ?? "application/octet-stream" });
  createReadStream(file).pipe(response);
});
await new Promise((done) => server.listen(0, "127.0.0.1", done));
const address = `http://127.0.0.1:${server.address().port}/`;

const chromes = [];
async function open(number) {
  const profile = join(work, `chrome-${number}`);
  const chrome = spawn(CHROME, ["--headless=new", "--remote-debugging-port=0", `--user-data-dir=${profile}`, "--no-first-run", "--hide-scrollbars",
    "--force-color-profile=srgb", "--disable-extensions", "--window-size=1080,1920", "about:blank"], { stdio: ["ignore", "ignore", "pipe"] });
  chromes.push(chrome);
  const port = await new Promise((done) => chrome.stderr.on("data", (data) => { const found = /127\.0\.0\.1:(\d+)\//.exec(data); if (found) done(found[1]); }));
  const [page] = (await (await fetch(`http://127.0.0.1:${port}/json`)).json()).filter((target) => target.type === "page");
  const socket = new WebSocket(page.webSocketDebuggerUrl), waiting = new Map(), events = new Map();
  await new Promise((done) => socket.addEventListener("open", done, { once: true }));
  let id = 0;
  socket.addEventListener("message", ({ data }) => {
    const message = JSON.parse(data);
    if (message.id) { waiting.get(message.id)(message); waiting.delete(message.id); } else events.get(message.method)?.();
  });
  const send = (method, params = {}) => new Promise((done, fail) => {
    waiting.set(++id, (message) => message.error ? fail(new Error(message.error.message)) : done(message.result));
    socket.send(JSON.stringify({ id, method, params }));
  });
  const evaluate = async (expression) => {
    const { exceptionDetails } = await send("Runtime.evaluate", { expression, awaitPromise: true });
    if (exceptionDetails) throw new Error(exceptionDetails.exception?.description ?? exceptionDetails.text);
  };
  await send("Emulation.setDeviceMetricsOverride", { width: 1080, height: 1920, deviceScaleFactor: 1, mobile: false });
  await send("Page.enable");
  const loaded = new Promise((done) => events.set("Page.loadEventFired", done));
  await send("Page.navigate", { url: address });
  await loaded;
  await evaluate(`prepare(${JSON.stringify(plan)})`);
  return async (t, file) => {
    await evaluate(`seek(${t})`);
    const { data } = await send("Page.captureScreenshot", { format: "png", optimizeForSpeed: true });
    writeFileSync(file, Buffer.from(data, "base64"));
  };
}

try {
  const times = still ?? Array.from({ length: Math.round(total * FPS) }, (_, index) => index / FPS);
  const target = still ? join(folder, "essais") : join(work, "images");
  if (still) rmSync(target, { recursive: true, force: true });
  mkdirSync(target);
  let next = 0;
  await Promise.all(Array.from({ length: Math.min(WORKERS, times.length) }, async (_, number) => {
    const draw = await open(number);
    while (next < times.length) { const index = next++; await draw(times[index], join(target, `${String(index + 1).padStart(5, "0")}.png`)); }
  }));
  if (still) console.log(readdirSync(target).map((name, index) => `${name} : ${times[index]} s`).join("\n"));
  else {
    const output = join(folder, plan.sortie);
    // Sounds: the video made by the app, and recitations played by the app (a simulated phone records no sound)
    const sounds = [...(plan.sons ?? []).map(({ fichier, a, duree }) => ({ file: fichier, at: a, length: duree })),
      ...(plan.resultat && !plan.resultat.muet ? [{ file: plan.resultat.video, at: plan.resultat.de + 0.5, length: plan.resultat.duree }] : [])];
    const inputs = sounds.flatMap(({ file }) => ["-i", join(folder, file)]);
    const placed = sounds.map(({ at, length }, index) => `[${index + 2}:a]${length ? `atrim=0:${length},` : ""}asetpts=PTS-STARTPTS,`
      + `aformat=sample_rates=44100:channel_layouts=stereo,adelay=${Math.round(at * 1000)}:all=1[s${index}];`);
    run("ffmpeg", "-v", "error", "-y", "-framerate", FPS, "-i", join(target, "%05d.png"), "-f", "lavfi", "-i", "anullsrc=r=44100:cl=stereo", ...inputs,
      "-filter_complex", `[0:v]scale=out_color_matrix=bt709:out_range=tv,format=yuv420p[image];${placed.join("")}`
        + `[1:a]atrim=0:${total}[vide];[vide]${sounds.map((_, index) => `[s${index}]`).join("")}amix=inputs=${sounds.length + 1}:duration=first:normalize=0[son]`,
      "-map", "[image]", "-map", "[son]", "-t", total, "-c:v", "libx264", "-preset", "medium", "-crf", 18, "-colorspace", "bt709", "-color_primaries", "bt709",
      "-color_trc", "bt709", "-c:a", "aac", "-b:a", "160k", "-movflags", "+faststart", output);
    console.log(`${output} : ${total.toFixed(1)} s`);
  }
} finally {
  await Promise.all(chromes.map((chrome) => new Promise((done) => { chrome.once("exit", done); chrome.kill(); })));
  server.close();
  rmSync(work, { recursive: true, force: true, maxRetries: 5, retryDelay: 200 });
}
process.exit(); // the closed browsers leave idle connections behind
