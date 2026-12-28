// Checks data/items.json and simulates its drop rates.   node data/check.mjs
import { readFileSync } from "node:fs";

const file = JSON.parse(readFileSync(new URL("./items.json", import.meta.url), "utf8"));
const { tables: T } = file, away = file.items.filter(i => i.away), items = file.items.filter(i => !i.away); // away: not in the game for now
const by = Object.fromEntries(items.map(i => [i.id, i]));
const kind = k => items.filter(i => i.kind === k);
const gear = kind("gear"), mats = kind("material"), chase = kind("chase"), stones = kind("stone"), tonics = kind("tonic");
const SLOTS = ["blade", "helm", "armour", "gauntlets", "boots"];
const RARITY = ["common", "rare", "epic", "legendary"];

let failed = 0;
const ok = (what, bad, note = "") => {
	if (bad.length) failed++;
	console.log(`${bad.length ? "FAIL" : "PASS"}  ${what}${note && "  " + note}${bad.length ? "\n        " + bad.join("\n        ") : ""}`);
};
const where = (list, f, say = i => i.id) => list.filter(f).map(say);

// ------------------------------------------------------------------ the list
const count = { material: 15, chase: 8, stone: 3, gear: 40, tonic: 2 };
ok("68 items: 15 materials, 8 chase, 3 enchant, 40 gear, 2 from the shop", Object.keys(count).filter(k => kind(k).length !== count[k]).map(k => `${k}: ${kind(k).length}`).concat(items.length === 68 ? [] : [`total ${items.length}`]));
ok("ids and names are unique", ["id", "name"].flatMap(k => where(items, (i, n) => items.findIndex(j => j[k] === i[k]) !== n)));
ok("8 pieces per slot", where(SLOTS, s => gear.filter(g => g.slot === s).length !== 8, s => s));

const FONT = /^[A-Z0-9 ,.!:+\-%\/'()?\[\]]*$/;
ok("only characters the font has", items.flatMap(i => ["name", "txt", "rule"].filter(k => !FONT.test(i[k] ?? "")).map(k => `${i.id} ${k}`).concat(FONT.test(i.deed?.txt ?? "") ? [] : [`${i.id} deed`])));
ok("names up to 26 characters, texts up to 60", where(items, i => i.name.length > 26 || [i.txt, i.rule, i.deed?.txt].some(t => (t ?? "").length > 60)));

const CAP = { crit: 0.55, cooldown: 0.4, leech: 0.1, armour: 0.5, move: 0.25, dash: 0.4, twin: 1, marrow: 1 };
// effects with a behaviour of their own: the panel prints the piece's "rule" instead of a number
const SPECIAL = ["execute", "last_stand", "stagger_reset", "counter_wrath", "counter_time", "kneel_dmg", "dash_burn", "dash_extra", "dash_back"];
const STATS = ["atk", "hp", "crit_dmg", "back", "stagger", "wrath", "flask", ...Object.keys(CAP), ...SPECIAL];
ok("every piece has an effect the game knows", where(gear, g => !Object.keys(g.effects).length || Object.keys(g.effects).some(k => !STATS.includes(k))));
const most = k => SLOTS.reduce((a, s) => a + Math.max(0, ...gear.filter(g => g.slot === s).map(g => g.effects[k] ?? 0)), 0);
ok("no outfit can waste an effect over its cap", where(Object.keys(CAP), k => most(k) > CAP[k] + 1e-9, k => `${k}: ${most(k).toFixed(2)} of ${CAP[k]}`));
const special = g => SPECIAL.filter(k => k in g.effects);
ok("a piece has a rule text exactly when it has one special effect", where(gear, g => special(g).length !== (g.rule ? 1 : 0)));
ok("each special effect is on exactly one piece", where(SPECIAL, k => gear.filter(g => k in g.effects).length !== 1, k => k));

const shown = g => g.rule?.match(/\+(\d+)%|FILLS (\d+)/);
ok("numbers in a rule text match its effect", where(gear, g => shown(g) && Math.abs((shown(g)[1] / 100 || +shown(g)[2]) - g.effects[special(g)[0]]) > 1e-9));
ok("nothing still waits for code", where(items, i => i.needs));

// ------------------------------------------------------------------ recipes
// grade by rarity + the slot's material + one material for the fighting style
const SLOT_MAT = Object.fromEntries(SLOTS.map(s => [s, Object.keys(T.salvage_slot[s])[0]]));
const STYLE = {
	bent_spine: ["back"], widow_tear: ["crit", "crit_dmg", "marrow"], clapper: ["stagger"],
	drowned_cog: ["cooldown", "dash", "move", "twin"], warm_blood: ["hp", "leech", "armour", "flask"], live_ember: ["wrath", "atk"],
};
const GRADE = { rare: [{ iron: 10, tallow: 3 }, 2, 1], epic: [{ iron: 15, tallow: 5, ash: 3 }, 3, 2], legendary: [{ halo: 1, ash: 5 }, 4, 3] };
ok("every ingredient exists and is not gear", gear.flatMap(g => Object.keys(g.recipe ?? {}).filter(m => !by[m] || by[m].kind === "gear").map(m => `${g.id}: ${m}`)));
ok("commons only drop; everything else can be forged too", where(gear, g => (g.rarity === "common") === !!g.recipe || g.source !== (g.recipe ? "both" : "chest")));
ok("recipes follow one pattern: rarity + slot + style", where(gear.filter(g => g.recipe), g => {
	const [base, slots, styles] = GRADE[g.rarity], left = { ...g.recipe };
	const take = (m, n) => { const hit = left[m] === n; delete left[m]; return hit; };
	const style = Object.keys(left).find(m => STYLE[m]);
	const good = Object.entries(base).every(([m, n]) => take(m, n)) && take(SLOT_MAT[g.slot], slots)
		&& style && STYLE[style].some(k => g.effects[k] > 0) && take(style, styles);
	const key = Object.keys(left);
	return !good || (g.rarity === "legendary" ? key.length !== 1 || by[key[0]].kind !== "chase" || left[key[0]] !== 1 : key.length);
}));
ok("each chase item forges exactly one legendary, and names it", where(chase, c => {
	const f = gear.filter(g => g.recipe?.[c.id]);
	return f.length !== 1 || f[0].rarity !== "legendary" || c.txt !== `FORGES ${f[0].name}`;
}));

// ------------------------------------------------------------------ can everything be had, and used?
const salvaged = new Set([...Object.values(T.salvage), ...Object.values(T.salvage_slot)].flatMap(Object.keys));
const got = new Set(items.filter(i => i.chest?.chance > 0 || (i.source === "shop" && i.price > 0) || (i.source === "daily" && T.enchant.wages > 0) || salvaged.has(i.id) || (i.kind === "gear" && ["chest", "both"].includes(i.source) && T.chest.rarity[i.rarity] > 0)).map(i => i.id));
ok("every item can be obtained", where(items, i => !got.has(i.id)));
ok("every recipe can be completed", where(gear, g => Object.keys(g.recipe ?? {}).some(m => !got.has(m))));
const used = new Set([...gear.flatMap(g => Object.keys(g.recipe ?? {})), ...Object.values(T.level_up.cost).flatMap(Object.keys)]);
ok("every material and chase item has a use", where([...mats, ...chase], m => !used.has(m.id)));
ok("starting gear is one common blade and one common armour", T.start.map(id => by[id]).every((g, n) => g?.rarity === "common" && g.slot === ["blade", "armour"][n]) ? [] : [T.start.join()]);
const uses = Object.keys(STYLE).map(m => `${m} ${gear.filter(g => g.recipe?.[m]).length}`);
console.log(`      recipes per style material: ${uses.join(", ")}`);

// ------------------------------------------------------------------ simulation, fixed seed
let seed = 1;
const rnd = () => { // mulberry32
	seed = (seed + 0x6d2b79f5) | 0;
	let t = Math.imul(seed ^ (seed >>> 15), 1 | seed);
	t = (t + Math.imul(t ^ (t >>> 7), 61 | t)) ^ t;
	return ((t ^ (t >>> 14)) >>> 0) / 4294967296;
};
const range = (a, b) => a + Math.floor(rnd() * (b - a + 1));
const pick = (list, w) => { let x = rnd() * list.reduce((a, e) => a + w(e), 0); return list.find(e => (x -= w(e)) <= 0) ?? list.at(-1); };
const mean = a => a.reduce((x, y) => x + y, 0) / a.length;
const show = a => { a.sort((x, y) => x - y); return `${mean(a).toFixed(1).padStart(5)} on average, half by ${a[a.length >> 1]}, 9 in 10 by ${a[Math.floor(a.length * 0.9)]}`; };
const N = 40000;

const E = T.enchant, MAX = E.odds.length;
ok("ten odds with and without dust, falling, and dust always helps or is not needed", [E.odds, E.dust, E.bonus].some(l => l.length !== 10) || E.odds.some((o, i) => E.dust[i] < o || (i && (o > E.odds[i - 1] || E.dust[i] > E.dust[i - 1] || E.bonus[i] <= E.bonus[i - 1]))) ? ["see tables.enchant"] : []);

// ------------------------------------------------------------------ mythic levels
const M = T.mythic;
ok("mythic levels get harder and pay more, and luck is a chance", M.health > 1 && M.damage > 1 && M.gold[0] > 0 && M.gold[1] >= M.gold[0] && M.gold_up > 0 && M.stuff >= 1 && M.stuff_up > 0 && M.luck > 0 && M.luck < 1 ? [] : ["see tables.mythic"]);
ok("what the shop sells does one thing each, and the first chest pays for one", where(tonics, i => Object.keys(i.effects).length !== 1 || !["luck", "dash"].includes(Object.keys(i.effects)[0]) || i.price > M.gold[0] * 4));
console.log("\nMYTHIC LEVELS, one chest on average, luck counted");
for (const l of [0, 1, 2, 3, 5, 7, 10, 15]) {
	const s = (M.stuff + M.stuff_up * l) * (1 + M.luck), g = 4 * (M.gold[0] + M.gold[1]) / 2 * (1 + M.gold_up * l) * (1 + M.luck);
	console.log(`  ${String(l).padStart(2)}: health x${(M.health ** l).toFixed(2)}, damage x${(M.damage ** l).toFixed(2)}, gold ${g.toFixed(0)}, salt and dust ${s.toFixed(1)} each`);
}

/** Tries until one blade reaches `goal`, with dust every time. wage: is there always one at hand */
function blade(goal, wage) {
	const tries = [], wages = [];
	for (let n = 0; n < (wage ? N : 2000); n++) {
		let plus = 0, t = 0, w = 0;
		while (plus < goal) {
			t++;
			const risk = plus > E.falls_to;
			if (risk && wage) w++;
			if (rnd() < E.dust[plus]) plus++;
			else if (risk && !wage) plus = E.falls_to;
		}
		tries.push(t); wages.push(w);
	}
	return [tries, wages];
}
console.log("\nENCHANTING ONE BLADE, dust in every try");
for (const goal of [5, 7, 9, MAX]) {
	const [t, w] = blade(goal, true), d = w.map(x => Math.ceil(x / E.wages));
	console.log(`  +${goal} with a wage whenever it helps: tries ${show(t)}; wages ${mean(w).toFixed(1)}; days ${show(d)}`);
	if (goal < 9) console.log(`  +${goal} without any wage: tries ${show(blade(goal, false)[0])}`);
}

const luck = chase[0].chest.chance;
console.log(`\nCHASE ITEMS: dungeons until you get the one you want (plain luck is ${luck * 100}% per chest)`);
for (const [p, others] of [[1, 0], [0.5, 0], [0.5, 1], [0.5, 2]]) {
	const a = [];
	for (let n = 0; n < N; n++) for (let run = 1; ; run++) {
		if (rnd() < luck || (rnd() < p && rnd() < 1 / (1 + others))) { a.push(run); break; }
	}
	console.log(`  deed done in ${p * 100}% of tries, with ${others} other new deed${others === 1 ? "" : "s"} done as well: ${show(a)}`);
}
console.log(`  never doing a deed: ${(1 / luck).toFixed(0)} for a certain one, ${(1 / (1 - (1 - luck) ** chase.length)).toFixed(1)} for any`);

/** One chest, everything but the kept pieces salvaged. */
function income(have, shallow = false, kept = 1) {
	const add = (m, k = 1) => { for (const id in m) have[id] = (have[id] ?? 0) + m[id] * k; };
	for (const m of shallow ? [] : mats) if (rnd() < m.chest.chance) add({ [m.id]: range(m.chest.min, m.chest.max) });
	for (let i = (shallow ? T.chest.shallow_pieces : range(...T.chest.pieces)) - kept; i > 0; i--) {
		add(T.salvage[pick(RARITY, r => T.chest.rarity[r])]);
		add(T.salvage_slot[SLOTS[range(0, 4)]]);
	}
}
const pay = (have, cost) => { if (!Object.keys(cost).every(m => (have[m] ?? 0) >= cost[m])) return false; for (const m in cost) have[m] -= cost[m]; return true; };
const per = {};
for (let n = 0; n < N; n++) income(per);
console.log(`\nMATERIALS per chest, one piece kept: ${mats.map(m => `${m.id} ${(per[m.id] / N).toFixed(1)}`).join(", ")}`);
console.log("  dungeons of materials for one forge while also buying 2 epic blade levels per dungeon (chase item not counted):");
for (const r of ["rare", "epic", "legendary"]) {
	const a = [];
	for (let n = 0; n < N / 4; n++) {
		const g = pick(gear.filter(x => x.rarity === r), () => 1), cost = { ...g.recipe }, have = {};
		for (const m in cost) if (by[m].kind === "chase") delete cost[m];
		for (let run = 1; ; run++) {
			income(have);
			if (pay(have, cost)) { a.push(run); break; }
			for (let i = 0; i < 2; i++) pay(have, T.level_up.cost.epic);
		}
	}
	console.log(`    ${r.padEnd(9)} ${show(a)}`);
}

// A strong player must not earn more by racing through easy dungeons. Seconds are bot averages over
// 6 runs each in depth 5 gear: depth 1 (fastest 39) against depth 5.
const EASY = 39, REAL = 88, easy = {}, real = {};
for (let n = 0; n < N; n++) { income(easy, true, 0); income(real, false, 0); }
const rate = (h, m, s) => (h[m] ?? 0) / N / s * 60;
console.log(`\nEASY DUNGEONS, everything salvaged, per minute (${EASY} s at depth 1, ${REAL} s at depth 5):`);
console.log("  " + ["iron", "tallow", "ash", "halo", "whetbone"].map(m => `${m} ${rate(easy, m, EASY).toFixed(2)} against ${rate(real, m, REAL).toFixed(2)}`).join(", "));
ok("an easy dungeon pays less of everything per minute", where(mats, m => rate(easy, m.id, EASY) >= rate(real, m.id, REAL)));

console.log(failed ? `\n${failed} CHECKS FAILED` : "\nALL CHECKS PASS");
process.exit(failed ? 1 : 0);
