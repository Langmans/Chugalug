// Writes Core/Items.lua: what gives health or mana when used, from the game's own tables as wago.tools has them.
//   node tools/items.mjs <folder with ItemEffect.csv, ItemXItemEffect.csv, ItemSparse.csv, SpellEffect.csv,
//                         SpellMisc.csv and SpellDuration.csv of one build>
import fs from "node:fs";
import path from "node:path";

const folder = process.argv[2];
const POTION = "4", STONE = "1153"; // the cooldowns: potions, and what else you use in a fight
const HEAL = "10", ENERGIZE = "30", HEAL_PERCENT = "136", ENERGIZE_PERCENT = "137", DAMAGE = "2";
const HEAL_OVER_TIME = "8", ENERGIZE_OVER_TIME = "24";
const MANA = "0";
const GEMS = new Set(["5513", "5514", "8007", "8008"]);
// Of quests, retired, for one place only, or not worth an icon.
const SKIPPED = new Set([
  "737", "1072", "1401", "1970", "2462", "3087", "4381", "5205", "14894", "15723", "18637", "23578", "23579", "255663",
  "274935",
]);

/** The rows of a table, by its header. */
function table(name) {
  const text = fs.readFileSync(path.join(folder, name + ".csv"), "utf8");
  const rows = [];
  let row = [], cell = "", quoted = false;
  for (let i = 0; i < text.length; i++) {
    const c = text[i];
    if (quoted) {
      if (c !== '"') cell += c;
      else if (text[i + 1] === '"') cell += text[++i];
      else quoted = false;
    } else if (c === '"') quoted = true;
    else if (c === ",") { row.push(cell); cell = ""; }
    else if (c === "\n") { row.push(cell.replace(/\r$/, "")); rows.push(row); row = []; cell = ""; }
    else cell += c;
  }
  const header = rows.shift();
  return rows.map((r) => Object.fromEntries(header.map((key, i) => [key, r[i]])));
}
const by = (rows, key) => new Map(rows.map((r) => [r[key], r]));

const effects = by(table("ItemEffect"), "ID"), items = by(table("ItemSparse"), "ID");
const misc = by(table("SpellMisc"), "SpellID"), durations = by(table("SpellDuration"), "ID");
const spells = new Map();
for (const e of table("SpellEffect")) spells.set(e.SpellID, [...(spells.get(e.SpellID) ?? []), e]);

function kind(id, name, effect) {
  if (effect.SpellCategoryID === POTION) {
    if (/Discolored/.test(name)) return "discolored";
    if (/Dreamless/.test(name)) return "sleep";
    if (/Draught/.test(name)) return "draught";
    if (/Wildvine/.test(name)) return "wildvine";
    return "potion";
  }
  if (/Healthstone/.test(name)) return "healthstone";
  if (GEMS.has(id)) return "gem";
  if (/ Rune$/.test(name)) return "rune";
  return "root";
}

const found = [];
for (const { ItemID: id, ItemEffectID } of table("ItemXItemEffect")) {
  const effect = effects.get(ItemEffectID), item = items.get(id);
  if (!item || SKIPPED.has(id) || effect?.TriggerType !== "0") continue;
  if (![POTION, STONE].includes(effect.SpellCategoryID)) continue;
  const entry = { id: +id, name: item.Display_lang, level: +item.RequiredLevel };
  const lasts = +(durations.get(misc.get(effect.SpellID)?.DurationIndex)?.Duration ?? 0);
  for (const e of spells.get(effect.SpellID) ?? []) {
    const base = +e.EffectBasePointsF, half = (base * +e.Variance) / 2;
    const range = [Math.max(1, Math.round(base - half)), Math.round(base + half)];
    const whole = Math.round((base * lasts) / (+e.EffectAuraPeriod || 1));
    if (e.Effect === HEAL) entry.health = range;
    else if (e.Effect === ENERGIZE && e.EffectMiscValue_0 === MANA) entry.mana = range;
    else if (e.Effect === HEAL_PERCENT) entry.healthShare = base / 100;
    else if (e.Effect === ENERGIZE_PERCENT) entry.manaShare = base / 100;
    else if (e.EffectAura === HEAL_OVER_TIME) entry.health = [whole, whole];
    else if (e.EffectAura === ENERGIZE_OVER_TIME) entry.mana = [whole, whole];
    else if (e.Effect === DAMAGE) entry.cost = range[1];
  }
  if (!entry.health && !entry.mana && !entry.healthShare && !entry.manaShare) continue;
  entry.kind = kind(id, entry.name, effect);
  entry.group = effect.SpellCategoryID === POTION ? "potion" : "stone";
  found.push(entry);
}
const order = ["potion", "draught", "discolored", "sleep", "wildvine", "healthstone", "gem", "rune", "root"];
found.sort((a, b) => order.indexOf(a.kind) - order.indexOf(b.kind) || a.id - b.id);

const line = (e) => {
  const parts = [`id = ${e.id}`, `kind = "${e.kind}"`, `group = "${e.group}"`, `level = ${e.level}`];
  if (e.health) parts.push(`health = { ${e.health.join(", ")} }`);
  if (e.mana) parts.push(`mana = { ${e.mana.join(", ")} }`);
  if (e.healthShare) parts.push(`healthShare = ${e.healthShare}`);
  if (e.manaShare) parts.push(`manaShare = ${e.manaShare}`);
  if (e.cost) parts.push(`cost = ${e.cost}`);
  return `    { ${parts.join(", ")} }, -- ${e.name}`;
};
fs.writeFileSync(
  new URL("../Core/Items.lua", import.meta.url),
  `local _, ns = ...

-- Made by tools\\items.mjs from the game's tables: do not edit.
-- What gives health or mana when used, from least to most of each; a share is of your maximum, cost is the health
-- it can take. What is in one group shares one cooldown.

---@type Addon
local Addon = ns

-- stylua: ignore
---@type AddonItem[]
Addon.ITEMS = {
${found.map(line).join("\n")}
}
`,
);
console.log(found.length + " items");
