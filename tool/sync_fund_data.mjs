// তহবিলের যেসব তালিকা ও লেখা ওয়েবের কোডে আছে (নির্দেশিকা, তৈরি তালিকা, সাজেশন, আইকন, রং), সেগুলো হুবহু
// lib/features/fund/fund_data.dart-এ আনে। ওয়েবে বদলালে আবার চালান:
//   node tool/sync_fund_data.mjs ../RBCNextjs
import { readFileSync, writeFileSync } from "node:fs";
import { createRequire } from "node:module";
import { resolve } from "node:path";

const web = resolve(process.argv[2] || "../RBCNextjs");
const read = (f) => readFileSync(`${web}/src/${f}`, "utf8");
/** ফাইলের ভেতরের `const NAME = {...};` / `[...]` অংশ */
const pick = (file, name) => {
  const src = read(file);
  const at = src.search(new RegExp(`const ${name} = [\\[{]`));
  if (at < 0) throw new Error(`${file}: ${name} নেই`);
  const from = src.indexOf("=", at) + 1;
  const body = src.slice(from);
  // শেষ বন্ধনী: ঘর গুনে, লেখার ভেতরের বন্ধনী বাদে
  let depth = 0, quote = "", i = 0;
  for (; i < body.length; i++) {
    const c = body[i];
    if (quote) { if (c === "\\") i++; else if (c === quote) quote = ""; continue; }
    if (c === '"' || c === "'" || c === "`") quote = c;
    else if (c === "[" || c === "{") depth++;
    else if ((c === "]" || c === "}") && --depth === 0) break;
  }
  return (0, eval)(`(${body.slice(0, i + 1)})`);
};
const dart = (v) => {
  if (v === undefined || v === null) return "null";
  if (typeof v === "string") return `'${v.replace(/\\/g, "\\\\").replace(/'/g, "\\'").replace(/\$/g, "\\$").replace(/\n/g, "\\n")}'`;
  if (Array.isArray(v)) return `[${v.map(dart).join(", ")}]`;
  if (typeof v === "object") return `{${Object.entries(v).map(([k, x]) => `${dart(k)}: ${dart(x)}`).join(", ")}}`;
  return String(v);
};

const F = "Components/fund/";
const { READY_LISTS } = await import(`data:text/javascript;base64,${Buffer.from(read("lib/readyLists.js")).toString("base64")}`);
const names = [...readFileSync(`${web}/src/Constant/index.js`, "utf8").matchAll(/<strong>\s*([^<=]+?)\s*=?\s*<\/strong>/g)].map((m) => m[1].trim()).filter(Boolean);
const colors = createRequire(`${web}/package.json`)("tailwindcss/colors");
const used = ["rose", "amber", "emerald", "sky", "violet", "orange", "cyan", "teal", "indigo", "fuchsia", "pink", "purple", "lime", "yellow"];
const shades = [50, 100, 200, 300, 400, 500, 600, 700, 800, 900];

const out = `// tool/sync_fund_data.mjs দিয়ে ওয়েবের কোড থেকে তৈরি; হাতে বদলাবেন না।
// ignore_for_file: lines_longer_than_80_chars

const fundIcons = <String, String>${dart({ chevron: "M6 9.5l6 6 6-6", sun: "M12 8a4 4 0 1 0 0 8a4 4 0 0 0 0-8M12 2v2M12 20v2M4.9 4.9l1.4 1.4M17.7 17.7l1.4 1.4M2 12h2M20 12h2M4.9 19.1l1.4-1.4M17.7 6.3l1.4-1.4", moon: "M21 12.8A9 9 0 1 1 11.2 3a7 7 0 0 0 9.8 9.8z", ...pick("Components/Icon/Icon.jsx", "PATHS") })};

const fundPalette = <String, Map<int, int>>{
${used.map((n) => `  '${n}': {${shades.map((s) => `${s}: 0xFF${colors[n][s].slice(1).toUpperCase()}`).join(", ")}},`).join("\n")}
};

const readyLists = <Map<String, Object?>>${dart(READY_LISTS)};

const villageNames = <String>${dart(names)};

const guideRoles = <String, Map<String, Object>>${dart(pick(`${F}Guide.jsx`, "ROLES"))};

const guideTerms = <List<String>>${dart(pick(`${F}Guide.jsx`, "TERMS"))};

const fundGuide = <String, Object>${dart(pick("lib/videos.js", "FUND_GUIDE"))};

const fundAdminGuide = <String, Object>${dart(pick("lib/videos.js", "FUND_ADMIN_GUIDE"))};

const planSuggest = <String, List<String>>${dart(pick(`${F}PlanTab.jsx`, "SUGGEST"))};

const planGenericSuggest = <String, List<String>>${dart(pick(`${F}PlanTab.jsx`, "GENERIC_SUGGEST"))};

const committeePosts = <String>${dart(pick(`${F}TeamPanel.jsx`, "POSTS"))};

const unitOptions = <String>${dart(pick(`${F}common.jsx`, "UNIT_OPTIONS"))};

const incomeHints = <String>${dart(pick(`${F}common.jsx`, "INCOME_HINTS"))};

const fundSources = <String, String>${dart(pick(`${F}common.jsx`, "SOURCES"))};

const fundMethods = <String, String>${dart(pick(`${F}common.jsx`, "METHODS"))};

const fundVisibility = <List<String>>${dart(pick(`${F}common.jsx`, "VISIBILITY"))};

const historyAction = <String, String>${dart(pick(`${F}History.jsx`, "ACTION"))};

const historyValue = <String, String>${dart(pick(`${F}History.jsx`, "VALUE"))};
`;
writeFileSync("lib/features/fund/fund_data.dart", out);
console.log("fund_data.dart", out.length);
