// Builds the browser version into build/web.   node tools/web.mjs [--serve]
// --serve then shows it at http://localhost:8060 (a page opened as a file cannot load the game).
// It needs Godot (see CLAUDE.md) and the engine for browsers, which it takes out of Godot's own release the first time: 10 MB of 1.2 GB.
import { spawnSync } from "node:child_process";
import { createServer } from "node:http";
import * as fs from "node:fs";
import { homedir } from "node:os";
import { join, extname } from "node:path";
import { inflateRawSync, crc32 } from "node:zlib";

const OUT = "build/web", TEMPLATE = "build/web_nothreads_release.zip";
const RELEASE = "https://github.com/godotengine/godot/releases/download/4.7.2-stable/Godot_v4.7.2-stable_export_templates.tpz";
const PIECE = 24 * 1024 * 1024;      // some hosts take no file above 32 MB, and the engine has 38

async function template() {
	const size = +(await fetch(RELEASE, { method: "HEAD" })).headers.get("content-length");
	const part = async (a, n) => Buffer.from(await (await fetch(RELEASE, { headers: { range: `bytes=${a}-${a + n - 1}` } })).arrayBuffer());
	const tail = await part(size - 65536, 65536);
	const end = tail.lastIndexOf(Buffer.from("PK\x05\x06", "latin1"));
	const list = await part(tail.readUInt32LE(end + 16), tail.readUInt32LE(end + 12));
	const at = list.indexOf("templates/web_nothreads_release.zip") - 46;
	const [how, crc, packed] = [list.readUInt16LE(at + 10), list.readUInt32LE(at + 16), list.readUInt32LE(at + 20)], from = list.readUInt32LE(at + 42);
	const head = await part(from, 30);
	const raw = await part(from + 30 + head.readUInt16LE(26) + head.readUInt16LE(28), packed);
	const file = how ? inflateRawSync(raw) : raw;
	if (crc32(file) !== crc) throw new Error("the download is damaged, try again");
	fs.writeFileSync(TEMPLATE, file);
}

fs.mkdirSync(OUT, { recursive: true });
fs.writeFileSync("build/.gdignore", "");
if (!fs.existsSync(TEMPLATE)) await template();
const godot = process.env.GODOT ?? join(homedir(), "Downloads/Godot_v4.7.2-stable_win64.exe/Godot_v4.7.2-stable_win64_console.exe");
const run = spawnSync(godot, ["--headless", "--path", ".", "--export-release", "Web", OUT + "/index.html"], { encoding: "utf8" });
const bad = (run.stdout + run.stderr).split("\n").filter((l) => /ERROR|error:/i.test(l));
if (run.status || bad.length) { console.error(bad.join("\n") || run.error || run.stdout); process.exit(1); }

const wasm = fs.readFileSync(OUT + "/index.wasm"), names = [];
for (let i = 0; i * PIECE < wasm.length; i++) {
	names.push(`engine-${i + 1}.wasm`);
	fs.writeFileSync(`${OUT}/${names[i]}`, wasm.subarray(i * PIECE, (i + 1) * PIECE));
}
fs.unlinkSync(OUT + "/index.wasm");
const page = fs.readFileSync(OUT + "/index.html", "utf8");
if (!page.includes("const PARTS = [];")) throw new Error("web/shell.html has no PARTS");
fs.writeFileSync(OUT + "/index.html", page.replace("const PARTS = [];", `const PARTS = ${JSON.stringify(names)};`));
for (const f of ["poster.jpg", "logo.png", "godot-license.txt"]) fs.copyFileSync("web/" + f, `${OUT}/${f}`);
for (const f of fs.readdirSync(OUT)) console.log(f.padEnd(34), (fs.statSync(`${OUT}/${f}`).size / 1e6).toFixed(2), "MB");

if (process.argv.includes("--serve")) {
	const TYPE = { ".html": "text/html", ".js": "text/javascript", ".wasm": "application/wasm", ".jpg": "image/jpeg", ".png": "image/png" };
	createServer((q, a) => {
		const f = new URL(q.url, "http://x").pathname.replace(/^\/$/, "/index.html").slice(1);
		if (!fs.readdirSync(OUT).includes(f)) { a.writeHead(404).end(); return; }
		a.writeHead(200, { "content-type": TYPE[extname(f)] ?? "application/octet-stream", "cache-control": "no-store" });
		fs.createReadStream(`${OUT}/${f}`).pipe(a);
	}).listen(8060, "127.0.0.1", () => console.log("http://localhost:8060"));
}
