/* রূপসী বাংলা ক্লাব — প্রেজেন্টেশন ইঞ্জিন (সংস্করণ ২)
 * একই ফাইল তিন জায়গায় চলে: /present (উপস্থাপকের পাতা), /tv (টিভির পর্দা) এবং ডাউনলোড করা অফলাইন ফাইল/PDF।
 * পুরনো স্মার্ট-টিভি ব্রাউজারেও চলার জন্য সাধারণ জাভাস্ক্রিপ্ট।
 * আড়াআড়ি পর্দায় ১৯২০×১০৮০, খাড়া পর্দায় (ফোন) ১০৮০×১৯২০ মাপে সাজানো; যেকোনো পর্দায় মাপমতো ছোট-বড় হয়।
 */
(function (root) {
  "use strict";
  var BN = "০১২৩৪৫৬৭৮৯";
  function bn(v) { return String(v == null ? "" : v).replace(/\d/g, function (d) { return BN[d]; }); }
  function money(v) {
    var n = Math.round(Number(v) || 0), neg = n < 0; n = Math.abs(n);
    var s = String(n), last3 = s.slice(-3), rest = s.slice(0, -3);
    if (rest) last3 = "," + last3;
    rest = rest.replace(/\B(?=(\d{2})+(?!\d))/g, ",");
    return (neg ? "−" : "") + "৳ " + bn(rest + last3);
  }
  function short(v) {
    var a = Math.abs(v), sg = v < 0 ? "−" : "";
    if (a >= 1e7) return sg + bn((a / 1e7).toFixed(2).replace(/\.?0+$/, "")) + " কোটি";
    if (a >= 1e5) return sg + bn((a / 1e5).toFixed(2).replace(/\.?0+$/, "")) + " লাখ";
    if (a >= 1e3) return sg + bn((a / 1e3).toFixed(1).replace(/\.0$/, "")) + " হাজার";
    return sg + bn(Math.round(a));
  }
  function pct(a, b) { return b ? Math.round((a / b) * 100) : 0; }
  function esc(s) { return String(s == null ? "" : s).replace(/[&<>"]/g, function (c) { return { "&": "&amp;", "<": "&lt;", ">": "&gt;", '"': "&quot;" }[c]; }); }
  function sum(a, f) { var t = 0; for (var i = 0; i < a.length; i++) t += f ? f(a[i]) : a[i]; return t; }
  function norm(s) { return String(s || "").replace(/\s+/g, "").replace(/পূজো/g, "পূজা"); }
  function chunk(a, n) { var o = []; for (var i = 0; i < a.length; i += n) o.push(a.slice(i, i + n)); return o; }

  var IN_T = { cada: "মাসিক চাঁদা", dhak: "ঢাকের দক্ষিণা", jomi: "জমি লিজ", extraPujaMoney: "পূজার অতিরিক্ত অর্থ", pujaCada: "পূজার চাঁদা", others: "অন্যান্য" };
  var EX_T = { bidhut: "বিদ্যুৎ বিল", tv: "টিভি মেরামত", onudan: "অনুদান", festival: "উৎসব আয়োজন", bank: "ব্যাংকে জমা", others: "অন্যান্য" };
  var PUJA_CAT = { durga: "দুর্গাপূজা", kali: "কালীপূজা", sorosothi: "সরস্বতী পূজা", chotoro: "চৈত্র পূজা", basto: "বাস্তু পূজা" };
  var PUJA_IN = { vPronami: "গ্রামের প্রণামী", totalGift: "অনুদান", govtGift: "সরকারি অনুদান" };
  var PUJA_EX = { protima: "প্রতিমা", birammon: "ব্রাহ্মণ দক্ষিণা", spendPuja: "পূজার সামগ্রী", prosadh: "প্রসাদ", decoration: "ডেকোরেশন", boxLight: "বক্স ও লাইট", ancher: "আনসার", otherSpand: "অন্যান্য" };
  var CAT = { all: "ক্লাব ও গ্রাম মিলিয়ে", rbc: "ক্লাবের হিসাব", village: "গ্রামের হিসাব" };
  var MONTHS = ["জানু", "ফেব্রু", "মার্চ", "এপ্রি", "মে", "জুন", "জুলাই", "আগ", "সেপ্টে", "অক্টো", "নভে", "ডিসে"];
  var MONTHS_F = ["জানুয়ারি", "ফেব্রুয়ারি", "মার্চ", "এপ্রিল", "মে", "জুন", "জুলাই", "আগস্ট", "সেপ্টেম্বর", "অক্টোবর", "নভেম্বর", "ডিসেম্বর"];
  // রঙ: আয় নীল, ব্যয় প্রবাল, উদ্বৃত্ত সবুজ, সঞ্চয় ফিরোজা; প্রতিটি অংশের নিজস্ব রঙ
  var C_IN = "#3d4bd6", C_EX = "#e4573d", C_OK = "#13955f", C_BANK = "#0f86a8";
  var PAL = ["#3d4bd6", "#f0a020", "#13955f", "#e4573d", "#0f86a8", "#9b4dd8", "#f07a2a", "#d6336c", "#5b8c1a", "#6b7280"];
  var THEME = { cover: "#3d4bd6", year: "#3d4bd6", cmp: "#0f86a8", puja: "#d9480f", pron: "#13955f", dues: "#c2410c", web: "#8b3fd1", end: "#3d4bd6" };
  var YEAR_COLORS = ["#3d4bd6", "#0f86a8", "#9b4dd8", "#13955f", "#d6336c", "#e0751a", "#2f6fb5", "#7a5c1e"];
  var PUJA_COLORS = ["#d9480f", "#b5179e", "#c2410c", "#7048e8", "#0b7285"];
  function rgbOf(hex) { var h = String(hex || "#3d4bd6").replace("#", ""); var n = parseInt(h.length === 3 ? h.replace(/./g, "$&$&") : h, 16); return [(n >> 16) & 255, (n >> 8) & 255, n & 255]; }
  // সাদার সাথে রং মিশিয়ে কঠিন রং (পুরনো টিভিতেও চলে)
  function tint(hex, w) { var c = rgbOf(hex); return "rgb(" + c.map(function (v) { return Math.round(255 - (255 - v) * w); }).join(",") + ")"; }
  // সঙ্গী রং: রঙচক্রে কিছুটা ঘোরানো
  function partner(hex) {
    var c = rgbOf(hex), r = c[0] / 255, g = c[1] / 255, b = c[2] / 255, mx = Math.max(r, g, b), mn = Math.min(r, g, b), h = 0, l = (mx + mn) / 2, d = mx - mn, sat = d ? d / (1 - Math.abs(2 * l - 1)) : 0;
    if (d) h = mx === r ? ((g - b) / d) % 6 : mx === g ? (b - r) / d + 2 : (r - g) / d + 4;
    h = (h * 60 + 50 + 360) % 360;
    var C = (1 - Math.abs(2 * l - 1)) * sat, X = C * (1 - Math.abs(((h / 60) % 2) - 1)), m = l - C / 2, o = [[C, X, 0], [X, C, 0], [0, C, X], [0, X, C], [X, 0, C], [C, 0, X]][Math.floor(h / 60) % 6];
    return "#" + o.map(function (v) { var x = Math.round((v + m) * 255).toString(16); return x.length < 2 ? "0" + x : x; }).join("");
  }
  function rgba(hex, a) { var h = String(hex || "#3d4bd6").replace("#", ""); var n = parseInt(h.length === 3 ? h.replace(/./g, "$&$&") : h, 16); return "rgba(" + ((n >> 16) & 255) + "," + ((n >> 8) & 255) + "," + (n & 255) + "," + a + ")"; }
  var DECKS = {
    finance: { title: "আয়-ব্যয়ের হিসাব", desc: "এক বা একাধিক বছর পর পর: মোট হিসাব, আয়ের উৎস, ব্যয়ের খাত, মাসভিত্তিক, ক্লাব-গ্রাম; শেষে বছরগুলোর তুলনা" },
    compare: { title: "বছরে বছরে তুলনা", desc: "শুধু তুলনা: যতগুলো বছর চান, আয়, ব্যয়, উদ্বৃত্ত ও প্রতিটি খাত পাশাপাশি" },
    puja: { title: "পূজার হিসাব", desc: "দুর্গাপূজা, কালীপূজা… প্রতিটি পূজা আলাদা অংশে: প্রতি বছরের হিসাব, প্রণামী আদায় ও বছরের তুলনা" },
    website: { title: "ওয়েবসাইট পরিচিতি", desc: "ক্লাবের ওয়েবসাইটে কী কী আছে, কীভাবে ব্যবহার করবেন" },
    full: { title: "পূর্ণ বার্ষিক প্রতিবেদন", desc: "আয়-ব্যয়, তুলনা, প্রতিটি পূজা, বকেয়া ও ওয়েবসাইট: বার্ষিক সভার জন্য" },
    system: { title: "নতুন তহবিল ব্যবস্থা", desc: "গ্রামবাসীর জন্য: প্রণামী, কার হাতে কত টাকা, দোকানের বাকি, পূজা শেষের রিপোর্ট (নমুনা তথ্যে)" }
  };

  // ছোট রেখাচিত্র (ইমোজি নয়)
  var ICON = {
    news: '<path d="M4 6h12v13H6a2 2 0 0 1-2-2zM16 9h4v8a2 2 0 0 1-2 2h-2M7 10h6M7 13h6M7 16h4"/>',
    cal: '<rect x="3.5" y="5" width="17" height="15" rx="2"/><path d="M3.5 10h17M8 3v4M16 3v4M8 14h2M14 14h2M8 17h2"/>',
    coin: '<ellipse cx="12" cy="7" rx="7" ry="3"/><path d="M5 7v5c0 1.7 3.1 3 7 3s7-1.3 7-3V7M5 12v5c0 1.7 3.1 3 7 3s7-1.3 7-3v-5"/>',
    lamp: '<path d="M12 3c2 3 3.5 4.5 3.5 7a3.5 3.5 0 0 1-7 0C8.5 7.5 10 6 12 3z"/><path d="M5 15h14l-2 5H7z"/>',
    doc: '<path d="M7 3h7l4 4v14H7z"/><path d="M14 3v4h4M10 12h5M10 15h5M10 18h3"/>',
    shield: '<path d="M12 3l7 3v5c0 5-3 8-7 10-4-2-7-5-7-10V6z"/><path d="M9 12l2 2 4-4"/>',
    club: '<path d="M4 20h16M6 20V10M10 20V10M14 20V10M18 20V10M3 10l9-6 9 6z"/>',
    home: '<path d="M4 11l8-7 8 7"/><path d="M6 10v10h12V10M10 20v-6h4v6"/>',
    tv: '<rect x="3" y="5" width="18" height="12" rx="2"/><path d="M8 21h8M12 17v4"/>',
    down: '<path d="M12 4v11m0 0-4-4m4 4 4-4M5 19h14"/>',
    users: '<circle cx="9" cy="8" r="3.2"/><path d="M3 20c0-3.3 2.7-6 6-6s6 2.7 6 6M16 4.5a3 3 0 0 1 0 6M18 14c2 .7 3 2.8 3 6"/>',
    check: '<path d="M5 12.5l4.5 4.5L19 7"/>',
    lock: '<rect x="5" y="11" width="14" height="9" rx="2"/><path d="M8 11V8a4 4 0 0 1 8 0v3"/>',
    wallet: '<path d="M4 7h14a2 2 0 0 1 2 2v9a2 2 0 0 1-2 2H5a1 1 0 0 1-1-1z"/><path d="M4 7l11-3v3M16 13.5h.01"/>',
    cart: '<path d="M3 4h2.5l2 11h10l2-8H6.5"/><circle cx="9" cy="19" r="1.4"/><circle cx="17" cy="19" r="1.4"/>',
    eye: '<path d="M2.5 12S6 5.5 12 5.5 21.5 12 21.5 12 18 18.5 12 18.5 2.5 12 2.5 12z"/><circle cx="12" cy="12" r="3"/>',
    cloud: '<path d="M7 18a4.5 4.5 0 0 1-.6-9A6 6 0 0 1 18 10a4 4 0 0 1-.5 8z"/><path d="M9.5 13.5l2 2 3.5-3.5"/>',
    print: '<path d="M7 9V3h10v6M7 17H5a2 2 0 0 1-2-2v-4a2 2 0 0 1 2-2h14a2 2 0 0 1 2 2v4a2 2 0 0 1-2 2h-2"/><rect x="7" y="14" width="10" height="7"/>',
    share: '<circle cx="18" cy="5" r="2.6"/><circle cx="6" cy="12" r="2.6"/><circle cx="18" cy="19" r="2.6"/><path d="M8.3 10.8l7.4-4.4M8.3 13.2l7.4 4.4"/>',
    image: '<rect x="3.5" y="4.5" width="17" height="15" rx="2"/><circle cx="9" cy="10" r="1.8"/><path d="M20.5 16l-5-5-8.5 8.5"/>',
    bank: '<path d="M3 9.5L12 4l9 5.5M5 10v8M9.5 10v8M14.5 10v8M19 10v8M3.5 20.5h17"/>'
  };
  function icon(k, cls) { return '<svg class="' + (cls || "ic") + '" viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="1.6" stroke-linecap="round" stroke-linejoin="round">' + (ICON[k] || "") + "</svg>"; }
  // আলপনা ধাঁচের নকশা
  function alpana(cls) {
    var p = "", i;
    for (i = 0; i < 12; i++) p += '<path transform="rotate(' + i * 30 + ' 100 100)" d="M100 8c13 20 13 36 0 50-13-14-13-30 0-50z"/>';
    for (i = 0; i < 24; i++) p += '<circle transform="rotate(' + i * 15 + ' 100 100)" cx="100" cy="72" r="2.4"/>';
    return '<svg class="' + cls + '" viewBox="0 0 200 200" aria-hidden="true"><g fill="none" stroke="currentColor" stroke-width="1.1"><circle cx="100" cy="100" r="96"/><circle cx="100" cy="100" r="86"/><circle cx="100" cy="100" r="40"/><circle cx="100" cy="100" r="22"/>' + p + "</g></svg>";
  }

  // ---------- হিসাব ----------
  function yearsIn(data) {
    var ys = {};
    (data.income || []).concat(data.expense || []).forEach(function (r) { ys[r.y] = 1; });
    (data.puja || []).forEach(function (p) { if (p.year) ys[p.year] = 1; });
    (data.pronami || []).forEach(function (p) { if (p.year) ys[p.year] = 1; });
    return Object.keys(ys).map(Number).filter(function (y) { return y > 1990; }).sort(function (a, b) { return b - a; });
  }
  function pujaKeyOfName(name) { var k = null; Object.keys(PUJA_CAT).forEach(function (ck) { if (norm(name) === norm(PUJA_CAT[ck])) k = ck; }); return k || norm(name); }
  /** পূজার ধরনগুলো (হিসাব বা প্রণামী যেখানে আছে) */
  function pujaTypes(data) {
    var m = {};
    (data.puja || []).forEach(function (p) { var k = p.cat || norm(p.title); if (!k) return; m[k] = m[k] || { key: k, label: PUJA_CAT[k] || p.title, years: {} }; if (p.year) m[k].years[p.year] = 1; });
    (data.pronami || []).forEach(function (c) { var k = pujaKeyOfName(c.name); if (!k) return; m[k] = m[k] || { key: k, label: PUJA_CAT[k] || c.name, years: {} }; if (c.year) m[k].years[c.year] = 1; });
    return Object.keys(m).map(function (k) { var x = m[k]; x.years = Object.keys(x.years).map(Number).sort(); return x; });
  }
  function isBank(r) { return r.t === "bank" || r.c === "bank"; }
  function pick(rows, y, cat) { return (rows || []).filter(function (r) { return r.y === y && (cat === "all" || r.c === cat || (cat === "rbc" && r.c === "bank")); }); }
  function yearFin(data, y, cat) {
    var inc = pick(data.income, y, cat), exAll = pick(data.expense, y, cat);
    var ex = exAll.filter(function (r) { return !isBank(r); }), bank = exAll.filter(isBank);
    function by(rows, map) {
      var o = {};
      rows.forEach(function (r) { var k = r.t || "others"; o[k] = (o[k] || 0) + r.s; });
      return Object.keys(o).map(function (k) { return { k: k, label: map[k] || k, v: o[k] }; }).sort(function (a, b) { return b.v - a.v; });
    }
    var months = [];
    for (var m = 1; m <= 12; m++) months.push({ m: m, inc: sum(inc.filter(function (r) { return r.m === m; }), function (r) { return r.s; }), ex: sum(ex.filter(function (r) { return r.m === m; }), function (r) { return r.s; }) });
    var income = sum(inc, function (r) { return r.s; }), expense = sum(ex, function (r) { return r.s; });
    return { y: y, cat: cat, income: income, expense: expense, bank: sum(bank, function (r) { return r.s; }), balance: income - expense, inTypes: by(inc, IN_T), exTypes: by(ex, EX_T), months: months,
      nIn: sum(inc, function (r) { return r.n; }), nEx: sum(ex, function (r) { return r.n; }) };
  }
  function hasFin(f) { return !!(f && (f.income || f.expense)); }
  function pujaRec(p) {
    var inc = Object.keys(p.income || {}).map(function (k) { return { k: k, label: PUJA_IN[k] || k, v: p.income[k] }; }).filter(function (x) { return x.v; }).sort(function (a, b) { return b.v - a.v; });
    var ex = Object.keys(p.spend || {}).map(function (k) { return { k: k, label: PUJA_EX[k] || k, v: p.spend[k] }; }).filter(function (x) { return x.v; }).sort(function (a, b) { return b.v - a.v; });
    var ti = sum(inc, function (x) { return x.v; }), te = sum(ex, function (x) { return x.v; });
    return { title: p.title || PUJA_CAT[p.cat] || "পূজা", key: p.cat || norm(p.title), year: p.year, income: ti, expense: te, balance: ti - te, inc: inc, ex: ex };
  }
  function delta(cur, prev) {
    if (prev == null || (!prev && !cur)) return null;
    if (!prev) return { t: "new" };
    var p = Math.round(((cur - prev) / Math.abs(prev)) * 100);
    return { t: p > 0 ? "up" : p < 0 ? "down" : "flat", p: Math.abs(p) };
  }
  function deltaHtml(d, goodUp, vs) {
    if (!d) return "";
    if (d.t === "new") return '<span class="dl new">নতুন</span>';
    if (d.t === "flat") return '<span class="dl flat">সমান</span>';
    var good = goodUp == null ? null : (d.t === "up") === goodUp;
    return '<span class="dl ' + (good === null ? d.t : good ? "good" : "bad") + '">' + (d.t === "up" ? "▲ " : "▼ ") + bn(d.p) + "%" + (vs ? " " + vs : "") + "</span>";
  }
  function deltaWord(d, py) { var vs = py ? bn(py) + " সালের" : "আগের বছরের"; if (!d) return ""; if (d.t === "new") return vs + " তুলনায় নতুন"; if (d.t === "flat") return vs + " সমান"; return vs + " চেয়ে " + bn(d.p) + "% " + (d.t === "up" ? "বেশি" : "কম"); }
  function b(x) { return "<b>" + x + "</b>"; }

  // ---------- আঁকার উপাদান ----------
  function num(v, type) { return '<span class="cnt" data-n="' + (Number(v) || 0) + '" data-t="' + (type || "m") + '">' + (type === "n" ? bn(Math.round(v)) : type === "p" ? bn(Math.round(v)) + "%" : money(v)) + "</span>"; }
  function donut(items, size, center) {
    var total = sum(items, function (x) { return x.v; }) || 1, r = size / 2, ir = r * 0.64, a0 = -Math.PI / 2, out = "";
    items.forEach(function (it, i) {
      var a1 = a0 + (it.v / total) * Math.PI * 2;
      if (it.v / total > 0.9999) a1 = a0 + Math.PI * 2 - 0.0001;
      var large = a1 - a0 > Math.PI ? 1 : 0;
      var p = function (rr, a) { return (r + rr * Math.cos(a)).toFixed(2) + " " + (r + rr * Math.sin(a)).toFixed(2); };
      out += '<path class="seg" style="animation-delay:' + (0.2 + i * 0.09) + 's" d="M ' + p(r, a0) + " A " + r + " " + r + " 0 " + large + " 1 " + p(r, a1) + " L " + p(ir, a1) + " A " + ir + " " + ir + " 0 " + large + " 0 " + p(ir, a0) + ' Z" fill="' + (it.color || PAL[i % PAL.length]) + '"/>';
      a0 = a1;
    });
    return '<svg class="dn" viewBox="0 0 ' + size + " " + size + '" width="' + size + '" height="' + size + '">' + out +
      (center ? '<text x="50%" y="49%" text-anchor="middle" class="dn-v">' + esc(center[0]) + '</text><text x="50%" y="61%" text-anchor="middle" class="dn-l">' + esc(center[1]) + "</text>" : "") + "</svg>";
  }
  /** অনুভূমিক বার: লেবেল · দাগ · টাকা · শতাংশ। প্রথম (সবচেয়ে বড়) সারিতে আলো */
  function hbars(items, total, opt) {
    opt = opt || {};
    var max = 1; items.forEach(function (x) { max = Math.max(max, x.v); });
    return '<div class="hb">' + items.map(function (it, i) {
      var w = Math.max(1.5, (it.v / max) * 100);
      return '<div class="hb-row an' + (i === 0 && !opt.noTop ? " top" : "") + '" style="animation-delay:' + (0.15 + i * 0.09) + 's"><div class="hb-l">' + esc(it.label) + '</div><div class="hb-t"><i class="grow" style="width:' + w + "%;background:" + (it.color || opt.color || PAL[i % PAL.length]) + ";animation-delay:" + (0.3 + i * 0.09) + 's"></i></div><div class="hb-v">' + money(it.v) + "</div>" +
        (total ? '<div class="hb-p">' + bn(pct(it.v, total)) + "%</div>" : "") + "</div>";
    }).join("") + "</div>";
  }
  function columns(groups, series, w, h, opt) {
    opt = opt || {};
    var max = 1;
    groups.forEach(function (g) { series.forEach(function (s) { max = Math.max(max, g.vals[s.k] || 0); }); });
    var padL = 10, padB = 66, padT = 58, cw = (w - padL * 2) / groups.length, bw = Math.min(groups.length <= 5 ? 130 : groups.length <= 8 ? 72 : 46, (cw * 0.78) / series.length), out = "";
    for (var i = 0; i <= 4; i++) { var gy = padT + (h - padT - padB) * (1 - i / 4); out += '<line x1="' + padL + '" x2="' + (w - padL) + '" y1="' + gy + '" y2="' + gy + '" class="grid"/>'; }
    groups.forEach(function (g, gi) {
      var x0 = padL + cw * gi + (cw - bw * series.length) / 2;
      if (g.hi) out += '<rect x="' + (padL + cw * gi + 4) + '" y="' + (padT - 36) + '" width="' + (cw - 8) + '" height="' + (h - padT - padB + 36) + '" rx="16" class="hi"/>';
      series.forEach(function (s, si) {
        var v = g.vals[s.k] || 0, bh = ((h - padT - padB) * Math.max(0, v)) / max, x = x0 + si * bw, y = h - padB - bh;
        out += '<rect class="col" style="animation-delay:' + (0.15 + gi * 0.06 + si * 0.05) + 's" x="' + (x + 4).toFixed(1) + '" y="' + y.toFixed(1) + '" width="' + Math.max(2, bw - 8).toFixed(1) + '" height="' + bh.toFixed(1) + '" rx="8" fill="' + s.color + '"/>';
        if (opt.values && v && bw >= 46) out += '<text class="bv an" style="animation-delay:' + (0.8 + gi * 0.06) + 's' + (bw < 90 ? ';font-size:22px' : "") + '" x="' + (x + bw / 2).toFixed(1) + '" y="' + (y - 12).toFixed(1) + '" text-anchor="middle">' + esc(short(v)) + "</text>";
      });
      out += '<text x="' + (padL + cw * gi + cw / 2).toFixed(1) + '" y="' + (h - padB + 46) + '" text-anchor="middle" class="bl">' + esc(g.label) + "</text>";
    });
    return '<svg class="chart" viewBox="0 0 ' + w + " " + h + '" preserveAspectRatio="xMidYMid meet">' + out + "</svg>";
  }
  function keys(list) { return '<div class="keys">' + list.map(function (k) { return '<span><i style="background:' + k[1] + '"></i>' + esc(k[0]) + "</span>"; }).join("") + "</div>"; }
  // d = পরিবর্তন, vs = কোন বছরের সাথে তুলনা (যেমন ২০২২)
  function kpi(label, value, type, tone, d, goodUp, foot, i, vs) {
    return '<div class="kpi an ' + (tone || "") + '" style="animation-delay:' + (0.1 + (i || 0) * 0.12) + 's"><div class="k-l">' + esc(label) + '</div><div class="k-v">' + num(value, type) + "</div>" +
      (d !== undefined ? '<div class="k-d">' + (deltaHtml(d, goodUp, vs ? bn(vs) + "-এর চেয়ে" : "") || "") + "</div>" : "") + (foot ? '<div class="k-f">' + foot + "</div>" : "") + "</div>";
  }
  function insights(list, title, delay) {
    list = list.filter(Boolean);
    if (!list.length) return "";
    var d0 = delay == null ? 0.9 : delay;
    return '<div class="ins an" style="animation-delay:' + (d0 - 0.2) + 's"><div class="ins-h">' + esc(title || "মূল কথা") + "</div><ul>" + list.map(function (t, i) { return '<li class="an" style="animation-delay:' + (d0 + i * 0.45) + 's">' + t + "</li>"; }).join("") + "</ul></div>";
  }
  function top(items, n) {
    if (items.length <= n) return items;
    var head = items.slice(0, n - 1), rest = items.slice(n - 1);
    return head.concat([{ k: "_rest", label: "অন্যান্য " + bn(rest.length) + "টি খাত", v: sum(rest, function (x) { return x.v; }), color: "#a3a3b8" }]);
  }

  // ---------- স্লাইড সাজানো ----------
  /* opts = { deck, years:[..], pujas:[key..], cat, presenter } */
  // ---------- নতুন তহবিল ব্যবস্থার পরিচিতি (গ্রামবাসীর জন্য; নমুনা তথ্য, কোনো আসল নাম বা টাকা নয়) ----------
  var SYS_SHOT = "/present/shots/";
  function systemDeck(data, opts) {
    var org = (data && data.org) || "রূপসী বাংলা ক্লাব", S = [], agenda = [], section = "শুরু", accent = "#3d4bd6", n = 0;
    var add = function (s) { s.sec = s.sec || section; s.acc = s.acc || accent; s.note = s.say ? "বলুন: " + s.say : s.note || ""; S.push(s); };
    var divider = function (title, sub, color, say) { n++; section = title; accent = color; agenda.push({ t: title, c: color }); add({ k: "divider", num: n < 10 ? "০" + bn(n) : bn(n), title: title, sub: sub, say: say, th: "sec" }); };
    var img = function (f) { return SYS_SHOT + f + ".jpg"; };

    add({ k: "cover", th: "cover", acc: "#3d4bd6", title: "সবার চোখের সামনে পূজার হিসাব", org: org, years: [], sub: "নতুন তহবিল ব্যবস্থা · প্রণামী থেকে পূজা শেষের রিপোর্ট পর্যন্ত", by: (opts && opts.presenter) || "", meta: (opts && opts.presenter) ? "" : "rbcweb.site/system",
      say: "নমস্কার। আজ আপনাদের সামনে একটা নতুন ব্যবস্থার কথা বলব। পূজার প্রণামী, চাঁদা, খরচ, সব হিসাব এখন থেকে এমনভাবে রাখা হবে, যাতে গ্রামের যে কেউ, যখন খুশি, নিজের ফোনেই দেখে নিতে পারেন।" });
    var agendaSlide = { k: "agenda", sec: "শুরু", acc: "#3d4bd6", title: "আজ যা দেখব", items: agenda, note: "বলুন: আজ ছয়টা ছোট ভাগে পুরো ব্যবস্থাটা দেখাব। শেষে প্রশ্ন করার সময় থাকবে।", say: "আজ ছয়টা ছোট ভাগে পুরো ব্যবস্থাটা দেখাব। শেষে প্রশ্ন করার সময় থাকবে।" };
    S.push(agendaSlide);

    divider("আগে যেভাবে চলত", "খাতা, স্মৃতি আর বিশ্বাস", "#d6336c", "শুরুতে একটু পেছনে তাকাই। এতদিন আমরা কীভাবে হিসাব রেখেছি।");
    add({ k: "bigq", title: "প্রতি বছরের একটা প্রশ্ন", q: "পূজা শেষ হলে সবচেয়ে বেশি কোন কথাটা ওঠে?", a: "“টাকাগুলো আসলে কোথায় গেল?”",
      lines: ["হিসাব থাকে একজনের খাতায়", "কে কত দিলেন, মনে রাখতে হয়", "দোকানের বাকি জানা যায় পরে"],
      say: "পূজা শেষ হলে প্রায় প্রতি বছর একটা কথা ওঠে: টাকাগুলো আসলে কোথায় গেল? এতে কারো দোষ নেই। হিসাব থাকে একজনের খাতায়, কে কত দিলেন তা মনে রাখতে হয়, আর দোকানের বাকির কথা অনেক সময় পরে গিয়ে জানা যায়।" });
    add({ k: "vs", title: "খাতা বনাম নতুন ব্যবস্থা", left: "আগে: খাতায়", right: "এখন: নতুন ব্যবস্থায়",
      rows: [["হিসাব কে দেখতে পান", "যাঁর কাছে খাতা", "গ্রামের সবাই, নিজের ফোনে"], ["কে কত প্রণামী দিলেন", "খাতা খুঁজে দেখতে হয়", "নাম লিখলেই সাথে সাথে"], ["টাকা এখন কার হাতে", "আন্দাজে বলা", "প্রতিজনের আলাদা হিসাব"], ["দোকানের বাকি", "পরে এসে চমকে দেয়", "কোন দোকানে কত, আগেই জানা"], ["ভুল বা কাটাকাটি", "দাগ পড়ে থাকে, কে করল জানা যায় না", "কে কখন বদলালেন, সব লেখা থাকে"], ["পূজা শেষের হিসাব", "কয়েক দিন বসতে হয়", "এক চাপে পুরো রিপোর্ট"]],
      say: "বাম দিকে আমাদের পুরনো খাতার নিয়ম, ডান দিকে নতুন ব্যবস্থা। খাতা থাকে একজনের কাছে, এখন হিসাব থাকবে সবার ফোনে। কার হাতে কত টাকা, কোন দোকানে কত বাকি, সব আগে থেকেই জানা থাকবে। আর পূজা শেষে হিসাব মেলাতে কয়েক দিন বসে থাকতে হবে না।" });

    divider("কীভাবে কাজ করে", "টাকা আসা থেকে খরচ পর্যন্ত", "#3d4bd6", "এবার দেখি পুরো ব্যবস্থাটা আসলে কীভাবে চলে।");
    add({ k: "flow", title: "পাঁচ ধাপে পুরো কাজ", steps: [["coin", "প্রণামী জমা", "নাম ধরে, সাথে রশিদ"], ["wallet", "কার হাতে টাকা", "যিনি নিলেন, তাঁর নামে"], ["cart", "খরচ লেখা", "খাত আর দোকান ধরে"], ["check", "অনুমোদন", "ম্যানেজার মিলিয়ে দেখেন"], ["eye", "সবাই দেখেন", "ফোনে, যখন খুশি"]],
      say: "পুরো কাজটা পাঁচ ধাপে চলে। কেউ প্রণামী দিলে তাঁর নামে জমা হয়, আর সাথে সাথে রশিদ পান। যিনি টাকাটা নিলেন, টাকাটা তাঁর হাতে আছে বলে লেখা থাকে। খরচ হলে খাত আর দোকানের নাম দিয়ে লেখা হয়। ম্যানেজার মিলিয়ে দেখে অনুমোদন দেন, তারপর সেটা সবাই দেখতে পান।" });
    add({ k: "shot2", img: img("sys-dash"), img2: img("sys-home-phone"), url: "rbcweb.site/fund", title: "এক পাতায় পুরো তহবিল", who: "সবার জন্য", sample: 1,
      points: ["মোট আয়, খরচ, আর হাতে কত আছে", "বাজেটের কতটা খরচ হয়ে গেছে", "ফোনে আর কম্পিউটারে একই হিসাব"],
      say: "এটা তহবিলের প্রথম পাতা। একবার তাকালেই বোঝা যায় মোট কত টাকা উঠেছে, কত খরচ হয়েছে, আর এখন তহবিলে কত আছে। বাজেটের কতটা খরচ হয়ে গেছে, তাও এখানে দেখা যায়। ফোনে খুললেও ঠিক একই হিসাব।" });
    add({ k: "phones", imgs: [img("sys-pronami-phone"), img("sys-pay-phone")], title: "প্রণামীর তালিকা ও জমা", who: "সহকারী ও ম্যানেজার",
      points: ["কার কত ধার্য, কত দিলেন, কত বাকি", "নাম খুঁজে, অঙ্ক লিখে জমা", "একবারে না পারলে, যতটুকু দিলেন ততটুকু"],
      say: "প্রণামীর তালিকায় প্রতিটি বাড়ির নাম আছে। কার কত ধার্য, কত দিয়েছেন, কত বাকি, সব এক নজরে। কেউ টাকা দিলে নাম খুঁজে অঙ্কটা লিখলেই জমা হয়ে যায়। কেউ একবারে পুরোটা দিতে না পারলে, যতটুকু দিলেন ততটুকুই জমা হয়।" });
    add({ k: "phones", imgs: [img("sys-receipt-phone")], title: "দেওয়ার সাথে সাথে রশিদ", who: "যিনি প্রণামী দিলেন",
      points: ["কত দিলেন, আর কত বাকি থাকল", "কে টাকাটা হাতে নিলেন", "ছবি, PDF, বা ছোট প্রিন্টারে কাগজে"],
      say: "টাকা দেওয়ার সাথে সাথে রশিদ। তাতে লেখা থাকে কত দিলেন, কত বাকি থাকল, আর কে টাকাটা হাতে নিলেন। রশিদটা ছবি বা PDF হিসেবে ফোনে পাঠানো যায়, আবার ছোট প্রিন্টারে কাগজেও প্রিন্ট করা যায়।" });
    add({ k: "catchart", title: "কোন খাতে কত খরচ", total: 92100, items: [{ label: "প্রতিমা", v: 35000 }, { label: "ডেকোরেশন ও আলো", v: 18000 }, { label: "প্রসাদ ও ভোগ", v: 14500 }, { label: "ঢাক ও বাদ্য", v: 9000 }, { label: "পুরোহিত দক্ষিণা", v: 7000 }, { label: "অন্যান্য", v: 8600 }],
      say: "খরচের হিসাব এভাবে ছবির মতো দেখা যায়। কোন খাতে সবচেয়ে বেশি টাকা গেল, একদম স্পষ্ট। এই নমুনায় প্রতিমায় গেছে সবচেয়ে বেশি, তারপর ডেকোরেশন আর আলো। পরের বছর বাজেট করার সময় এই ছবিটাই সবচেয়ে কাজে লাগবে।" });
    add({ k: "shot", img: img("sys-dash2"), url: "rbcweb.site/fund", title: "গ্রাফে দিনের পর দিনের হিসাব", who: "সবার জন্য", sample: 1,
      points: ["দিন ধরে কত উঠল, কত খরচ হলো", "আয় এলো কোথা থেকে: প্রণামী, অনুদান, দানবাক্স", "কার হাতে কত, পাশাপাশি দাগে"],
      say: "দিন ধরে কত টাকা উঠল আর কত খরচ হলো, গ্রাফে দেখা যায়। আয় কোথা থেকে এলো, প্রণামী, অনুদান, নাকি দানবাক্স, সেটাও আলাদা করে দেখা যায়।" });

    divider("কার হাতে কত টাকা", "প্রতিটি টাকার একজন দায়িত্বশীল", "#13955f", "এবার সবচেয়ে জরুরি কথা। টাকাটা এই মুহূর্তে কার হাতে আছে।");
    add({ k: "phones", imgs: [img("sys-cash-phone"), img("sys-statement-phone")], title: "প্রতিজনের হাতের হিসাব", who: "ম্যানেজার ও সহকারী",
      points: ["কে কত তুললেন, কত খরচ করলেন", "প্রতিজনের আলাদা বিবরণী", "ছবি বা PDF করে শেয়ার"],
      say: "পূজার সময় টাকা অনেকের হাত ঘুরে যায়। এখানে প্রতিজনের আলাদা হিসাব থাকে: কে কত তুললেন, কত খরচ করলেন, কত অন্যকে দিলেন, আর এখন তাঁর হাতে কত আছে। প্রত্যেকের বিবরণী ছবি বা PDF করে শেয়ার করা যায়।" });
    add({ k: "phones", imgs: [img("sys-check-phone")], title: "যখন খুশি ক্যাশ মেলানো", who: "ম্যানেজার",
      points: ["হাতে গুনে কত পেলেন, লিখুন", "কম বা বেশি হলে সাথে সাথে চোখে পড়ে", "প্রতিবার মেলানো ইতিহাসে থাকে"],
      say: "ম্যানেজার যখন খুশি যে কারো হাতের টাকা গুনে মিলিয়ে নিতে পারেন। হিসাবে যত থাকার কথা, আর গুনে যত পাওয়া গেল, দুটো পাশাপাশি দেখায়। কম বা বেশি হলে সাথে সাথে চোখে পড়ে। আর প্রতিবার মেলানোর কথা ইতিহাসে লেখা থাকে।" });
    add({ k: "phones", imgs: [img("sys-credit-phone")], title: "দোকানে বাকিতে কেনা", who: "ম্যানেজার ও সহকারী",
      points: ["কোন দোকান, কত টাকা, কে আনলেন", "অন্য কাউকে দিয়ে আনালেও লেখা যায়", "শোধ দিলে বাকি নিজে থেকেই কমে"],
      say: "পূজার সময় অনেক জিনিস দোকান থেকে বাকিতে আনতে হয়। কখনো নিজে আনা হয়, কখনো অন্য কাউকে দিয়ে আনানো হয়। এখন সেটাও লেখা থাকে: কোন দোকান, কত টাকা, কে আনলেন। পরে শোধ দিলে দোকানের বাকি নিজে থেকেই কমে যায়।" });
    add({ k: "shot", img: img("sys-cash"), url: "rbcweb.site/fund", title: "কোন দোকানে কত বাকি, কে কত পাবেন", who: "ম্যানেজার ও কমিটি", sample: 1,
      points: ["প্রতিটি দোকানের বাকি আলাদা", "কে কত টাকা পাবেন, এক তালিকায়", "সব দেনা মিটিয়ে আসলে কত থাকবে"],
      say: "এই পাতায় দেখা যায় কোন দোকানে এখনো কত বাকি, আর কে কত টাকা পাবেন। সবচেয়ে কাজের হিসাবটা হলো, সব দেনা মিটিয়ে দেওয়ার পর তহবিলে আসলে কত থাকবে। তাই পূজার পরে দোকানদার এসে হঠাৎ বাকি চাইলে আর অবাক হতে হবে না।" });

    divider("স্বচ্ছতা ও নিরাপত্তা", "লুকানোর কিছু নেই, হারানোরও ভয় নেই", "#0f86a8", "এবার বলি, এই হিসাবে কেন ভরসা করা যায়।");
    add({ k: "phones", imgs: [img("sys-review-phone"), img("sys-history-phone")], title: "অনুমোদন আর পুরো ইতিহাস", who: "ম্যানেজার ও কমিটি",
      points: ["সহকারীর লেখা আগে মিলিয়ে দেখা হয়", "কে কখন কী লিখলেন, কী বদলালেন", "আগে কত ছিল, পরে কত হলো, দুটোই থাকে"],
      say: "সহকারী কোনো খরচ লিখলে সেটা সরাসরি হিসাবে ঢোকে না। আগে ম্যানেজার মিলিয়ে দেখে অনুমোদন দেন। আর প্রতিটি বদলের ইতিহাস থাকে: কে কখন কী লিখলেন, আগে কত ছিল, পরে কত করা হলো।" });
    add({ k: "feature", icon: "shield", title: "কোনো হিসাব চুপিচুপি মোছা যায় না", points: ["ভুল হলে মুছে নয়, সংশোধন করে ঠিক হয়", "আগের লেখাও ইতিহাসে থেকে যায়", "যাঁর যতটুকু দায়িত্ব, ততটুকুই অনুমতি"],
      say: "এই ব্যবস্থায় কোনো হিসাব চুপিচুপি মুছে ফেলা যায় না। ভুল হলে মুছে না, সংশোধন করে ঠিক করা হয়, আর আগের লেখাটাও থেকে যায়। যাঁর যতটুকু দায়িত্ব, তিনি ঠিক ততটুকুই করতে পারেন।" });
    add({ k: "roles", title: "কে কী করতে পারেন", roles: [["ম্যানেজার", "অনুমোদন, ক্যাশ মেলানো, রিপোর্ট", "#d6336c", "shield"], ["সহকারী", "প্রণামী তোলা, খরচ লেখা", "#3d4bd6", "wallet"], ["কমিটি", "সব হিসাব দেখা, রিপোর্টে সই", "#0f86a8", "users"], ["গ্রামবাসী", "প্রণামী, খরচ, গ্রাফ দেখা", "#13955f", "home"]],
      say: "কে কী করতে পারেন, তা আগে থেকেই ঠিক করা থাকে। ম্যানেজার অনুমোদন দেন, ক্যাশ মেলান, রিপোর্ট তৈরি করেন। সহকারীরা প্রণামী তোলেন আর খরচ লেখেন। কমিটি সব হিসাব দেখেন। আর গ্রামবাসীরা দেখতে পান কার কত প্রণামী, কোথায় কত খরচ।" });
    add({ k: "feature", icon: "cloud", title: "হিসাব হারানোর ভয় নেই", points: ["প্রতিদিন আলাদা জায়গায় একটা কপি থাকে", "মূল সার্ভারে সমস্যা হলেও হিসাব দেখা যায়", "কারো ফোন হারালেও হিসাব হারায় না"],
      say: "খাতা হারিয়ে যেতে পারে, ভিজে নষ্ট হতে পারে। এখানে সেই ভয় নেই। হিসাবের একটা কপি প্রতিদিন আলাদা জায়গায় রাখা হয়। মূল সার্ভারে কোনো সমস্যা হলেও সেই কপি থেকে হিসাব দেখা যায়। আর কারো ফোন হারালেও হিসাব হারায় না।" });

    divider("পূজা শেষের রিপোর্ট", "এক চাপে, প্রিন্ট করার মতো", "#e0751a", "পূজা শেষ হলে এবার হিসাব বুঝিয়ে দেওয়ার পালা।");
    add({ k: "shot", img: img("sys-report"), url: "rbcweb.site/fund", title: "পূর্ণাঙ্গ হিসাবের রিপোর্ট", who: "ম্যানেজার তৈরি করেন, সবাই পান", sample: 1,
      points: ["আয়, খরচ, খাত ধরে পুরো হিসাব", "গ্রাফ, টেবিল আর সহজ ভাষায় মূল কথা", "নিচে ম্যানেজার, কোষাধ্যক্ষ ও সভাপতির সই"],
      say: "ম্যানেজার এক চাপেই পুরো পূজার রিপোর্ট তৈরি করতে পারেন। তাতে থাকে মোট আয়, খরচ, খাত ধরে হিসাব, গ্রাফ, কার হাতে কত ছিল, দোকানের বাকি। একদম নিচে ম্যানেজার, কোষাধ্যক্ষ আর সভাপতির সইয়ের জায়গা।" });
    add({ k: "roles", title: "যেভাবে খুশি পৌঁছে দিন", roles: [["ছবি", "মেসেঞ্জার বা হোয়াটসঅ্যাপে পাঠান", "#3d4bd6", "image"], ["PDF", "A4 মাপে, পাতা ভাগ করে", "#d6336c", "doc"], ["প্রিন্ট", "মন্দিরের নোটিশ বোর্ডে", "#13955f", "print"], ["শেয়ার", "ফোন থেকে এক চাপে", "#e0751a", "share"]],
      say: "রিপোর্টটা ছবি করে মেসেঞ্জার বা হোয়াটসঅ্যাপে পাঠানো যায়, PDF করে রেখে দেওয়া যায়, আবার প্রিন্ট করে মন্দিরের নোটিশ বোর্ডেও টাঙানো যায়।" });

    divider("আপনার জন্য কী বদলাবে", "প্রশ্নের উত্তর, ফোনের পর্দায়", "#9b4dd8", "শেষে বলি, এই ব্যবস্থায় আপনার কী লাভ।");
    add({ k: "promise", title: "এক কথায়", items: [["১০০%", "প্রতিটি টাকা লেখা থাকে", "#3d4bd6"], ["২৪ ঘণ্টা", "যখন খুশি দেখা যায়", "#13955f"], ["০", "চুপিচুপি মোছা হিসাব", "#d6336c"], ["১ চাপে", "পূজা শেষের পুরো রিপোর্ট", "#e0751a"]],
      say: "এক কথায় বললে: প্রতিটা টাকা লেখা থাকে। দিনে হোক বা রাতে, যখন খুশি দেখা যায়। কোনো হিসাব চুপিচুপি মোছা যায় না। আর পূজা শেষের রিপোর্ট পেতে এক চাপই যথেষ্ট।" });
    add({ k: "persona", title: "গ্রামবাসী হিসেবে আপনি", sub: "ফোন থাকলেই যথেষ্ট", items: ["আপনার প্রণামী জমা হলো কি না, নিজেই দেখুন", "কোন খাতে কত খরচ, কাউকে জিজ্ঞেস না করে", "রশিদ ফোনে রেখে দিন", "খটকা লাগলে হিসাব দেখিয়ে প্রশ্ন করুন"],
      say: "আপনার দিক থেকে বললে, আপনার প্রণামী ঠিকমতো জমা হলো কি না, নিজেই দেখে নিতে পারবেন। কোথায় কত খরচ হলো, কাউকে জিজ্ঞেস না করেই জানতে পারবেন। কোনো খটকা লাগলে হিসাবটা দেখিয়েই প্রশ্ন করতে পারবেন।" });
    add({ k: "faq", title: "আপনাদের প্রশ্ন", qa: [["ফোন চালাতে না জানলে?", "পাশের যে কেউ দেখিয়ে দিতে পারবেন। রশিদ কাগজেও প্রিন্ট হয়।"], ["দেখতে কি টাকা লাগে?", "না। দেখার জন্য কোনো টাকা লাগে না।"], ["ইন্টারনেট না থাকলে?", "পরে দেখলেই হবে। হিসাব কোথাও হারায় না।"], ["ভুল লেখা হলে?", "ম্যানেজার সংশোধন করেন, আগের লেখাও থেকে যায়।"]],
      say: "কয়েকটা প্রশ্ন প্রায়ই আসে। যাঁরা ফোন চালাতে পারেন না, তাঁদের পাশের যে কেউ দেখিয়ে দিতে পারবেন, আর রশিদ কাগজেও প্রিন্ট করা যায়। দেখার জন্য কোনো টাকা লাগে না। ইন্টারনেট না থাকলে পরে দেখলেই হবে, হিসাব হারায় না। আর ভুল লেখা হলে ম্যানেজার সংশোধন করেন, আগের লেখাটাও থেকে যায়।" });
    add({ k: "steps", title: "কীভাবে দেখবেন", steps: [["rbcweb.site খুলুন", "ফোনের যেকোনো ব্রাউজারে"], ["“তহবিল” বাছুন", "উপরের মেনু থেকে"], ["পূজাটি বাছুন", "যেমন: দুর্গাপূজা"], ["দেখে নিন", "প্রণামী, খরচ, গ্রাফ"]],
      say: "দেখা খুব সহজ। ফোনে rbcweb.site খুলুন, মেনু থেকে তহবিল বেছে নিন, তারপর পূজাটা বাছুন। ব্যস, প্রণামী, খরচ, গ্রাফ সব আপনার সামনে।" });
    add({ k: "feature", icon: "bank", title: "বাড়তি টাকা থাকে ব্যাংকে", points: ["খরচ মিটিয়ে বেঁচে যাওয়া টাকা জমা হয় ব্যাংকে", "কোনো একজনের নামে নয়, চারজনের যৌথ নামে", "কেউ একা তুলতে বা নিজের কাজে লাগাতে পারেন না"],
      say: "আর একটা জরুরি কথা। পূজার খরচ মিটিয়ে যে টাকা বেঁচে যায়, সেটা কারো পকেটে বা কারো ঘরে থাকে না। সেই টাকা জমা থাকে ব্যাংকে। আর ব্যাংকের সেই হিসাব কোনো একজনের নামে নয়। তাই কেউ একা চাইলেই সেই টাকা তুলতে পারেন না, নিজের কাজেও লাগাতে পারেন না।" });
    add({ k: "joint", title: "চারজন একসাথে না হলে টাকা ওঠে না", names: ["সুব্রত দাস", "তন্ময় দাস", "সৌরভ দাস", "গৌরাঙ্গ রায়"], caption: "সব দিক থেকেই আপনার টাকা নিরাপদ",
      say: "ব্যাংকের হিসাবটা আছে চারজনের নামে: সুব্রত দাস, তন্ময় দাস, সৌরভ দাস আর গৌরাঙ্গ রায়। এই চারজন একসাথে না হলে ব্যাংক থেকে একটা টাকাও তোলা যায় না। তাই খাতার হিসাব থেকে ব্যাংক পর্যন্ত, সব দিক থেকেই আপনার টাকা নিরাপদ।" });
    section = "সমাপ্তি"; accent = "#3d4bd6";
    add({ k: "end", th: "end", title: "ধন্যবাদ", org: org, cta: "rbcweb.site/system", facts: [],
      say: "সবাইকে ধন্যবাদ। এই উপস্থাপনাটা rbcweb.site/system ঠিকানায় যখন খুশি আবার দেখতে পারবেন। আমরা চাই, এবারের পূজার প্রতিটা টাকার হিসাব সবার সামনে থাকুক। আপনাদের সহযোগিতা চাই।" });
    add({ k: "motto", th: "end", title: "আমরা দিতে চাই, নিতে নই", lines: ["আমরা দিতে চাই,", "নিতে নই।"], thanks: "ধন্যবাদ", org: org,
      say: "শেষে শুধু একটা কথা। আমরা দিতে চাই, নিতে নই। ধন্যবাদ।" });
    return { v: 2, org: org, deck: "system", years: [], cat: "", catLabel: "", sample: true, made: new Date().toISOString(), asOf: "", slides: S };
  }
  function buildDeck(data, opts) {
    if (opts && opts.deck === "system") return systemDeck(data || {}, opts);
    data = data || {}; opts = opts || {};
    var allow = {}; (data.allowed || []).forEach(function (k) { allow[k] = 1; });
    var can = function (k) { return !!allow[k]; };
    var all = yearsIn(data), cat = opts.cat || "all", deck = opts.deck || "finance";
    var years = (opts.years && opts.years.length ? opts.years : opts.year ? [opts.year] : all.slice(0, 1)).filter(function (y) { return all.indexOf(y) >= 0; });
    years = years.slice().sort(function (a, c) { return a - c; });
    if (!years.length && all.length) years = [all[0]];
    var types = pujaTypes(data), pujaKeys = opts.pujas && opts.pujas.length ? opts.pujas : types.map(function (t) { return t.key; });
    var org = data.org || "রূপসী বাংলা ক্লাব", S = [], section = "", theme = "year", accent = THEME.cover;
    var yLabel = years.length > 1 ? bn(years[0]) + " – " + bn(years[years.length - 1]) : bn(years[0] || "");
    var add = function (s) { s.sec = s.sec || section; s.th = s.th || theme; s.acc = s.acc || (s.th === "cover" ? THEME.cover : accent); S.push(s); };
    var agenda = [];
    var n = 0, nn = function () { n++; return n < 10 ? "০" + bn(n) : bn(n); };
    var divider = function (title, sub, color, note) { section = title; theme = "sec"; accent = color || THEME.year; agenda.push({ t: title, c: accent }); add({ k: "divider", num: nn(), title: title, sub: sub, note: note || "বলুন: এখন আমরা দেখব " + title + "।" }); };

    var TITLE = { finance: "আয়-ব্যয়ের হিসাব", compare: "বছরে বছরে তুলনা", puja: "পূজার হিসাব", website: "ওয়েবসাইট পরিচিতি", full: "বার্ষিক প্রতিবেদন" }[deck];
    var showCat = deck !== "website" && deck !== "puja";
    // পূজার হিসাবে প্রচ্ছদে প্রতিটি পূজার বাছাই করা বছরগুলো মিলিয়ে
    var coverYears = years;
    if (deck === "puja" && opts.pujaYears) { var u = {}; types.filter(function (t) { return pujaKeys.indexOf(t.key) >= 0; }).forEach(function (t) { (opts.pujaYears[t.key] && opts.pujaYears[t.key].length ? opts.pujaYears[t.key] : years).forEach(function (y) { u[y] = 1; }); }); coverYears = Object.keys(u).map(Number).sort(function (a, c) { return a - c; }); }
    add({ k: "cover", sec: "শুরু", th: "cover", title: TITLE, org: org, years: deck === "website" ? [] : coverYears.filter(function (y) { return deck === "puja" || hasFin(yearFin(data, y, cat)) || (deck === "full" && (data.puja || []).some(function (p) { return p.year === y; })); }), sub: showCat ? CAT[cat] : deck === "website" ? "সবার জন্য সহজ নির্দেশিকা" : "", by: opts.presenter || data.by || "",
      note: "সবাইকে শুভেচ্ছা জানান। বলুন: আজ আমরা " + TITLE + (deck !== "website" ? " (" + yLabel + ")" : "") + " সবার সামনে তুলে ধরব। প্রতিটি সংখ্যা ক্লাবের ওয়েবসাইটের হিসাব থেকে সরাসরি নেওয়া।" });
    var agendaSlide = { k: "agenda", sec: "শুরু", th: "cover", title: "আজ যা দেখব", items: agenda, note: "বলুন: আজকের আলোচনায় এই বিষয়গুলো থাকবে। প্রতিটি অংশ শেষে প্রশ্ন করা যাবে।" };
    S.push(agendaSlide);

    // তুলনা শুধু বাছাই করা বছরগুলোর মধ্যে: আগের বাছাই করা বছর (না থাকলে তুলনা নেই)
    function financeYear(y, brief) {
      var yi = years.indexOf(y), py = null;
      for (var q = yi - 1; q >= 0; q--) { if (hasFin(yearFin(data, years[q], cat))) { py = years[q]; break; } }
      var f = yearFin(data, y, cat), prev = py ? yearFin(data, py, cat) : null;
      if (!hasFin(f)) { add({ k: "empty", title: bn(y) + " সালের হিসাব", text: "এই বছরের কোনো আয়-ব্যয় এখনো যোগ করা হয়নি।", note: "বলুন: এ বছরের হিসাব এখনো ওয়েবসাইটে তোলা হয়নি।" }); return; }
      var dI = prev ? delta(f.income, prev.income) : null, dE = prev ? delta(f.expense, prev.expense) : null, dB = prev ? delta(f.balance, prev.balance) : null;
      if (can("summary")) {
        add({ k: "summary", title: bn(y) + " · এক নজরে", f: f, prev: prev, py: py, d: { i: dI, e: dE, b: dB },
          ins: [
            f.balance >= 0 ? "সব খরচের পরেও " + b(money(f.balance)) + " হাতে বাড়তি থেকেছে।" : "আয়ের চেয়ে " + b(money(-f.balance)) + " বেশি খরচ হয়েছে।",
            prev ? "আয় " + deltaWord(dI, py) + "; খরচ " + deltaWord(dE, py).replace(bn(py) + " সালের চেয়ে ", "") + "।" : "",
            f.inTypes[0] ? "সবচেয়ে বড় আয়: " + b(f.inTypes[0].label) + " (" + bn(pct(f.inTypes[0].v, f.income)) + "%)।" : "",
            f.bank ? "ব্যাংকে রাখা " + b(money(f.bank)) + " খরচ নয়, ভবিষ্যতের সঞ্চয়।" : ""],
          note: "বলুন: " + bn(y) + " সালে মোট আয় " + money(f.income) + ", খরচ " + money(f.expense) + "। " + (f.balance >= 0 ? "তাই হাতে বাড়তি থেকেছে " + money(f.balance) + "।" : "অর্থাৎ আয়ের চেয়ে " + money(-f.balance) + " বেশি খরচ হয়েছে।") + (prev ? " আয় " + deltaWord(dI, py) + "।" : "") });
      }
      if (brief) return;
      if (can("income") && f.inTypes.length) add({ k: "split", kind: "income", title: "আয় কোথা থেকে এলো", items: f.inTypes, total: f.income, prev: prev && prev.inTypes, py: py, count: f.nIn, y: y,
        note: "বলুন: মোট " + bn(f.nIn) + "টি আয়ের হিসাব। সবচেয়ে বেশি এসেছে " + f.inTypes[0].label + " থেকে, " + money(f.inTypes[0].v) + "; অর্থাৎ প্রতি ১০০ টাকার " + bn(pct(f.inTypes[0].v, f.income)) + " টাকা।" });
      if (can("expense") && f.exTypes.length) add({ k: "split", kind: "expense", title: "টাকা কোথায় খরচ হলো", items: f.exTypes, total: f.expense, prev: prev && prev.exTypes, py: py, count: f.nEx, y: y,
        note: "বলুন: মোট " + bn(f.nEx) + "টি খরচের হিসাব। সবচেয়ে বড় খরচ " + f.exTypes[0].label + ", " + money(f.exTypes[0].v) + "। চাইলে প্রতিটি খাত পড়ে শোনান।" });
      if (can("monthly")) {
        var bestI = f.months.slice().sort(function (a, c) { return c.inc - a.inc; })[0], bestE = f.months.slice().sort(function (a, c) { return c.ex - a.ex; })[0];
        add({ k: "monthly", title: "মাসে মাসে আয় ও ব্যয়", f: f, bestI: bestI, bestE: bestE, y: y,
          note: "বলুন: নীল খুঁটি আয়, লাল খুঁটি খরচ। হলুদ আলো দেওয়া মাসে সবচেয়ে বেশি আয় হয়েছে: " + MONTHS_F[bestI.m - 1] + " (" + money(bestI.inc) + ")। সবচেয়ে বেশি খরচ " + MONTHS_F[bestE.m - 1] + " মাসে।" });
      }
      if (can("monthly")) {
        var Q = [0, 1, 2, 3].map(function (qi) { var ms = f.months.slice(qi * 3, qi * 3 + 3); return { q: qi, inc: sum(ms, function (m) { return m.inc; }), ex: sum(ms, function (m) { return m.ex; }) }; });
        var bestQ = Q.slice().sort(function (a, c) { return (c.inc - c.ex) - (a.inc - a.ex); })[0];
        add({ k: "quarters", title: "তিন মাস করে হিসাব", q: Q, best: bestQ.q, y: y, note: "বলুন: বছরকে চার ভাগে দেখলে বোঝা যায় কখন বেশি আয়, কখন বেশি খরচ। সবচেয়ে ভালো সময় " + ["জানুয়ারি–মার্চ", "এপ্রিল–জুন", "জুলাই–সেপ্টেম্বর", "অক্টোবর–ডিসেম্বর"][bestQ.q] + "।" });
      }
      if (can("category") && cat === "all") {
        var c = yearFin(data, y, "rbc"), v = yearFin(data, y, "village");
        if (hasFin(c) && hasFin(v)) add({ k: "cats", title: "ক্লাব ও গ্রাম আলাদা করে", c: c, v: v, y: y, note: "বলুন: ক্লাবের আয় " + money(c.income) + ", খরচ " + money(c.expense) + "। গ্রামের আয় " + money(v.income) + ", খরচ " + money(v.expense) + "। দুটো হিসাব সম্পূর্ণ আলাদা রাখা হয়।" });
      }
    }
    function compareAll() {
      if (!can("compare")) return;
      var fs = years.map(function (y) { return yearFin(data, y, cat); }).filter(hasFin);
      if (fs.length < 2) return;
      var first = fs[0], last = fs[fs.length - 1];
      var best = fs.slice().sort(function (a, c) { return c.balance - a.balance; })[0], most = fs.slice().sort(function (a, c) { return c.income - a.income; })[0];
      // বছর বেশি হলে চার্ট ভাগ করে (প্রতি স্লাইডে সর্বোচ্চ ৮ বছর)
      chunk(fs, 8).forEach(function (part, pi, parts) {
        add({ k: "trend", title: "বছরে বছরে আয়, ব্যয় ও উদ্বৃত্ত" + (parts.length > 1 ? " (" + bn(pi + 1) + "/" + bn(parts.length) + ")" : ""), fs: part,
          ins: pi === parts.length - 1 ? ["আয় " + bn(first.y) + " সালে " + b(short(first.income)) + ", " + bn(last.y) + " সালে " + b(short(last.income)) + "।",
            "সবচেয়ে বেশি আয়ের বছর " + b(bn(most.y)) + " (" + short(most.income) + ")।", "সবচেয়ে বেশি উদ্বৃত্ত " + b(bn(best.y)) + " সালে: " + b(money(best.balance)) + "।"] : [],
          note: "বলুন: প্রতি বছরের আয় (নীল), খরচ (লাল) আর উদ্বৃত্ত (সবুজ) পাশাপাশি। সবচেয়ে ভালো বছর " + bn(best.y) + "।" });
      });
      add({ k: "savings", title: "সঞ্চয়: উদ্বৃত্ত ও ব্যাংকে জমা", fs: fs.slice(-8), note: "বলুন: প্রতি বছরে কত টাকা বাড়তি থেকেছে (সবুজ) আর কত ব্যাংকে রাখা হয়েছে (ফিরোজা)। নিচের রেখায় সব বছর মিলিয়ে মোট উদ্বৃত্ত।" });
      add({ k: "yearTable", title: "প্রতি বছরের সারাংশ", fs: fs, note: "বলুন: প্রতিটি সারিতে একটি বছর। শেষ কলামে আগের বছরের তুলনায় আয় কত ভাগ বাড়ল বা কমল।" });
      var keys_ = {}; fs.forEach(function (f) { f.inTypes.forEach(function (t) { keys_["i:" + t.k] = t.label; }); f.exTypes.forEach(function (t) { keys_["e:" + t.k] = t.label; }); });
      var rows = Object.keys(keys_).map(function (k) {
        var list = k[0] === "i" ? "inTypes" : "exTypes", key = k.slice(2);
        return { side: k[0], label: keys_[k], vals: fs.map(function (f) { var x = f[list].filter(function (t) { return t.k === key; })[0]; return x ? x.v : 0; }) };
      }).sort(function (a, c) { return sum(c.vals) - sum(a.vals); });
      chunk(fs, 6).forEach(function (part, pi, parts) {
        var idx = fs.indexOf(part[0]);
        add({ k: "cmpTable", title: "খাতভিত্তিক তুলনা" + (parts.length > 1 ? " (" + bn(pi + 1) + "/" + bn(parts.length) + ")" : ""), fs: part,
          rows: rows.map(function (r) { return { side: r.side, label: r.label, vals: r.vals.slice(idx, idx + part.length) }; }),
          note: "বলুন: প্রতিটি খাতে কোন বছরে কত হয়েছে। শেষ কলামে প্রথম বছরের তুলনায় শেষ বছরে কত ভাগ বাড়ল বা কমল। সবুজ ভালো, লাল খেয়াল রাখার মতো।" });
      });
    }
    function pujaSection(t, ti) {
      var pys = opts.pujaYears && opts.pujaYears[t.key] && opts.pujaYears[t.key].length ? opts.pujaYears[t.key].slice().sort(function (a, c) { return a - c; }) : years;
      var recs = (data.puja || []).map(pujaRec).filter(function (p) { return p.key === t.key && p.year && pys.indexOf(p.year) >= 0; }).sort(function (a, c) { return a.year - c.year; });
      var hasY = function (y) { return recs.some(function (r) { return r.year === y; }) || (data.pronami || []).some(function (c) { return pujaKeyOfName(c.name) === t.key && c.year === y && c.count; }); };
      var noY = pys.filter(function (y) { return !hasY(y); });
      if (noY.length) missing.push({ what: t.label, years: noY });
      pys = pys.filter(hasY);
      var camps = (data.pronami || []).filter(function (c) { return pujaKeyOfName(c.name) === t.key && pys.indexOf(c.year) >= 0 && c.count; }).sort(function (a, c) { return a.year - c.year; });
      if (!recs.length && !camps.length) return;
      divider(t.label, pys.length > 1 ? bn(pys[0]) + " – " + bn(pys[pys.length - 1]) : bn(pys[0] || ""), PUJA_COLORS[(ti || 0) % PUJA_COLORS.length], "বলুন: এখন " + t.label + "-র হিসাব। প্রতি বছরের আয়-ব্যয়, প্রণামী আদায় আর শেষে বছরগুলোর তুলনা।");
      pys.forEach(function (y) {
        var p = recs.filter(function (r) { return r.year === y; })[0], prevP = null;
        for (var q = pys.indexOf(y) - 1; q >= 0 && !prevP; q--) prevP = recs.filter(function (r) { return r.year === pys[q]; })[0] || null;
        var camp = camps.filter(function (c) { return c.year === y; })[0];
        if (p && can("puja")) {
          var dI = prevP ? delta(p.income, prevP.income) : null, dE = prevP ? delta(p.expense, prevP.expense) : null;
          add({ k: "puja", title: t.label + " " + bn(y), p: p, prev: prevP, py: prevP ? prevP.year : null, d: { i: dI, e: dE },
            ins: [p.balance >= 0 ? "সব খরচের পর উদ্বৃত্ত " + b(money(p.balance)) + "।" : "খরচ আয়ের চেয়ে " + b(money(-p.balance)) + " বেশি।",
              p.ex[0] ? "সবচেয়ে বড় খরচ " + b(p.ex[0].label) + " (" + bn(pct(p.ex[0].v, p.expense)) + "%)।" : "",
              prevP ? "খরচ " + deltaWord(dE, prevP.year) + "।" : ""],
            note: "বলুন: " + bn(y) + " সালের " + t.label + "-য় আয় " + money(p.income) + ", খরচ " + money(p.expense) + "। " + (p.balance >= 0 ? "উদ্বৃত্ত " + money(p.balance) + "।" : "ঘাটতি " + money(-p.balance) + "।") + (p.ex[0] ? " সবচেয়ে বড় খরচ " + p.ex[0].label + "।" : "") });
        }
        if (camp && can("pronami")) { add({ k: "pronami1", acc: THEME.pron, title: t.label + " " + bn(y) + " · প্রণামী", c: camp,
          note: "বলুন: " + bn(camp.count) + " জনের কাছে মোট " + money(camp.fixed) + " প্রণামী ধার্য হয়েছিল। আদায় হয়েছে " + money(camp.paid) + " (" + bn(pct(camp.paid, camp.fixed)) + "%), বাকি " + money(camp.remaining) + "। " + bn(camp.cleared) + " জন পুরো পরিশোধ করেছেন।" }); }
      });
      if (recs.length >= 2 && can("puja")) {
        add({ k: "pujaYears", title: t.label + " · সব বছর এক নজরে", list: recs, camps: camps, note: "বলুন: প্রতিটি বছরের " + t.label + "-র আয়, খরচ, উদ্বৃত্ত আর প্রণামী আদায়ের হার এক টেবিলে।" });
        var first = recs[0], last = recs[recs.length - 1];
        var heads = {}; recs.forEach(function (r) { r.ex.forEach(function (x) { heads[x.k] = x.label; }); });
        var rows = Object.keys(heads).map(function (k) { return { label: heads[k], vals: recs.map(function (r) { var x = r.ex.filter(function (e) { return e.k === k; })[0]; return x ? x.v : 0; }) }; }).sort(function (a, c) { return sum(c.vals) - sum(a.vals); });
        chunk(recs, 6).forEach(function (part, pi, parts) {
          var idx = recs.indexOf(part[0]);
          add({ k: "pujaTrend", title: t.label + " · বছরে বছরে" + (parts.length > 1 ? " (" + bn(pi + 1) + "/" + bn(parts.length) + ")" : ""), list: part, rows: rows.map(function (r) { return { label: r.label, vals: r.vals.slice(idx, idx + part.length) }; }),
            ins: pi === parts.length - 1 ? ["খরচ " + bn(first.year) + " সালে " + b(short(first.expense)) + ", " + bn(last.year) + " সালে " + b(short(last.expense)) + "।", "আয় " + b(short(first.income)) + " থেকে " + b(short(last.income)) + "।"] : [],
            note: "বলুন: একই পূজার কয়েক বছরের হিসাব পাশাপাশি। ডান পাশের টেবিলে প্রতিটি খরচের খাত বছর অনুযায়ী।" });
        });
      }
    }
    function website() {
      var st = data.site || {};
      var W = function (s2) { s2.acc = s2.acc || accent; add(s2); };
      divider("আমাদের ওয়েবসাইট", "rbcweb.site · ক্লাবের সব কিছু এক জায়গায়", "#8b3fd1", "বলুন: এখন দেখাব আমাদের ক্লাবের ওয়েবসাইটে কী কী আছে, আর কে কোন অংশ দেখতে পারেন।");
      W({ k: "siteStats", title: "ওয়েবসাইট এক নজরে", s: st, note: "বলুন: rbcweb.site ক্লাবের নিজের ওয়েবসাইট। এখানে " + bn(st.users || 0) + " জন নিবন্ধিত, " + bn(st.news || 0) + "টি সংবাদ আর " + bn(st.events || 0) + "টি উৎসবের তথ্য আছে।" });
      var SH = [
        ["home", "হোমপেজ", "সবার জন্য", ["ক্লাব ও গ্রামের খবর, ছবিসহ", "আসন্ন উৎসব আর বিশেষ দিনের তালিকা", "আজকের বাংলা তারিখ ও তিথি এক নজরে"], "বলুন: সাইট খুললেই ক্লাবের ছবি, খবর আর সামনের উৎসবগুলো দেখা যায়। লগইন লাগে না।"],
        ["news", "সংবাদ", "সবার জন্য", ["ক্লাব ও গ্রামের প্রতিটি আয়োজনের খবর", "ছবি সহ বিস্তারিত লেখা", "পুরনো সব সংবাদও এক জায়গায়"], "বলুন: ক্লাব ও গ্রামের সব খবর এখানে জমা থাকে, যে কেউ পড়তে পারেন।"],
        ["upcoming", "উৎসবের তালিকা", "সবার জন্য", ["পূজা, একাদশী, পূর্ণিমা কবে", "আর কত দিন বাকি, লেখা থাকে", "মাস ধরে সাজানো, খুঁজতে সহজ"], "বলুন: সামনের সব পূজা-পার্বণ মাস ধরে সাজানো, আর কত দিন বাকি তাও লেখা।"],
        ["today", "আজকের বাংলা তারিখ", "সবার জন্য", ["আজ কত তারিখ, কোন তিথি", "সূর্যোদয় ও সূর্যাস্তের সময়", "সামনের পূজা ও বিশেষ দিন"], "বলুন: প্রতিদিনের বাংলা তারিখ, তিথি আর সূর্যোদয়ের সময় এক পাতায়।"]
      ];
      SH.forEach(function (x) { W({ k: "shot", img: "/present/shots/" + x[0] + ".jpg", url: "rbcweb.site" + (x[0] === "home" ? "" : x[0] === "news" ? "/posts/all" : x[0] === "upcoming" ? "/upcomming" : "/ajker-bangla-tarikh"), title: x[1], who: x[2], points: x[3], note: x[4] }); });
      W({ k: "shot2", img: "/present/shots/panjika.jpg", img2: "/present/shots/panjika-phone.jpg", url: "rbcweb.site/panjika", title: "দিনক্ষণ: সম্পূর্ণ বাংলা পঞ্জিকা", who: "সবার জন্য · বিনামূল্যে", points: ["তিথি, নক্ষত্র, পূজা-পার্বণ, একাদশী", "বিবাহ ও শুভ দিনের তালিকা", "ফোনে অ্যাপের মতো, ইন্টারনেট ছাড়াও"], note: "বলুন: লোকনাথ-নবযুগ পঞ্জিকার মতো সূর্যসিদ্ধান্ত মতে গণনা করা পুরো বাংলা পঞ্জিকা, ফোনে অ্যাপের মতো ইনস্টল করা যায়।" });

      W({ k: "shot2", img: "/present/shots/panjika-puja.jpg", img2: "/present/shots/panjika-ekadashi.jpg", url: "rbcweb.site/panjika", title: "পূজা-পার্বণ ও একাদশী", who: "সবার জন্য · বিনামূল্যে", points: ["সারা বছরের পূজা ও উৎসবের তারিখ", "একাদশী ও পারণের সঠিক সময়", "প্রিন্ট বা PDF করে রাখা যায়"], note: "বলুন: কোন পূজা কবে, একাদশীর পারণ কখন, সব আগে থেকেই জানা যায়, প্যাডে ডাউনলোডও করা যায়।" });

      divider("সদস্যদের জন্য", "লগইন করলে যা খুলে যায়", "#13955f", "বলুন: নিবন্ধন করে লগইন করলে সদস্যরা আরও অনেক কিছু দেখতে পান।");
      W({ k: "mock", v: "pronami", title: "পূজার প্রণামীর তালিকা", who: "গ্রামবাসী ও ক্লাব সদস্য", points: ["প্রতিটি পূজার আলাদা তালিকা", "কে কত দিয়েছেন, কার কত বাকি", "পুরনো বছরের তালিকাও দেখা যায়"], note: "বলুন: প্রণামীর তালিকা স্বচ্ছ, সবাই দেখতে পারেন কে দিয়েছেন আর কার বাকি। (এখানে নমুনা ছবি, আসল নাম-টাকা নয়)" });
      W({ k: "mock", v: "puja", title: "পূজার আয়-ব্যয়", who: "গ্রামবাসী ও ক্লাব সদস্য", points: ["প্রতিটি পূজার আয় ও খরচ", "প্রতিমা, ডেকোরেশন, প্রসাদ… খাত ধরে", "বছর অনুযায়ী আলাদা"], note: "বলুন: প্রতিটি পূজায় কোথায় কত খরচ হলো, সদস্যরা নিজেরাই দেখতে পান।" });
      W({ k: "mock", v: "finance", title: "ক্লাবের আয় ও ব্যয়", who: "ক্লাব সদস্য", points: ["প্রতিটি আয়-ব্যয় তারিখসহ", "ক্লাব ও গ্রামের হিসাব আলাদা", "খুঁজে দেখা, তারিখ বাছাই"], note: "বলুন: ক্লাবের প্রতিটি টাকার হিসাব সদস্যরা নিজেরাই মিলিয়ে দেখতে পারেন। কোনো কিছু লুকানো নেই।" });
      W({ k: "mock", v: "cada", title: "আমার মাসিক চাঁদা ও বকেয়া", who: "ক্লাব সদস্য", points: ["কোন মাস পর্যন্ত দেওয়া হয়েছে", "কত মাস বাকি, কত টাকা", "দেওয়ার পর রশিদ ও হিসাব"], note: "বলুন: প্রত্যেক সদস্য নিজের চাঁদার হিসাব দেখতে পান: কোন মাস পর্যন্ত দেওয়া, কত বাকি।" });
      W({ k: "mock", v: "post", title: "নিজেই খবর ও উৎসব যোগ করুন", who: "গ্রামবাসী ও ক্লাব সদস্য", points: ["ছবিসহ সংবাদ লিখুন", "উৎসবের তারিখ ও কর্মসূচি দিন", "নিজের লেখা নিজে এডিট করুন"], note: "বলুন: গ্রামবাসী আর সদস্যরা নিজেরাই খবর ও উৎসবের তথ্য দিতে পারেন।" });

      divider("ক্লাব পরিচালনা", "দায়িত্বপ্রাপ্তদের কাজ সহজ", "#d6336c", "বলুন: যাঁরা ক্লাব চালান, তাঁদের সব কাজ এখন ওয়েবসাইটেই।");
      W({ k: "tiles", title: "পরিচালনার সব সরঞ্জাম", tiles: [["coin", "আয়-ব্যয় লেখা", "তারিখ, খাত, ক্লাব বা গ্রাম"], ["lamp", "পূজার প্রণামী", "প্রতি পূজার আলাদা তালিকা"], ["cal", "চাঁদা ও বকেয়া", "জমা, ফেরত, পুরো ইতিহাস"], ["doc", "নোটিশ ও রশিদ", "ক্লাবের প্যাডে এক ক্লিকে"], ["tv", "টিভিতে প্রেজেন্টেশন", "সভায় হিসাব দেখানো"], ["down", "হিসাবের PDF", "ক্লাব, গ্রাম বা দুটোই"], ["users", "রোল ও অনুমতি", "কে কী করবেন ঠিক করা"], ["shield", "কার্যক্রমের ইতিহাস", "কে কখন কী বদলালেন"]], note: "বলুন: আয়-ব্যয় লেখা থেকে নোটিশ, রশিদ, প্রেজেন্টেশন পর্যন্ত সব এক জায়গায়। (সংখ্যাগুলো এখানে দেখানো হচ্ছে না)" });
      W({ k: "feature", icon: "shield", title: "নিরাপদ ও দায়বদ্ধ", points: ["কে কী করতে পারবেন, ঠিক করা থাকে", "কে কখন কী বদলেছেন, সব লেখা থাকে", "হিসাবের কোনো রেকর্ড চুপিচুপি মোছা যায় না"], note: "বলুন: প্রতিটি পরিবর্তন কে কখন করেছেন, তা স্থায়ীভাবে লেখা থাকে। তাই হিসাব নিয়ে সন্দেহের সুযোগ নেই।" });

      divider("কে কী দেখতে পারেন", "এক নজরে", "#0f86a8", "বলুন: এখন পরিষ্কার করে বলি, কে কোন অংশ দেখতে পারেন।");
      W({ k: "access", title: "কে কী দেখতে পারেন", note: "বলুন: সবুজ টিক মানে দেখা যায়। যে কেউ লগইন ছাড়াই খবর, উৎসব আর পঞ্জিকা দেখতে পারেন। গ্রামবাসীরা পূজার হিসাব, আর ক্লাব সদস্যরা আয়-ব্যয়ও দেখেন।" });
      [["যে কেউ, যেকোনো সময়", "লগইন লাগে না", "#0f86a8", ["হোমপেজ, সংবাদ ও ছবি", "উৎসব ও পূজা-পার্বণের তালিকা", "দিনক্ষণ পঞ্জিকা ও আজকের বাংলা তারিখ", "প্রতিদিন সকালে পঞ্জিকার নোটিফিকেশন"], "বলুন: এগুলো দেখতে কোনো অ্যাকাউন্ট লাগে না। শুধু rbcweb.site খুললেই হবে।"],
        ["গ্রামবাসী", "নিবন্ধনের পর", "#13955f", ["সবার জন্য যা আছে, তার সবই", "পূজার প্রণামীর তালিকা", "প্রতিটি পূজার আয়-ব্যয়", "নিজেই খবর ও উৎসব যোগ করা"], "বলুন: গ্রামবাসী হিসেবে যুক্ত হলে পূজার সব হিসাব দেখতে পাবেন, নিজে খবরও দিতে পারবেন।"],
        ["ক্লাব সদস্য", "নিবন্ধনের পর", "#3d4bd6", ["গ্রামবাসীর সব সুবিধা", "ক্লাবের আয় ও ব্যয়ের বিবরণ", "নিজের মাসিক চাঁদা ও বকেয়া", "ক্লাবের ঘোষণা ও নোটিশ"], "বলুন: ক্লাব সদস্যরা ক্লাবের প্রতিটি আয়-ব্যয় আর নিজের চাঁদার হিসাব দেখতে পান।"]
      ].forEach(function (p) { W({ k: "persona", title: p[0], sub: p[1], acc: p[2], items: p[3], note: p[4] }); });

      divider("যুক্ত হোন", "চার ধাপে", "#e0751a", "বলুন: যুক্ত হওয়া খুব সহজ।");
      W({ k: "shot", img: "/present/shots/signup.jpg", url: "rbcweb.site/signup", title: "রেজিস্ট্রেশন খুব সহজ", who: "সবার জন্য", points: ["নাম, ই-মেইল দিয়ে অ্যাকাউন্ট খুলুন", "এক মিনিটেরও কম সময় লাগে", "এরপর পরিচালক সদস্যপদ চালু করবেন"], note: "বলুন: রেজিস্ট্রেশনের পাতা এরকম। পূরণ করে জমা দিলেই অ্যাকাউন্ট তৈরি।" });
      W({ k: "steps", title: "কীভাবে যুক্ত হবেন", steps: [["rbcweb.site খুলুন", "ফোন বা কম্পিউটারের যেকোনো ব্রাউজারে"], ["রেজিস্ট্রেশন করুন", "উপরের “রেজিস্ট্রেশন” বোতাম থেকে"], ["পরিচালককে জানান", "আপনাকে গ্রামবাসী বা সদস্য হিসেবে যুক্ত করবেন"], ["ফোনে রেখে দিন", "পঞ্জিকা অ্যাপের মতো ইনস্টল করুন"]], note: "বলুন: সাইট খুলে রেজিস্ট্রেশন করুন, তারপর আমাদের জানান, আমরা আপনার অ্যাকাউন্ট চালু করে দেব।" });
    }

    var finYears = years.filter(function (y) { return hasFin(yearFin(data, y, cat)); });
    var wantPujas = types.filter(function (t) { return pujaKeys.indexOf(t.key) >= 0; });
    var anyFinance = ["summary", "income", "expense", "monthly", "category"].some(can);
    var missing = [];
    if ((deck === "finance" || deck === "full") && anyFinance) {
      var noFin = years.filter(function (y) { return !hasFin(yearFin(data, y, cat)); });
      if (noFin.length) missing.push({ what: "আয়-ব্যয়", years: noFin });
      finYears.forEach(function (y, yi) { divider(bn(y) + " সালের আয়-ব্যয়", CAT[cat], YEAR_COLORS[yi % YEAR_COLORS.length], "বলুন: এখন " + bn(y) + " সালের হিসাব।"); financeYear(y, false); });
      if (finYears.length >= 2 && can("compare")) { divider("বছরে বছরে তুলনা", yLabel, THEME.cmp); compareAll(); }
    }
    if (deck === "compare") {
      if (finYears.length >= 2) { divider("বছরে বছরে তুলনা", yLabel, THEME.cmp); compareAll(); }
      else add({ k: "empty", title: "বছরে বছরে তুলনা", text: "তুলনার জন্য অন্তত দুটি বছরের হিসাব বাছাই করুন।", note: "" });
    }
    if (deck === "puja" || deck === "full") wantPujas.forEach(function (t, ti) { pujaSection(t, ti); });
    if (deck === "puja" && !S.some(function (s) { return s.k === "puja" || s.k === "pronami1"; })) add({ k: "empty", title: "পূজার হিসাব", text: "নির্বাচিত বছরে নির্বাচিত পূজার কোনো হিসাব যোগ করা হয়নি।", note: "বলুন: এ সময়ের পূজার হিসাব এখনো তোলা হয়নি।" });
    if ((deck === "finance" || deck === "full") && can("dues") && data.dues && data.dues.count) {
      divider("বকেয়া", "এখনো যা ফেরত আসেনি", THEME.dues);
      add({ k: "dues", title: "বকেয়ার অবস্থা", d: data.dues, note: "বলুন: মোট " + bn(data.dues.count) + "টি বকেয়া হিসাবের মধ্যে " + bn(data.dues.open) + "টিতে এখনো টাকা বাকি, মোট " + money(data.dues.remaining) + "। সবার সহযোগিতা চাই।" });
    }
    if ((deck === "website" || deck === "full") && can("website")) website();

    if (missing.length) {
      section = "যা এখনো যোগ হয়নি"; accent = "#7d7892";
      add({ k: "missing", title: "যে বছরগুলোর হিসাব এখনো যোগ হয়নি", list: missing, note: "বলুন: বাছাই করা কিছু বছরের হিসাব এখনো ওয়েবসাইটে তোলা হয়নি: " + missing.map(function (m) { return m.what + " (" + m.years.map(bn).join(", ") + ")"; }).join("; ") + "। এগুলো যোগ হলে পরের সভায় দেখানো হবে।" });
    }
    if (S.length <= 2) add({ k: "empty", title: TITLE, text: "নির্বাচিত সময়ে দেখানোর মতো কোনো হিসাব নেই। অন্য বছর বা অংশ বাছাই করুন।", note: "" });
    section = "সমাপ্তি"; theme = "end"; accent = THEME.end;
    var lastF = finYears.length ? yearFin(data, finYears[finYears.length - 1], cat) : null;
    add({ k: "end", title: "ধন্যবাদ", org: org,
      cta: deck === "website" || deck === "full" ? "rbcweb.site" : "",
      facts: deck === "website" ? [["পঞ্জিকা", "rbcweb.site/panjika"], ["আজকের তারিখ", "rbcweb.site/ajker-bangla-tarikh"]] : lastF && deck !== "puja" ? [[bn(lastF.y) + " সালে আয়", money(lastF.income)], ["ব্যয়", money(lastF.expense)], [lastF.balance >= 0 ? "উদ্বৃত্ত" : "ঘাটতি", money(Math.abs(lastF.balance))]] : [["পূর্ণ হিসাব দেখতে", "rbcweb.site"]],
      note: "বলুন: সবাইকে ধন্যবাদ। কারো কোনো প্রশ্ন থাকলে এখন করতে পারেন। পুরো হিসাব যে কেউ rbcweb.site-এ দেখতে পারেন।" });
    if (agenda.length < 2) S.splice(S.indexOf(agendaSlide), 1);
    return { v: 2, org: org, deck: deck, years: years, cat: cat, catLabel: showCat ? CAT[cat] : "", made: new Date().toISOString(), asOf: data.generatedAt || new Date().toISOString(), slides: S };
  }

  function browserFrame(url, inner) {
    return '<div class="bw"><div class="bw-bar"><i></i><i></i><i></i><span>' + icon("lock", "ic bl2") + esc(url) + '</span></div><div class="bw-in">' + inner + "</div></div>";
  }
  // সদস্যদের পাতার নমুনা (আসল নাম/টাকা নয়)
  function mockUi(v) {
    var bar = function (w, c) { return '<i class="mb" style="width:' + w + "%" + (c ? ";background:" + c : "") + '"></i>'; };
    var head = function (t) { return '<div class="mk-h"><b>' + esc(t) + "</b>" + bar(18) + "</div>"; };
    var kp = function (t, c) { return '<div class="mk-k"><span>' + esc(t) + '</span><b style="color:' + c + '">৳ ••,•••</b></div>'; };
    var rows = function (n, chips) { var o = ""; for (var i = 0; i < n; i++) { var c = chips[i % chips.length]; o += '<div class="mk-r"><span class="av" style="background:' + PAL[i % PAL.length] + '"></span>' + bar(30 + ((i * 17) % 30)) + '<em style="background:' + c[1] + ";color:" + c[2] + '">' + c[0] + "</em></div>"; } return o; };
    if (v === "pronami") return '<div class="mk">' + head("দুর্গা পূজা · প্রণামী") + '<div class="mk-ks">' + kp("মোট ধার্য", "#3d4bd6") + kp("আদায়", "#13955f") + kp("বাকি", "#e4573d") + "</div>" + rows(6, [["✓ পরিশোধিত", "#e2f5eb", "#0b7a4f"], ["আংশিক", "#fff0c7", "#8a5a00"], ["বাকি", "#fde8e3", "#c43b23"]]) + "</div>";
    if (v === "puja") return '<div class="mk">' + head("দুর্গাপূজা · আয়-ব্যয়") + '<div class="mk-ks">' + kp("আয়", "#3d4bd6") + kp("ব্যয়", "#e4573d") + kp("উদ্বৃত্ত", "#13955f") + '</div><div class="mk-bars">' + ["প্রতিমা", "ডেকোরেশন", "প্রসাদ", "ব্রাহ্মণ দক্ষিণা", "বক্স ও লাইট"].map(function (t, i) { return '<div class="mk-hb"><span>' + t + "</span>" + bar(90 - i * 16, PAL[(i + 3) % PAL.length]) + "</div>"; }).join("") + "</div></div>";
    if (v === "finance") return '<div class="mk">' + head("আয়-ব্যয়ের বিবরণ") + '<div class="mk-ks">' + kp("মোট আয়", "#3d4bd6") + kp("মোট ব্যয়", "#e4573d") + kp("উদ্বৃত্ত", "#13955f") + '</div><div class="mk-cols">' + [40, 62, 48, 75, 58, 82, 66, 90, 54, 70].map(function (h2, i) { return '<i style="height:' + h2 + "%;background:" + (i % 2 ? "#e4573d" : "#3d4bd6") + '"></i>'; }).join("") + "</div>" + rows(3, [["ক্লাব", "#eef0ff", "#3d4bd6"], ["গ্রাম", "#e2f5eb", "#0b7a4f"]]) + "</div>";
    if (v === "cada") return '<div class="mk">' + head("আমার মাসিক চাঁদা") + '<div class="mk-months">' + MONTHS.map(function (m, i) { return '<span class="' + (i < 8 ? "paid" : "due") + '">' + m + "</span>"; }).join("") + '</div><div class="mk-ks">' + kp("দেওয়া হয়েছে", "#13955f") + kp("বাকি", "#e4573d") + "</div></div>";
    return '<div class="mk">' + head("নতুন সংবাদ") + '<div class="mk-f"><span>শিরোনাম</span>' + bar(100) + '</div><div class="mk-img">' + icon("news", "ic") + '</div><div class="mk-f"><span>বিস্তারিত</span>' + bar(100) + bar(85) + bar(60) + '</div><div class="mk-btn">প্রকাশ করুন</div></div>';
  }

  // ---------- আঁকা ----------
  function dateBn(d) { return bn(d.getDate()) + " " + MONTHS_F[d.getMonth()] + " " + bn(d.getFullYear()); }
  // ক্লাবের লোগো (অফলাইন ফাইলে ছবি না পেলে লুকিয়ে যায়, নকশাটা থাকে)
  var LOGO_URL = (typeof window !== "undefined" && window.RBC_LOGO) || "Logo.webp";
  function seal() { return '<div class="seal">' + alpana("seal-a") + '<span><img src="' + LOGO_URL + '" alt="রূপসী বাংলা ক্লাবের লোগো" onerror="this.parentNode.style.visibility=\'hidden\'"></span></div>'; }
  function renderSlide(s, deck, idx) {
    var h = "", org = (deck && deck.org) || "", N = deck && deck.slides ? deck.slides.length : 0, acc = s.acc || THEME[s.th] || THEME.year;
    var asOf = deck && deck.asOf ? dateBn(new Date(deck.asOf)) : "";
    var wrap = function (cls, inner) { return '<div class="slide ' + cls + '" style="--a:' + acc + ";--t:" + rgba(acc, 0.1) + ";--t2:" + rgba(acc, 0.18) + ";--t3:" + rgba(acc, 0.55) + ";--bg:" + tint(acc, 0.12) + ";--b1:" + rgba(acc, 0.34) + ";--b2:" + rgba(partner(acc), 0.3) + ";--bd:" + rgba(acc, 0.17) + ";--tk:" + rgba(acc, 0.1) + '">' + (cls.indexOf("dk") < 0 ? alpana("corner") : "") + inner + "</div>"; };
    switch (s.k) {
      case "cover":
        return wrap("k-cover dk", alpana("motif m1") + alpana("motif m2") + '<div class="cover">' + seal() + '<div class="c-org an">' + esc(s.org) + '</div><h1 class="an">' + esc(s.title) + "</h1>" +
          (s.years && s.years.length ? '<div class="c-years an">' + (s.years.length > 6 ? "<span>" + bn(s.years[0]) + " থেকে " + bn(s.years[s.years.length - 1]) + "</span>" : s.years.map(function (y) { return "<span>" + bn(y) + "</span>"; }).join("")) + "</div>" : "") +
          (s.sub ? '<div class="c-sub an">' + esc(s.sub) + "</div>" : "") + '<div class="c-meta an">' + (s.by ? "উপস্থাপনায় " + esc(s.by) + " &nbsp;·&nbsp; " : "") + (s.meta ? esc(s.meta) : esc(dateBn(new Date()))) + "</div></div>");
      case "divider":
        return wrap("k-div dk", alpana("motif m3") + '<div class="div"><div class="d-num an">' + esc(s.num) + '</div><div class="d-t"><div class="d-bar an"></div><h1 class="an">' + esc(s.title) + '</h1><div class="d-sub an">' + esc(s.sub || "") + "</div></div></div>");
      case "end":
        return wrap("k-end dk", alpana("motif m1") + '<div class="cover">' + seal() + '<h1 class="an">ধন্যবাদ</h1><div class="c-org an">' + esc(s.org) + "</div>" + (s.cta ? '<div class="cta an" style="animation-delay:.45s"><span>যেকোনো সময়, যেকোনো জায়গা থেকে দেখে নিন</span><b>' + esc(s.cta) + "</b></div>" : "") + '<div class="facts">' +
          s.facts.map(function (f, i) { return '<div class="fact an" style="animation-delay:' + (0.4 + i * 0.15) + 's"><span>' + esc(f[0]) + "</span><b>" + esc(f[1]) + "</b></div>"; }).join("") + '</div><div class="c-meta an" style="animation-delay:1s">প্রশ্ন থাকলে এখন করুন &nbsp;·&nbsp; সব হিসাব: rbcweb.site</div></div>');
      case "motto":
        return wrap("k-motto dk", alpana("motif m1") + alpana("motif m2") + '<div class="cover">' + seal() + '<div class="mt">' + s.lines.map(function (t, i) { return '<div class="mt-l an" style="animation-delay:' + (0.5 + i * 0.7) + 's">' + esc(t) + "</div>"; }).join("") + '</div><div class="mt-bar an" style="animation-delay:2s"></div><div class="mt-t an" style="animation-delay:2.4s">' + esc(s.thanks) + '</div><div class="c-org an" style="animation-delay:2.9s">' + esc(s.org) + "</div></div>");
      case "agenda":
        h = '<ol class="agenda">' + s.items.map(function (t, i) { return '<li class="an" style="animation-delay:' + (0.1 + i * 0.1) + "s;--c:" + (t.c || THEME.year) + '"><span>' + (i < 9 ? "০" : "") + bn(i + 1) + "</span>" + esc(t.t) + "</li>"; }).join("") + "</ol>"; break;
      case "summary":
        var f = s.f;
        h = '<div class="kpis">' + kpi("মোট আয়", f.income, "m", "in", s.prev ? s.d.i : undefined, true, bn(f.nIn) + "টি আয়ের হিসাব", 0, s.py) + kpi("মোট ব্যয়", f.expense, "m", "ex", s.prev ? s.d.e : undefined, false, bn(f.nEx) + "টি খরচের হিসাব", 1, s.py) +
          kpi(f.balance >= 0 ? "উদ্বৃত্ত" : "ঘাটতি", Math.abs(f.balance), "m", f.balance >= 0 ? "ok" : "bad", s.prev ? s.d.b : undefined, true, "আয় থেকে ব্যয় বাদে", 2, s.py) +
          kpi("ব্যাংকে জমা", f.bank, "m", "bank", undefined, null, "খরচ নয়, সঞ্চয়", 3) + '</div><div class="row2"><div class="avg an" style="animation-delay:.6s"><div class="avg-h">প্রতি মাসে গড়ে</div><div class="avg-r"><span>আয়</span><b>' + money(f.income / 12) +
          '</b></div><div class="avg-r"><span>ব্যয়</span><b class="t-ex2">' + money(f.expense / 12) + "</b></div></div>" + insights(s.ins) + "</div>"; break;
      case "split":
        var it = top(s.items, 7), prevMap = {};
        (s.prev || []).forEach(function (x) { prevMap[x.k] = x.v; });
        var rows = it.map(function (x, i) { return { label: x.label, v: x.v, color: x.color || PAL[i % PAL.length] }; });
        h = '<div class="split"><div class="sp-l an">' + donut(it, 440, [short(s.total), s.kind === "income" ? "মোট আয়" : "মোট ব্যয়"]) + '<div class="sp-n">' + bn(s.y) + " · " + bn(s.count || 0) + "টি হিসাব</div></div>" +
          '<div class="sp-r">' + hbars(rows, s.total) + (s.prev ? '<div class="sp-f an" style="animation-delay:1.1s"><span>' + (s.py ? bn(s.py) + " সালের তুলনায়" : "আগের বছরের তুলনায়") + '</span>' + it.slice(0, 3).filter(function (x) { return x.k !== "_rest"; }).map(function (x) { return "<em>" + esc(x.label) + " " + deltaHtml(delta(x.v, prevMap[x.k] || 0), s.kind === "income") + "</em>"; }).join("") + "</div>" : "") + "</div></div>"; break;
      case "monthly":
        var mm = s.f.months;
        h = '<div class="mon"><div class="mon-c">' + columns(mm.map(function (m) { return { label: MONTHS[m.m - 1], hi: m.m === s.bestI.m, vals: { inc: m.inc, ex: m.ex } }; }), [{ k: "inc", color: C_IN }, { k: "ex", color: C_EX }], 1280, 640, {}) + keys([["আয়", C_IN], ["ব্যয়", C_EX]]) + "</div>" +
          '<div class="mon-s"><div class="ms an" style="animation-delay:.5s"><span>সবচেয়ে বেশি আয়</span><b>' + MONTHS_F[s.bestI.m - 1] + "</b><i>" + money(s.bestI.inc) + '</i></div><div class="ms an" style="animation-delay:.7s"><span>সবচেয়ে বেশি খরচ</span><b>' + MONTHS_F[s.bestE.m - 1] + "</b><i>" + money(s.bestE.ex) + '</i></div><div class="ms an" style="animation-delay:.9s"><span>গড় মাসিক আয়</span><b>' + money(s.f.income / 12) + "</b></div></div></div>"; break;
      case "quarters":
        var QN = ["জানু – মার্চ", "এপ্রিল – জুন", "জুলাই – সেপ্টে", "অক্টো – ডিসে"], qmax = 1;
        s.q.forEach(function (x) { qmax = Math.max(qmax, x.inc, x.ex); });
        h = '<div class="qs">' + s.q.map(function (x, i) { var bal = x.inc - x.ex; return '<div class="qc an' + (i === s.best ? " best" : "") + '" style="animation-delay:' + (0.15 + i * 0.15) + 's"><div class="qn">' + bn(i + 1) + "য় ভাগ</div><div class=\"qm\">" + QN[i] + '</div><div class="qb"><i class="col2" style="height:' + (x.inc / qmax) * 100 + "%;background:" + C_IN + '"></i><i class="col2" style="height:' + (x.ex / qmax) * 100 + "%;background:" + C_EX + '"></i></div><div class="qr"><span>আয়</span><b class="t-in2">' + money(x.inc) + '</b></div><div class="qr"><span>ব্যয়</span><b class="t-ex">' + money(x.ex) + '</b></div><div class="qbal ' + (bal >= 0 ? "ok" : "bad") + '">' + (bal >= 0 ? "উদ্বৃত্ত " : "ঘাটতি ") + money(Math.abs(bal)) + "</div>" + (i === s.best ? '<div class="qtag">সবচেয়ে ভালো সময়</div>' : "") + "</div>"; }).join("") + "</div>"; break;
      case "savings":
        var cum = 0, pts = s.fs.map(function (f) { cum += f.balance; return cum; }), cmax = Math.max.apply(null, pts.map(Math.abs).concat([1]));
        var W2 = 1500, H2 = 160, line = pts.map(function (v, i) { return (40 + (i * (W2 - 80)) / Math.max(1, pts.length - 1)).toFixed(1) + "," + (H2 - 20 - ((v + cmax) / (2 * cmax)) * (H2 - 40)).toFixed(1); }).join(" ");
        h = '<div class="sv">' + columns(s.fs.map(function (f) { return { label: bn(f.y), vals: { bal: Math.max(0, f.balance), bank: f.bank } }; }), [{ k: "bal", color: C_OK }, { k: "bank", color: C_BANK }], 1700, 470, { values: true }) + keys([["উদ্বৃত্ত", C_OK], ["ব্যাংকে জমা", C_BANK]]) +
          '<div class="cumu an" style="animation-delay:.9s"><span>সব বছর মিলিয়ে মোট উদ্বৃত্ত</span><b>' + num(cum) + '</b><svg viewBox="0 0 ' + W2 + " " + H2 + '" class="spark"><polyline points="' + line + '" fill="none" stroke="' + C_OK + '" stroke-width="6" stroke-linecap="round" stroke-linejoin="round"/></svg></div></div>'; break;
      case "pujaYears":
        var cm = {}; (s.camps || []).forEach(function (c) { cm[c.year] = c; });
        h = '<table class="tbl"><thead><tr><th>বছর</th><th class="r">আয়</th><th class="r">খরচ</th><th class="r">উদ্বৃত্ত</th><th class="r">প্রণামী আদায়</th><th>সবচেয়ে বড় খরচ</th></tr></thead><tbody>' +
          s.list.map(function (r, i) { var c = cm[r.year]; return '<tr class="an" style="animation-delay:' + (0.15 + i * 0.08) + 's"><td><b>' + bn(r.year) + '</b></td><td class="r">' + money(r.income) + '</td><td class="r">' + money(r.expense) + '</td><td class="r ' + (r.balance >= 0 ? "t-ok" : "t-ex") + '">' + money(r.balance) + '</td><td class="r">' + (c ? bn(pct(c.paid, c.fixed)) + "%" : "—") + "</td><td>" + esc(r.ex[0] ? r.ex[0].label : "—") + "</td></tr>"; }).join("") +
          '<tr class="tot"><td>মোট</td><td class="r">' + money(sum(s.list, function (r) { return r.income; })) + '</td><td class="r">' + money(sum(s.list, function (r) { return r.expense; })) + '</td><td class="r">' + money(sum(s.list, function (r) { return r.balance; })) + "</td><td></td><td></td></tr></tbody></table>"; break;
      case "missing":
        h = '<div class="miss">' + s.list.map(function (m, i) { return '<div class="ms2 an" style="animation-delay:' + (0.15 + i * 0.15) + 's"><b>' + esc(m.what) + '</b><div class="myrs">' + m.years.map(function (y) { return "<span>" + bn(y) + "</span>"; }).join("") + "</div></div>"; }).join("") +
          '<p class="mtext an" style="animation-delay:.8s">এই বছরগুলোর হিসাব ওয়েবসাইটে যোগ হলে পরের প্রেজেন্টেশনে নিজে থেকেই দেখা যাবে।</p></div>'; break;
      case "cats":
        var side = function (name, ic, x, tone, i) {
          var mx = Math.max(x.income, x.expense, 1);
          return '<div class="cat an ' + tone + '" style="animation-delay:' + (0.15 + i * 0.2) + 's"><h2>' + icon(ic, "ic ci") + name + '</h2><div class="cb"><span>আয়</span><div class="hb-t"><i class="grow" style="width:' + (x.income / mx) * 100 + "%;background:" + C_IN + '"></i></div><b>' + money(x.income) + '</b></div><div class="cb"><span>ব্যয়</span><div class="hb-t"><i class="grow" style="width:' + (x.expense / mx) * 100 + "%;background:" + C_EX + '"></i></div><b>' + money(x.expense) + '</b></div><div class="cbal ' + (x.balance >= 0 ? "ok" : "bad") + '"><span>' + (x.balance >= 0 ? "উদ্বৃত্ত" : "ঘাটতি") + "</span><b>" + num(Math.abs(x.balance)) + "</b></div>" + (x.inTypes[0] ? '<div class="cnote">প্রধান আয় ' + esc(x.inTypes[0].label) + " &nbsp;·&nbsp; প্রধান খরচ " + esc(x.exTypes[0] ? x.exTypes[0].label : "—") + "</div>" : "") + "</div>";
        };
        h = '<div class="cats">' + side("ক্লাব", "club", s.c, "c1", 0) + side("গ্রাম", "home", s.v, "c2", 1) + "</div>"; break;
      case "trend":
        h = '<div class="mon"><div class="mon-c">' + columns(s.fs.map(function (f) { return { label: bn(f.y), vals: { inc: f.income, ex: f.expense, bal: Math.max(0, f.balance) } }; }), [{ k: "inc", color: C_IN }, { k: "ex", color: C_EX }, { k: "bal", color: C_OK }], 1180, 640, { values: true }) +
          keys([["আয়", C_IN], ["ব্যয়", C_EX], ["উদ্বৃত্ত", C_OK]]) + "</div>" + (s.ins.length ? '<div class="mon-s">' + insights(s.ins, "মূল কথা", 1.1) + "</div>" : "") + "</div>"; break;
      case "yearTable":
        var fsx = s.fs.length > 9 ? s.fs.slice(-9) : s.fs;
        h = '<table class="tbl"><thead><tr><th>বছর</th><th class="r">আয়</th><th class="r">ব্যয়</th><th class="r">উদ্বৃত্ত</th><th class="r">ব্যাংকে জমা</th><th class="r">আয়ের পরিবর্তন</th></tr></thead><tbody>' +
          fsx.map(function (f, i) { var pv = s.fs[s.fs.indexOf(f) - 1]; return '<tr class="an" style="animation-delay:' + (0.15 + i * 0.08) + 's"><td><b>' + bn(f.y) + '</b></td><td class="r">' + money(f.income) + '</td><td class="r">' + money(f.expense) + '</td><td class="r ' + (f.balance >= 0 ? "t-ok" : "t-ex") + '">' + money(f.balance) + '</td><td class="r">' + money(f.bank) + '</td><td class="r">' + (pv ? deltaHtml(delta(f.income, pv.income), true) : "—") + "</td></tr>"; }).join("") +
          '<tr class="tot"><td>মোট</td><td class="r">' + money(sum(s.fs, function (f) { return f.income; })) + '</td><td class="r">' + money(sum(s.fs, function (f) { return f.expense; })) + '</td><td class="r">' + money(sum(s.fs, function (f) { return f.balance; })) + '</td><td class="r">' + money(sum(s.fs, function (f) { return f.bank; })) + "</td><td></td></tr></tbody></table>" +
          (s.fs.length > 9 ? '<div class="tnote">শেষ ৯টি বছর দেখানো হলো; মোট সারিতে সব বছর।</div>' : ""); break;
      case "cmpTable":
        var ys = s.fs.map(function (f) { return f.y; });
        var cell = function (vals, good) { var d = delta(vals[vals.length - 1], vals[0]); return '<td class="r">' + (deltaHtml(d, good) || "—") + "</td>"; };
        var row = function (r, i) { return '<tr class="an" style="animation-delay:' + (0.1 + i * 0.05) + 's"><td>' + esc(r.label) + "</td>" + r.vals.map(function (v) { return '<td class="r">' + (v ? money(v) : "—") + "</td>"; }).join("") + cell(r.vals, r.side === "i") + "</tr>"; };
        var tot = function (lbl, key, good) { var vals = s.fs.map(function (f) { return f[key]; }); return '<tr class="tot"><td>' + lbl + "</td>" + vals.map(function (v) { return '<td class="r">' + money(v) + "</td>"; }).join("") + cell(vals, good) + "</tr>"; };
        var inc = s.rows.filter(function (r) { return r.side === "i"; }).slice(0, 5), exr = s.rows.filter(function (r) { return r.side === "e"; }).slice(0, 5);
        h = '<table class="tbl' + (ys.length > 4 ? " dense" : "") + '"><thead><tr><th>খাত</th>' + ys.map(function (y) { return '<th class="r">' + bn(y) + "</th>"; }).join("") + '<th class="r">' + bn(ys[0]) + " → " + bn(ys[ys.length - 1]) + "</th></tr></thead><tbody>" +
          '<tr class="grp"><td colspan="' + (ys.length + 2) + '">আয়</td></tr>' + inc.map(row).join("") + tot("মোট আয়", "income", true) +
          '<tr class="grp"><td colspan="' + (ys.length + 2) + '">ব্যয়</td></tr>' + exr.map(row).join("") + tot("মোট ব্যয়", "expense", false) + "</tbody></table>"; break;
      case "puja":
        var p = s.p, ex = top(p.ex, 6);
        h = '<div class="pj"><div class="pj-l"><div class="kpis k3">' + kpi("আয়", p.income, "m", "in", s.prev ? s.d.i : undefined, true, null, 0, s.py) + kpi("ব্যয়", p.expense, "m", "ex", s.prev ? s.d.e : undefined, false, null, 1, s.py) +
          kpi(p.balance >= 0 ? "উদ্বৃত্ত" : "ঘাটতি", Math.abs(p.balance), "m", p.balance >= 0 ? "ok" : "bad", undefined, null, null, 2) + "</div>" +
          (p.inc.length ? '<div class="box an" style="animation-delay:.5s"><div class="box-h">আয়ের উৎস</div>' + hbars(p.inc.slice(0, 4).map(function (x) { return { label: x.label, v: x.v, color: C_IN }; }), p.income, { noTop: true }) + "</div>" : "") +
          '</div><div class="pj-r"><div class="box an" style="animation-delay:.3s"><div class="box-h">খরচ কোথায় হলো</div>' + hbars(ex.map(function (x, i) { return { label: x.label, v: x.v, color: x.color || PAL[(i + 3) % PAL.length] }; }), p.expense) + "</div>" + insights(s.ins, "মূল কথা", 1.3) + "</div></div>"; break;
      case "pronami1":
        var c = s.c, p2 = pct(c.paid, c.fixed);
        h = '<div class="pr"><div class="ring an">' + donut([{ v: c.paid, color: C_OK }, { v: Math.max(0, c.fixed - c.paid), color: "#f3d9d3" }], 420, [bn(p2) + "%", "আদায়"]) + '</div><div class="pr-r"><div class="kpis k3">' +
          kpi("মোট ধার্য", c.fixed, "m", "in", undefined, null, null, 0) + kpi("আদায় হয়েছে", c.paid, "m", "ok", undefined, null, null, 1) + kpi("এখনো বাকি", c.remaining, "m", "bad", undefined, null, null, 2) + '</div><div class="ppl an" style="animation-delay:.7s"><div><b>' + num(c.count, "n") + '</b><span>জনের কাছে ধার্য</span></div><div><b class="t-ok">' + num(c.cleared, "n") + '</b><span>জন পুরো দিয়েছেন</span></div><div><b class="t-ex">' + num(Math.max(0, c.count - c.cleared), "n") +
          "</b><span>জনের বাকি আছে</span></div></div>" + (c.status === "closed" ? '<div class="tag an">তালিকা বন্ধ · সংরক্ষিত</div>' : "") + "</div></div>"; break;
      case "pujaTrend":
        var ys2 = s.list.map(function (r) { return r.year; });
        h = '<div class="pt2"><div>' + columns(s.list.map(function (r) { return { label: bn(r.year), vals: { inc: r.income, ex: r.expense, bal: Math.max(0, r.balance) } }; }), [{ k: "inc", color: C_IN }, { k: "ex", color: C_EX }, { k: "bal", color: C_OK }], 820, 500, { values: true }) +
          keys([["আয়", C_IN], ["ব্যয়", C_EX], ["উদ্বৃত্ত", C_OK]]) + insights(s.ins, "মূল কথা", 1.2) + '</div><table class="tbl sm"><thead><tr><th>খরচের খাত</th>' + ys2.map(function (y) { return '<th class="r">' + bn(y) + "</th>"; }).join("") + "</tr></thead><tbody>" +
          s.rows.slice(0, 8).map(function (r, i) { return '<tr class="an" style="animation-delay:' + (0.2 + i * 0.06) + 's"><td>' + esc(r.label) + "</td>" + r.vals.map(function (v) { return '<td class="r">' + (v ? money(v) : "—") + "</td>"; }).join("") + "</tr>"; }).join("") +
          '<tr class="tot"><td>মোট খরচ</td>' + s.list.map(function (r) { return '<td class="r">' + money(r.expense) + "</td>"; }).join("") + "</tr></tbody></table></div>"; break;
      case "dues":
        var d = s.d, p3 = pct(d.paid, d.fixed);
        h = '<div class="pr"><div class="ring an">' + donut([{ v: d.paid, color: C_OK }, { v: Math.max(0, d.fixed - d.paid), color: "#f3d9d3" }], 420, [bn(p3) + "%", "ফেরত এসেছে"]) + '</div><div class="pr-r"><div class="kpis k3">' +
          kpi("মোট দেওয়া", d.fixed, "m", "in", undefined, null, null, 0) + kpi("ফেরত এসেছে", d.paid, "m", "ok", undefined, null, null, 1) + kpi("এখনো বাকি", d.remaining, "m", "bad", undefined, null, null, 2) + '</div><div class="ppl an" style="animation-delay:.7s"><div><b>' + num(d.count, "n") + '</b><span>টি বকেয়া হিসাব</span></div><div><b class="t-ex">' + num(d.open, "n") + "</b><span>টিতে টাকা বাকি</span></div></div></div></div>"; break;
      case "siteStats":
        var st = s.s || {};
        h = '<div class="kpis">' + kpi("নিবন্ধিত সদস্য", st.users || 0, "n", "in", undefined, null, "জন", 0) + kpi("সংবাদ", st.news || 0, "n", "", undefined, null, "টি", 1) + kpi("উৎসব", st.events || 0, "n", "ex", undefined, null, "টি", 2) + kpi("গ্রামবাসীর তথ্য", st.villagers || 0, "n", "ok", undefined, null, "জন", 3) + '</div><div class="url-big an" style="animation-delay:.7s">rbcweb.site</div>'; break;
      case "feature":
        h = '<div class="feat"><div class="ficon an">' + icon(s.icon, "ic big") + '</div><ul>' + s.points.map(function (p, i) { return '<li class="an" style="animation-delay:' + (0.35 + i * 0.3) + 's">' + esc(p) + "</li>"; }).join("") + "</ul></div>"; break;
      case "shot":
        h = '<div class="show"><div class="sw-t"><div class="who an">' + icon(/সবার/.test(s.who) ? "users" : "lock", "ic wi") + esc(s.who) + '</div><ul class="pts">' + s.points.map(function (p, i) { return '<li class="an" style="animation-delay:' + (0.5 + i * 0.35) + 's">' + icon("check", "ic ck") + esc(p) + "</li>"; }).join("") + '</ul>' + (s.sample ? '<div class="mnote an" style="animation-delay:1.8s">নমুনা তথ্য দিয়ে দেখানো · আসল নাম বা টাকা নয়</div>' : "") + '</div><div class="sw-d an" style="animation-delay:.15s">' + browserFrame(s.url, '<img src="' + esc(s.img) + '" alt="">') + "</div></div>"; break;
      case "shot2":
        h = '<div class="show"><div class="sw-t"><div class="who an">' + icon("users", "ic wi") + esc(s.who) + '</div><ul class="pts">' + s.points.map(function (p, i) { return '<li class="an" style="animation-delay:' + (0.5 + i * 0.35) + 's">' + icon("check", "ic ck") + esc(p) + "</li>"; }).join("") + '</ul>' + (s.sample ? '<div class="mnote an" style="animation-delay:1.8s">নমুনা তথ্য দিয়ে দেখানো · আসল নাম বা টাকা নয়</div>' : "") + '</div><div class="sw-d duo an" style="animation-delay:.15s">' + browserFrame(s.url, '<img src="' + esc(s.img) + '" alt="">') + '<div class="phone an" style="animation-delay:.6s"><img src="' + esc(s.img2) + '" alt=""></div></div></div>'; break;
      case "mock":
        h = '<div class="show"><div class="sw-t"><div class="who an">' + icon("lock", "ic wi") + esc(s.who) + '</div><ul class="pts">' + s.points.map(function (p, i) { return '<li class="an" style="animation-delay:' + (0.5 + i * 0.35) + 's">' + icon("check", "ic ck") + esc(p) + "</li>"; }).join("") + '</ul><div class="mnote an" style="animation-delay:1.6s">নমুনা ছবি · আসল নাম ও টাকা দেখানো হয়নি</div></div><div class="sw-d an" style="animation-delay:.15s">' + browserFrame("rbcweb.site/" + ({ pronami: "pujacada", puja: "pujacalculation", finance: "earn-view", cada: "dashboard", post: "dashboard/content" }[s.v] || ""), mockUi(s.v)) + "</div></div>"; break;
      case "tiles":
        h = '<div class="tiles">' + s.tiles.map(function (t, i) { return '<div class="tile an" style="animation-delay:' + (0.1 + i * 0.08) + "s;--c:" + PAL[i % PAL.length] + '"><span class="ti">' + icon(t[0], "ic") + "</span><b>" + esc(t[1]) + "</b><em>" + esc(t[2]) + "</em></div>"; }).join("") + "</div>"; break;
      case "access":
        var COLS = [["যে কেউ", "#0f86a8"], ["গ্রামবাসী", "#13955f"], ["ক্লাব সদস্য", "#3d4bd6"], ["পরিচালক", "#d6336c"]];
        var ROWS = [["সংবাদ, ছবি ও উৎসব", 0], ["দিনক্ষণ পঞ্জিকা ও বাংলা তারিখ", 0], ["প্রতিদিনের পঞ্জিকা নোটিফিকেশন", 0], ["পূজার প্রণামীর তালিকা", 1], ["পূজার আয়-ব্যয়", 1], ["নিজে খবর ও উৎসব যোগ", 1], ["ক্লাবের আয়-ব্যয়ের বিবরণ", 2], ["নিজের মাসিক চাঁদা ও বকেয়া", 2], ["হিসাব লেখা, নোটিশ, রশিদ, প্রেজেন্টেশন", 3]];
        h = '<table class="acc"><thead><tr><th></th>' + COLS.map(function (c) { return '<th style="background:' + c[1] + '">' + c[0] + "</th>"; }).join("") + "</tr></thead><tbody>" +
          ROWS.map(function (r, i) { return '<tr class="an" style="animation-delay:' + (0.15 + i * 0.07) + 's"><td>' + esc(r[0]) + "</td>" + COLS.map(function (c, ci) { return "<td>" + (ci >= r[1] ? '<span class="yes" style="background:' + c[1] + '">' + icon("check", "ic") + "</span>" : '<span class="no">—</span>') + "</td>"; }).join("") + "</tr>"; }).join("") + "</tbody></table>"; break;
      case "persona":
        h = '<div class="persona"><div class="pc an"><span class="pi">' + icon(/সদস্য/.test(s.title) ? "club" : /গ্রাম/.test(s.title) ? "home" : "users", "ic") + "</span><b>" + esc(s.title) + "</b><em>" + esc(s.sub) + '</em></div><ul class="pl">' + s.items.map(function (t, i) { return '<li class="an" style="animation-delay:' + (0.35 + i * 0.25) + 's"><span>' + bn(i + 1) + "</span>" + esc(t) + "</li>"; }).join("") + "</ul></div>"; break;
      case "steps":
        h = '<div class="steps">' + s.steps.map(function (t, i) { return '<div class="stp an" style="animation-delay:' + (0.2 + i * 0.3) + "s;--c:" + PAL[i % PAL.length] + '"><span>' + bn(i + 1) + "</span><b>" + esc(t[0]) + "</b><em>" + esc(t[1]) + "</em></div>"; }).join("") + '</div><div class="url-big an" style="animation-delay:1.5s">rbcweb.site</div>'; break;
      case "bigq":
        h = '<div class="bq"><div class="bq-q an">' + esc(s.q) + '</div><div class="bq-a an" style="animation-delay:.6s">' + esc(s.a) + '</div><div class="bq-l">' + s.lines.map(function (t, i) { return '<span class="an" style="animation-delay:' + (1.3 + i * 0.35) + 's">' + esc(t) + "</span>"; }).join("") + "</div></div>"; break;
      case "vs":
        h = '<div class="vs"><div class="vs-h an"><span></span><b class="old">' + esc(s.left) + '</b><b class="new">' + esc(s.right) + "</b></div>" + s.rows.map(function (r, i) { return '<div class="vs-r an" style="animation-delay:' + (0.25 + i * 0.22) + 's"><span>' + esc(r[0]) + '</span><em class="old">' + esc(r[1]) + '</em><em class="new">' + icon("check", "ic") + esc(r[2]) + "</em></div>"; }).join("") + "</div>"; break;
      case "flow":
        h = '<div class="flow">' + s.steps.map(function (t, i) { return (i ? '<i class="fl-ar an" style="animation-delay:' + (0.3 + i * 0.4) + 's"></i>' : "") + '<div class="fl an" style="animation-delay:' + (0.15 + i * 0.4) + "s;--c:" + PAL[i % PAL.length] + '"><span class="fl-i">' + icon(t[0], "ic") + '</span><em>' + bn(i + 1) + "</em><b>" + esc(t[1]) + "</b><small>" + esc(t[2]) + "</small></div>"; }).join("") + "</div>"; break;
      case "phones":
        h = '<div class="show ph"><div class="sw-t"><div class="who an">' + icon(/গ্রাম|সবার|দিলেন/.test(s.who) ? "users" : "lock", "ic wi") + esc(s.who) + '</div><ul class="pts">' + s.points.map(function (p, i) { return '<li class="an" style="animation-delay:' + (0.5 + i * 0.35) + 's">' + icon("check", "ic ck") + esc(p) + "</li>"; }).join("") + '</ul><div class="mnote an" style="animation-delay:1.8s">নমুনা তথ্য দিয়ে দেখানো · আসল নাম বা টাকা নয়</div></div><div class="phs n' + s.imgs.length + '">' + s.imgs.map(function (src, i) { return '<div class="phone2 an" style="animation-delay:' + (0.2 + i * 0.35) + 's"><div class="ph-f"><img src="' + esc(src) + '" alt=""></div></div>'; }).join("") + "</div></div>"; break;
      case "catchart":
        var ci = s.items.map(function (x, i) { return { label: x.label, v: x.v, color: PAL[i % PAL.length] }; });
        h = '<div class="split"><div class="sp-l an">' + donut(ci, 470, [short(s.total), "মোট খরচ"]) + '<div class="sp-n">নমুনা হিসাব</div></div><div class="sp-r">' + hbars(ci, s.total) + '<div class="sp-f an" style="animation-delay:1.2s"><span>সবচেয়ে বেশি খরচ</span><em><b>' + esc(ci[0].label) + "</b> · মোট খরচের " + bn(pct(ci[0].v, s.total)) + "%</em></div></div></div>"; break;
      case "roles":
        h = '<div class="roles">' + s.roles.map(function (r, i) { return '<div class="role an" style="animation-delay:' + (0.15 + i * 0.25) + "s;--c:" + r[2] + '"><span class="ro-i">' + icon(r[3], "ic") + "</span><b>" + esc(r[0]) + "</b><em>" + esc(r[1]) + "</em></div>"; }).join("") + "</div>"; break;
      case "promise":
        h = '<div class="prom">' + s.items.map(function (r, i) { return '<div class="pm an" style="animation-delay:' + (0.15 + i * 0.3) + "s;--c:" + r[2] + '"><b>' + esc(r[0]) + "</b><span>" + esc(r[1]) + "</span></div>"; }).join("") + "</div>"; break;
      case "faq":
        h = '<div class="faq">' + s.qa.map(function (r, i) { return '<div class="fq an" style="animation-delay:' + (0.15 + i * 0.3) + "s;--c:" + PAL[i % PAL.length] + '"><b><i>প্র</i>' + esc(r[0]) + "</b><span>" + esc(r[1]) + "</span></div>"; }).join("") + "</div>"; break;
      case "joint":
        h = '<div class="jt"><div class="jt-row">' + s.names.map(function (nm, i) { return '<div class="jt-p an" style="animation-delay:' + (0.15 + i * 0.25) + "s;--c:" + PAL[i % PAL.length] + '"><span class="jt-a">' + esc(nm.charAt(0) + (/[\u09BE-\u09CC\u09CD]/.test(nm.charAt(1)) ? nm.charAt(1) : "")) + "</span><b>" + esc(nm) + "</b><em>যৌথ হিসাবধারী</em></div>"; }).join("") + '</div><div class="jt-lk an" style="animation-delay:1.3s"><i></i><span>' + icon("lock", "ic") + '</span><i></i></div><div class="jt-c an" style="animation-delay:1.7s">' + icon("shield", "ic") + esc(s.caption) + "</div></div>"; break;
      case "empty":
        h = '<div class="emptyx">' + esc(s.text) + "</div>"; break;
    }
    var foot = [org, deck && deck.catLabel, asOf ? "হিসাব " + asOf + " পর্যন্ত" : ""].filter(Boolean).join(" · ");
    return wrap("k-" + s.k, '<header class="sh"><div class="sec">' + esc(s.sec || "") + '</div><h1>' + esc(s.title) + '</h1></header><div class="body"><div class="fit">' + h + '</div></div><footer class="sf"><span>' + esc(foot) + "</span><span>" + (idx != null ? bn(idx + 1) + " / " + bn(N) : "") + "</span></footer>");
  }

  var FONT_URL = "/panjika/fonts/Kalpurush.woff2";
  var CSS = [
    ".rbp{position:absolute;top:0;right:0;bottom:0;left:0;background:#121027;overflow:hidden;font-family:'RBPKalpurush','Kalpurush','Noto Sans Bengali',sans-serif;color:#1e1b3a;-webkit-user-select:none;user-select:none;-webkit-font-smoothing:antialiased}",
    ".rbp .cv{position:absolute;left:50%;top:50%;width:1920px;height:1080px}.rbp.pt .cv{width:1080px;height:1920px}",
    ".rbp .slide{position:absolute;top:0;right:0;bottom:0;left:0;background:#fbf8f1;transition:opacity .65s ease,transform .65s cubic-bezier(.2,.8,.2,1);overflow:hidden}",
    ".rbp .slide:after{content:'';position:absolute;left:0;top:0;bottom:0;width:16px;background:var(--a)}",
    ".rbp .slide.out{opacity:0;transform:scale(.97)}.rbp .slide.in{opacity:0;transform:translateY(30px)}",
    ".rbp .sh{position:absolute;left:110px;right:110px;top:54px}.rbp .sec{display:inline-block;font-size:26px;color:var(--a);border-bottom:3px solid var(--a);padding-bottom:4px;margin-bottom:12px}",
    ".rbp .sh h1{font-size:64px;line-height:1.12;color:#120f3d;font-weight:400}.rbp .sh h1:after{content:'';display:block;width:120px;height:6px;border-radius:6px;background:var(--a);margin-top:14px}",
    ".rbp .body{position:absolute;left:110px;right:110px;top:246px;bottom:100px;color:#1b1838}",
    ".rbp .sf{position:absolute;left:110px;right:110px;bottom:30px;display:flex;justify-content:space-between;font-size:24px;color:#8f8aa3;border-top:2px solid #ece6d8;padding-top:14px}",
    /* গাঢ় স্লাইড */
    ".rbp .dk{background:#17144a;background:radial-gradient(1200px 900px at 22% 18%,var(--a) 0%,#17144a 60%,#0d0b26 100%)}",
    ".rbp .dk:after{display:none}.rbp .dk{color:#fff}",
    ".rbp .motif{position:absolute;color:#f2c55c;opacity:.14}.rbp .m1{width:980px;height:980px;right:-300px;bottom:-360px;animation:spin 120s linear infinite}.rbp .m2{width:560px;height:560px;left:-220px;top:-220px;opacity:.08;animation:spin 160s linear infinite reverse}.rbp .m3{width:1200px;height:1200px;right:-420px;top:-60px;opacity:.12;animation:spin 140s linear infinite}",
    ".rbp .cover{position:absolute;top:0;right:0;bottom:0;left:0;display:flex;flex-direction:column;align-items:center;justify-content:center;text-align:center;padding:0 120px}",
    ".rbp .seal{position:relative;width:250px;height:250px;display:flex;align-items:center;justify-content:center;animation:pop 1s cubic-bezier(.2,1.4,.4,1) both}.rbp .seal-a{position:absolute;top:0;left:0;width:100%;height:100%;color:#f2c55c;animation:spin 30s linear infinite}",
    ".rbp .seal span{position:relative;z-index:1;width:168px;height:168px;border-radius:34px;background:#fff;padding:5px;display:block;overflow:hidden;box-shadow:0 0 0 4px #f2c55c,0 18px 50px rgba(0,0,0,.45)}.rbp .seal img{display:block;width:100%;height:100%;object-fit:cover;border-radius:29px}",
    ".rbp .c-org{font-size:48px;margin-top:30px;color:#ffe2a0;animation-delay:.2s}.rbp .cover h1{font-size:124px;line-height:1.08;font-weight:400;margin-top:16px;animation-delay:.35s}",
    ".rbp .c-years{display:flex;flex-wrap:wrap;gap:16px;justify-content:center;margin-top:30px;animation-delay:.55s}.rbp .c-years span{font-size:44px;padding:6px 30px;border-radius:999px;background:rgba(242,197,92,.16);border:2px solid rgba(242,197,92,.55);color:#ffe2a0}",
    ".rbp .c-sub{font-size:40px;margin-top:24px;color:#ece9ff;animation-delay:.7s}.rbp .c-meta{font-size:32px;margin-top:40px;color:#d4cffb;animation-delay:.85s}",
    ".rbp .div{position:absolute;top:0;right:0;bottom:0;left:0;display:flex;align-items:center;padding:0 150px;gap:70px}.rbp .d-num{font-size:320px;line-height:1;color:#f2c55c;flex:none}",
    ".rbp .d-bar{width:120px;height:8px;border-radius:8px;background:#f2c55c;margin-bottom:26px;animation-delay:.15s}",
    ".rbp .div h1{font-size:112px;line-height:1.1;font-weight:400;animation-delay:.25s;color:#fff}.rbp .d-sub{font-size:44px;color:#ece9ff;margin-top:16px;animation-delay:.4s}",
    ".rbp .facts{display:flex;flex-wrap:wrap;justify-content:center;gap:34px;margin-top:46px}.rbp .fact{background:rgba(255,255,255,.08);border:2px solid rgba(255,255,255,.16);border-radius:28px;padding:24px 44px;min-width:340px}",
    ".rbp .fact span{display:block;font-size:30px;color:#ece9ff}.rbp .fact b{display:block;font-size:56px;font-weight:400;color:#ffe2a0;margin-top:6px;white-space:nowrap}",
    ".rbp .k-end h1{font-size:150px;font-weight:400;margin-top:20px}.rbp .k-end .seal{width:190px;height:190px}.rbp .k-end .seal span{width:132px;height:132px;border-radius:28px}.rbp .k-end .seal img{border-radius:23px}",
    /* উপাদান */
    ".rbp .kpis{display:grid;grid-template-columns:repeat(4,1fr);gap:30px}.rbp .kpis.k3{grid-template-columns:repeat(3,1fr);gap:24px}",
    ".rbp .kpi{position:relative;background:#fff;border-radius:28px;padding:30px 32px 26px;box-shadow:0 20px 44px rgba(40,30,90,.08);border:2px solid var(--bd,#efe9da)}",
    ".rbp .kpi:before{content:'';position:absolute;left:32px;top:0;width:70px;height:8px;border-radius:0 0 8px 8px;background:#3d4bd6}",
    ".rbp .kpi.ex:before,.rbp .kpi.bad:before{background:#e4573d}.rbp .kpi.ok:before{background:#13955f}.rbp .kpi.bank:before{background:#0f86a8}",
    ".rbp .k-l{font-size:32px;color:#6f6a86}.rbp .k-v{font-size:60px;margin-top:8px;color:#17144a;white-space:nowrap;font-variant-numeric:tabular-nums}",
    ".rbp .kpi.in .k-v{color:#3d4bd6}.rbp .kpi.ex .k-v,.rbp .kpi.bad .k-v{color:#d1452c}.rbp .kpi.ok .k-v{color:#0f8655}.rbp .kpi.bank .k-v{color:#0f86a8}",
    ".rbp .k3 .k-v{font-size:52px}.rbp .k-d{margin-top:12px}.rbp .k-f{font-size:26px;color:#9a95ad;margin-top:8px}",
    ".rbp .dl{display:inline-block;font-size:26px;padding:4px 16px;border-radius:999px;white-space:nowrap}.rbp .dl.up,.rbp .dl.good{color:#0b7a4f;background:#e2f5eb}.rbp .dl.down,.rbp .dl.bad{color:#c43b23;background:#fde8e3}",
    ".rbp .dl.flat{color:#7d7892;background:#f2efe8}.rbp .dl.new{color:#8a5a00;background:#fff0c7}",
    ".rbp .row2{display:grid;grid-template-columns:520px 1fr;gap:34px;margin-top:38px}",
    ".rbp .avg{background:#17144a;color:#fff;border-radius:28px;padding:30px 36px}.rbp .avg-h{font-size:30px;color:#ffe2a0;margin-bottom:12px}",
    ".rbp .avg-r{display:flex;justify-content:space-between;align-items:baseline;font-size:32px;padding:12px 0;border-top:1px solid rgba(255,255,255,.15)}.rbp .avg-r b{font-size:46px;font-weight:400;color:#c7c9ff}.rbp .avg-r .t-ex2{color:#ffab99}",
    ".rbp .t-ok{color:#0f8655}.rbp .t-ex{color:#d1452c}",
    ".rbp .ins{background:#fff;border:2px solid #f0dfae;border-left:10px solid #f0a020;border-radius:24px;padding:22px 32px}.rbp .ins-h{font-size:28px;color:#a8650b;margin-bottom:8px}",
    ".rbp .ins ul{list-style:none;margin:0;padding:0}.rbp .ins li{font-size:33px;line-height:1.45;padding:6px 0 6px 38px;position:relative}.rbp .ins li:before{content:'';position:absolute;left:4px;top:21px;width:14px;height:14px;transform:rotate(45deg);background:#f0a020}",
    ".rbp .ins b{color:#17144a;font-weight:700}",
    ".rbp .split{display:flex;gap:70px;align-items:center;height:100%}.rbp .sp-l{flex:none;text-align:center}.rbp .sp-n{font-size:28px;color:#8f8aa3;margin-top:12px}.rbp .sp-r{flex:1}",
    ".rbp .sp-f{margin-top:26px;font-size:28px;color:#4b4766;display:flex;flex-wrap:wrap;gap:14px 28px;align-items:center}.rbp .sp-f span{color:#9a95ad}.rbp .sp-f em{font-style:normal}",
    ".rbp .dn-v{font-size:62px;fill:#17144a}.rbp .dn-l{font-size:30px;fill:#8f8aa3}",
    ".rbp .hb{display:flex;flex-direction:column;gap:16px}.rbp .hb-row{display:grid;grid-template-columns:320px 1fr 250px 92px;gap:22px;align-items:center;font-size:34px;padding:6px 14px;border-radius:16px}",
    ".rbp .hb-row.top{background:#fff6dd;box-shadow:inset 0 0 0 2px #f3d57a}",
    ".rbp .hb-l{white-space:nowrap;overflow:hidden;text-overflow:ellipsis}.rbp .hb-t{height:32px;background:var(--tk,#f1ece0);border-radius:999px;overflow:hidden}.rbp .hb-t i{display:block;height:100%;border-radius:999px}",
    ".rbp .hb-v{text-align:right;font-variant-numeric:tabular-nums;color:#17144a}.rbp .hb-p{text-align:right;color:#8f8aa3}",
    ".rbp .mon{display:flex;gap:40px;height:100%}.rbp .mon-c{flex:1;display:flex;flex-direction:column}.rbp .mon-s{width:440px;display:flex;flex-direction:column;gap:20px;justify-content:center}",
    ".rbp .chart{width:100%;flex:1;min-height:0}",
    ".rbp .ms{background:#fff;border:2px solid var(--bd,#efe9da);border-radius:24px;padding:20px 28px;box-shadow:0 12px 30px rgba(40,30,90,.06)}.rbp .ms>span{display:block;font-size:28px;color:#8f8aa3}.rbp .ms b{display:block;font-size:46px;font-weight:400;color:#17144a}.rbp .ms i{font-style:normal;font-size:30px;color:#4b4766}",
    ".rbp .mon-s .ins li{font-size:31px}",
    ".rbp .grid{stroke:#ece6d8;stroke-width:2}.rbp .bl{font-size:30px;fill:#5b5673}.rbp .bv{font-size:27px;fill:#17144a}.rbp .hi{fill:#fff0c7}",
    ".rbp .keys{display:flex;gap:44px;justify-content:center;font-size:32px;margin-top:6px}.rbp .keys i{display:inline-block;width:26px;height:26px;border-radius:7px;margin-right:12px;vertical-align:-3px}",
    ".rbp .cats{display:grid;grid-template-columns:1fr 1fr;gap:50px}.rbp .cat{background:#fff;border-radius:30px;padding:32px 44px;border:2px solid var(--bd,#efe9da);box-shadow:0 20px 44px rgba(40,30,90,.07)}",
    ".rbp .cat h2{display:flex;align-items:center;gap:18px;font-size:54px;font-weight:400;color:#17144a;margin:0 0 18px}.rbp .ci{width:60px;height:60px;color:#f0a020}",
    ".rbp .cb{display:grid;grid-template-columns:100px 1fr 290px;gap:20px;align-items:center;font-size:34px;margin:18px 0}.rbp .cb b{text-align:right;font-weight:400;font-variant-numeric:tabular-nums}",
    ".rbp .cbal{display:flex;justify-content:space-between;align-items:baseline;margin-top:22px;padding:18px 28px;border-radius:20px;font-size:34px}.rbp .cbal>span{font-size:34px}.rbp .cbal b{font-size:52px;font-weight:400}",
    ".rbp .cbal.ok{background:#e6f6ee;color:#0b7a4f}.rbp .cbal.bad{background:#fde8e3;color:#c43b23}.rbp .cnote{font-size:28px;color:#6f6a86;margin-top:18px}",
    ".rbp .tbl{width:100%;border-collapse:separate;border-spacing:0;font-size:32px;background:#fff;border-radius:24px;overflow:hidden;box-shadow:0 16px 36px rgba(40,30,90,.07)}",
    ".rbp .tbl th{background:#17144a;color:#fff;padding:16px 22px;text-align:left;font-weight:400}.rbp .tbl td{padding:10px 22px;border-bottom:2px solid var(--tk,#f3eee2)}",
    ".rbp .tbl .r{text-align:right;font-variant-numeric:tabular-nums}.rbp .tbl .grp td{background:#f6f3ff;color:#3d4bd6;font-size:28px;padding:8px 22px}.rbp .tbl .tot td{background:#fff6dd;color:#17144a}",
    ".rbp .tbl.dense{font-size:27px}.rbp .tbl.dense td,.rbp .tbl.dense th{padding:8px 14px}.rbp .tbl.sm{font-size:29px}.rbp .tbl.sm td{padding:10px 18px}.rbp .tnote{font-size:24px;color:#8f8aa3;margin-top:12px}",
    ".rbp .pj{display:grid;grid-template-columns:1fr 800px;gap:44px;height:100%}.rbp .pj-r .ins{margin-top:22px}.rbp .pj .hb-row{grid-template-columns:230px 1fr 210px 76px;font-size:30px}",
    ".rbp .box{background:#fff;border-radius:26px;padding:22px 30px;border:2px solid var(--bd,#efe9da);margin-top:24px}.rbp .pj-r>.box:first-child{margin-top:0}.rbp .box-h{font-size:30px;color:#6f6a86;margin-bottom:14px}",
    ".rbp .pj .ins{margin-top:22px}.rbp .pj .ins li{font-size:30px}",
    ".rbp .pr{display:flex;gap:70px;align-items:center;height:100%}.rbp .ring{flex:none}.rbp .pr-r{flex:1}",
    ".rbp .ppl{display:flex;gap:28px;margin-top:32px}.rbp .ppl div{flex:1;background:#fff;border:2px solid var(--bd,#efe9da);border-radius:24px;padding:22px 28px}.rbp .ppl b{display:block;font-size:64px;font-weight:400;color:#17144a}.rbp .ppl>div>span{font-size:28px;color:#6f6a86}",
    ".rbp .tag{display:inline-block;margin-top:22px;font-size:26px;padding:6px 20px;border-radius:999px;background:#f2efe8;color:#6f6a86}",
    ".rbp .pt2{display:grid;grid-template-columns:820px 1fr;gap:50px}.rbp .pt2 .chart{height:500px}.rbp .pt2 .ins{margin-top:16px}.rbp .pt2 .ins li{font-size:29px}",
    ".rbp .agenda{list-style:none;margin:0;padding:0;columns:2;column-gap:70px}.rbp .agenda li{break-inside:avoid;display:flex;align-items:center;gap:26px;font-size:44px;padding:20px 0;border-bottom:2px solid #ece6d8}",
    ".rbp .agenda span{font-size:36px;color:#fff;background:var(--c);width:78px;height:78px;border-radius:22px;display:flex;align-items:center;justify-content:center;flex:none}",
    ".rbp .url-big{margin-top:80px;text-align:center;font:800 130px Arial,sans-serif;color:#3d4bd6}",
    ".rbp .feat{display:flex;align-items:center;gap:90px;height:100%}.rbp .ficon{width:400px;height:400px;border-radius:80px;background:#fff;border:2px solid var(--bd,#efe9da);box-shadow:0 24px 60px rgba(40,30,90,.08);display:flex;align-items:center;justify-content:center;flex:none;color:var(--a)}",
    ".rbp .ic.big{width:230px;height:230px}.rbp .feat ul{list-style:none;padding:0;margin:0}.rbp .feat li{font-size:56px;margin:34px 0;padding-left:66px;position:relative}.rbp .feat li:before{content:'';position:absolute;left:6px;top:24px;width:24px;height:24px;transform:rotate(45deg);background:#f0a020}",
    ".rbp .emptyx{font-size:56px;color:#8f8aa3;text-align:center;margin-top:200px}",
    /* খাড়া পর্দা (ফোন) */
    ".rbp.pt .sh{left:70px;right:70px;top:70px}.rbp.pt .sh h1{font-size:66px}.rbp.pt .body{left:70px;right:70px;top:300px;bottom:120px}.rbp.pt .sf{left:70px;right:70px;flex-direction:column;gap:6px}",
    ".rbp.pt .kpis{grid-template-columns:1fr 1fr;gap:24px}.rbp.pt .kpis.k3{grid-template-columns:1fr}.rbp.pt .row2,.rbp.pt .cats,.rbp.pt .pj,.rbp.pt .pt2{grid-template-columns:1fr;gap:28px}",
    ".rbp.pt .split,.rbp.pt .pr,.rbp.pt .feat,.rbp.pt .mon{flex-direction:column;align-items:stretch;gap:30px}.rbp.pt .sp-l,.rbp.pt .ring,.rbp.pt .ficon{align-self:center}",
    ".rbp.pt .mon-s{width:auto}.rbp.pt .mon-c{flex:none;height:640px}.rbp.pt .hb-row{grid-template-columns:240px 1fr 220px;font-size:32px}.rbp.pt .hb-p{display:none}",
    ".rbp.pt .agenda{columns:1}.rbp.pt .div{flex-direction:column;align-items:flex-start;justify-content:center;padding:0 90px;gap:10px}.rbp.pt .d-num{font-size:240px}.rbp.pt .div h1{font-size:100px}",
    ".rbp.pt .cover h1{font-size:104px}.rbp.pt .facts{flex-direction:column;align-items:stretch}.rbp.pt .ficon{width:320px;height:320px}.rbp.pt .ic.big{width:180px;height:180px}.rbp.pt .feat li{font-size:50px}",
    ".rbp.pt .tbl{font-size:26px}.rbp.pt .tbl td,.rbp.pt .tbl th{padding:8px 12px}.rbp.pt .cb{grid-template-columns:90px 1fr 260px}",
    ".rbp .body .fit{position:relative;width:100%;height:100%}",
    /* রঙিন হালকা স্লাইড */
    ".rbp .slide{background-color:#f3f4ff;background-color:var(--bg,#f3f4ff);background-image:radial-gradient(1100px 760px at 100% 0%,var(--b1,rgba(61,75,214,.2)) 0%,rgba(255,255,255,0) 70%),radial-gradient(1200px 820px at 0% 100%,var(--b2,rgba(214,51,108,.16)) 0%,rgba(255,255,255,0) 70%),radial-gradient(rgba(23,20,74,.07) 1.6px,rgba(255,255,255,0) 2px),linear-gradient(160deg,rgba(255,255,255,.55) 0%,rgba(255,255,255,0) 50%);background-size:auto,auto,34px 34px,auto}",
    ".rbp .slide .sh .sec{box-shadow:0 8px 22px var(--t2,rgba(61,75,214,.2))}.rbp .sf{border-top-color:var(--bd,#ece6d8);color:#6f6a86}",
    ".rbp .slide.dk{background-color:#15123f;background-image:radial-gradient(1100px 820px at 18% 12%,var(--t3,rgba(61,75,214,.5)) 0%,rgba(21,18,63,0) 68%),linear-gradient(140deg,#1d1a5c 0%,#110e34 60%,#0b0a24 100%)}",
    ".rbp .dk h1,.rbp .dk .c-org,.rbp .dk .c-sub,.rbp .dk .d-sub,.rbp .dk .c-meta{text-shadow:0 2px 18px rgba(0,0,0,.45)}",
    ".rbp .corner{position:absolute;right:-120px;top:-120px;width:520px;height:520px;color:var(--a);opacity:.16}",
    ".rbp .sec{background:var(--a);color:#fff;border:0;border-radius:999px;padding:4px 18px}",
    /* স্ক্রিনশট ও নমুনা */
    ".rbp .show{display:grid;grid-template-columns:560px 1fr;gap:60px;align-items:center;height:100%}",
    ".rbp .who{display:inline-flex;align-items:center;gap:12px;font-size:30px;color:#fff;background:var(--a);padding:8px 24px;border-radius:999px}.rbp .wi{width:34px;height:34px}",
    ".rbp .pts{list-style:none;padding:0;margin:34px 0 0}.rbp .pts li{display:flex;align-items:flex-start;gap:18px;font-size:42px;line-height:1.3;margin:26px 0}.rbp .ck{flex:none;width:44px;height:44px;color:#fff;background:var(--a);border-radius:12px;padding:6px;margin-top:4px}",
    ".rbp .mnote{margin-top:30px;font-size:24px;color:#8f8aa3}",
    ".rbp .bw{background:#fff;border-radius:22px;overflow:hidden;box-shadow:0 40px 80px rgba(23,20,74,.22),0 0 0 2px rgba(23,20,74,.06)}",
    ".rbp .bw-bar{height:52px;background:#f1ece0;display:flex;align-items:center;gap:10px;padding:0 20px}.rbp .bw-bar i{width:14px;height:14px;border-radius:50%;background:#e4573d}.rbp .bw-bar i+i{background:#f0a020}.rbp .bw-bar i+i+i{background:#13955f}",
    ".rbp .bw-bar span{margin-left:16px;flex:1;max-width:620px;height:34px;border-radius:17px;background:#fff;display:flex;align-items:center;gap:10px;padding:0 18px;font:600 22px Arial,sans-serif;color:#4b4766}.rbp .bl2{width:20px;height:20px;color:#13955f}",
    ".rbp .bw-in{height:640px;overflow:hidden;background:#f6f5f3}.rbp .bw-in img{display:block;width:100%}",
    ".rbp .duo{position:relative;padding-right:150px}.rbp .phone{position:absolute;right:0;bottom:-30px;width:300px;border-radius:44px;border:12px solid #17144a;overflow:hidden;box-shadow:0 40px 80px rgba(23,20,74,.35);background:#fff}.rbp .phone img{display:block;width:100%}",
    ".rbp .mk{padding:34px 40px;height:100%;background:#f7f8fc}.rbp .mk-h{display:flex;justify-content:space-between;align-items:center;margin-bottom:24px}.rbp .mk-h b{font-size:36px;font-weight:400;color:#17144a}",
    ".rbp .mb{display:block;height:16px;border-radius:9px;background:#e4dfd2}.rbp .mk-ks{display:grid;grid-template-columns:repeat(3,1fr);gap:18px;margin-bottom:24px}",
    ".rbp .mk-k{background:#fff;border:2px solid var(--bd,#efe9da);border-radius:18px;padding:16px 20px}.rbp .mk-k span{display:block;font-size:22px;color:#8f8aa3}.rbp .mk-k b{font-size:34px;font-weight:400}",
    ".rbp .mk-r{display:flex;align-items:center;gap:18px;background:#fff;border-radius:14px;padding:14px 18px;margin-bottom:10px}.rbp .mk-r .mb{flex:none}.rbp .av{width:34px;height:34px;border-radius:50%;flex:none;opacity:.8}",
    ".rbp .mk-r em{margin-left:auto;font-style:normal;font-size:20px;padding:4px 14px;border-radius:999px}",
    ".rbp .mk-bars{background:#fff;border-radius:18px;padding:20px 24px}.rbp .mk-hb{display:grid;grid-template-columns:190px 1fr;gap:16px;align-items:center;font-size:24px;margin:14px 0}.rbp .mk-hb .mb{height:22px}",
    ".rbp .mk-cols{display:flex;align-items:flex-end;gap:14px;height:190px;background:#fff;border-radius:18px;padding:20px;margin-bottom:16px}.rbp .mk-cols i{flex:1;border-radius:6px 6px 0 0;opacity:.85}",
    ".rbp .mk-months{display:grid;grid-template-columns:repeat(6,1fr);gap:12px;margin-bottom:24px}.rbp .mk-months span{text-align:center;font-size:24px;padding:16px 0;border-radius:14px}.rbp .mk-months .paid{background:#e2f5eb;color:#0b7a4f}.rbp .mk-months .due{background:#fde8e3;color:#c43b23}",
    ".rbp .mk-f{background:#fff;border-radius:16px;padding:16px 20px;margin-bottom:14px}.rbp .mk-f span{display:block;font-size:22px;color:#8f8aa3;margin-bottom:10px}.rbp .mk-f .mb{margin:8px 0}",
    ".rbp .mk-img{height:150px;border-radius:16px;background:#efe9da;display:flex;align-items:center;justify-content:center;margin-bottom:14px;color:#b9b2a0}.rbp .mk-img .ic{width:80px;height:80px}",
    ".rbp .mk-btn{display:inline-block;background:#3d4bd6;color:#fff;font-size:24px;padding:12px 30px;border-radius:14px}",
    ".rbp .tiles{display:grid;grid-template-columns:repeat(4,1fr);gap:28px}.rbp .tile{background:#fff;border-radius:28px;padding:30px;border:2px solid var(--bd,#efe9da);box-shadow:0 18px 40px rgba(40,30,90,.07);border-top:8px solid var(--c)}",
    ".rbp .tile .ti{display:flex;width:82px;height:82px;border-radius:22px;background:var(--c);color:#fff;align-items:center;justify-content:center;margin-bottom:18px}.rbp .tile .ti .ic{width:48px;height:48px}",
    ".rbp .tile b{display:block;font-size:38px;font-weight:400;color:#17144a}.rbp .tile em{display:block;font-style:normal;font-size:27px;color:#6f6a86;margin-top:6px}",
    ".rbp .acc{width:100%;border-collapse:separate;border-spacing:0 8px;font-size:32px}.rbp .acc th{color:#fff;font-weight:400;font-size:30px;padding:14px 10px;border-radius:16px 16px 0 0}.rbp .acc th:first-child{background:none}",
    ".rbp .acc td{background:#fff;padding:10px 20px;text-align:center}.rbp .acc td:first-child{text-align:left;border-radius:14px 0 0 14px}.rbp .acc td:last-child{border-radius:0 14px 14px 0}",
    ".rbp .yes{display:inline-flex;width:46px;height:46px;border-radius:50%;color:#fff;align-items:center;justify-content:center}.rbp .yes .ic{width:30px;height:30px}.rbp .no{color:#c9c3b3;font-size:34px}",
    ".rbp .persona{display:grid;grid-template-columns:520px 1fr;gap:60px;align-items:center;height:100%}",
    ".rbp .pc{background:var(--a);color:#fff;border-radius:40px;padding:50px;text-align:center;box-shadow:0 30px 70px var(--t2)}.rbp .pi{display:flex;width:170px;height:170px;margin:0 auto 26px;border-radius:50%;background:rgba(255,255,255,.18);align-items:center;justify-content:center}.rbp .pi .ic{width:100px;height:100px}",
    ".rbp .pc b{display:block;font-size:64px;font-weight:400}.rbp .pc em{display:block;font-style:normal;font-size:32px;opacity:.85;margin-top:8px}",
    ".rbp .pl{list-style:none;margin:0;padding:0}.rbp .pl li{display:flex;align-items:center;gap:26px;font-size:46px;background:#fff;border-radius:24px;padding:22px 30px;margin:18px 0;border:2px solid var(--bd,#efe9da)}",
    ".rbp .pl span{flex:none;width:66px;height:66px;border-radius:18px;background:var(--t2);color:var(--a);display:flex;align-items:center;justify-content:center;font-size:36px}",
    ".rbp .steps{display:grid;grid-template-columns:repeat(4,1fr);gap:30px}.rbp .stp{background:#fff;border-radius:30px;padding:36px 30px;border:2px solid var(--bd,#efe9da);position:relative}",
    ".rbp .stp span{display:flex;width:90px;height:90px;border-radius:50%;background:var(--c);color:#fff;font-size:50px;align-items:center;justify-content:center;margin-bottom:22px}.rbp .stp b{display:block;font-size:40px;font-weight:400;color:#17144a}.rbp .stp em{display:block;font-style:normal;font-size:28px;color:#6f6a86;margin-top:8px}",
    ".rbp .cta{margin-top:34px;padding:22px 50px;border-radius:30px;background:#f2c55c;color:#17144a}.rbp .cta span{display:block;font-size:32px}.rbp .cta b{display:block;font:800 96px Arial,sans-serif;line-height:1.1}",
    ".rbp.pt .show,.rbp.pt .persona{grid-template-columns:1fr;gap:34px}.rbp.pt .bw-in{height:520px}.rbp.pt .tiles,.rbp.pt .steps{grid-template-columns:1fr 1fr}.rbp.pt .acc{font-size:24px}.rbp.pt .acc th{font-size:22px}.rbp.pt .pts li{font-size:38px}.rbp.pt .duo{padding-right:120px}",
    ".rbp.pt .kpis.k3{grid-template-columns:repeat(3,1fr);gap:14px}.rbp.pt .k3 .kpi{padding:22px 18px}.rbp.pt .k3 .k-v{font-size:36px}.rbp.pt .k3 .k-l{font-size:26px}.rbp.pt .k3 .dl{font-size:20px}",
    ".rbp .qs{display:grid;grid-template-columns:repeat(4,1fr);gap:26px}.rbp .qc{position:relative;background:#fff;border-radius:28px;padding:26px 28px;border:2px solid var(--bd,#efe9da);box-shadow:0 18px 40px rgba(40,30,90,.07)}",
    ".rbp .qc.best{border-color:#f0a020;box-shadow:0 0 0 6px rgba(240,160,32,.18),0 18px 40px rgba(40,30,90,.07)}.rbp .qn{font-size:28px;color:var(--a)}.rbp .qm{font-size:38px;color:#17144a;margin-bottom:14px}",
    ".rbp .qb{display:flex;align-items:flex-end;gap:14px;height:200px;padding:0 20px;border-bottom:2px solid #ece6d8;margin-bottom:14px}.rbp .qb i{flex:1;border-radius:10px 10px 0 0}",
    ".rbp .qr{display:flex;justify-content:space-between;font-size:29px;padding:5px 0}.rbp .qr b{font-weight:400}.rbp .t-in2{color:#3d4bd6}",
    ".rbp .qbal{margin-top:12px;font-size:28px;padding:10px 16px;border-radius:14px;text-align:center}.rbp .qbal.ok{background:#e6f6ee;color:#0b7a4f}.rbp .qbal.bad{background:#fde8e3;color:#c43b23}",
    ".rbp .qtag{position:absolute;top:-18px;right:20px;background:#f0a020;color:#fff;font-size:22px;padding:4px 16px;border-radius:999px}",
    ".rbp .go .col2{animation:rise 1s cubic-bezier(.2,.8,.2,1) both;transform-origin:center bottom}",
    ".rbp .sv .chart{height:470px}.rbp .cumu{display:flex;align-items:center;gap:30px;margin-top:20px;background:#fff;border-radius:24px;padding:18px 30px;border:2px solid var(--bd,#efe9da)}.rbp .cumu>span{font-size:30px;color:#6f6a86;flex:none}.rbp .cumu b{font-size:48px;font-weight:400;color:#0f8655;flex:none}.rbp .spark{flex:1;height:110px}",
    ".rbp.pt .qs{grid-template-columns:1fr 1fr}",
    ".rbp .miss{display:flex;flex-direction:column;gap:24px}.rbp .ms2{display:flex;align-items:center;gap:30px;background:#fff;border:2px dashed #cfc8b6;border-radius:26px;padding:26px 34px}.rbp .ms2 b{font-size:44px;font-weight:400;color:#17144a;min-width:330px}",
    ".rbp .myrs{display:flex;flex-wrap:wrap;gap:14px}.rbp .myrs span{font-size:38px;padding:6px 26px;border-radius:999px;background:#f2efe8;color:#6f6a86;text-decoration:line-through;text-decoration-color:rgba(111,106,134,.5)}",
    ".rbp .mtext{font-size:34px;color:#4b4766;margin-top:10px}",
    /* চলাচল */
    /* নতুন ব্যবস্থার পরিচিতি */
    ".rbp .bq{display:flex;flex-direction:column;justify-content:center;height:100%;gap:34px}.rbp .bq-q{font-size:52px;color:#4b4766}.rbp .bq-a{font-size:120px;line-height:1.15;color:var(--a)}",
    ".rbp .bq-l{display:flex;flex-wrap:wrap;gap:22px;margin-top:20px}.rbp .bq-l span{font-size:38px;background:#fff;border:2px solid var(--bd,#efe9da);border-left:10px solid var(--a);border-radius:22px;padding:16px 30px}",
    ".rbp .vs{display:flex;flex-direction:column;gap:14px}.rbp .vs-h,.rbp .vs-r{display:grid;grid-template-columns:430px 1fr 1fr;gap:18px;align-items:center}",
    ".rbp .vs-h b{font-weight:400;font-size:36px;color:#fff;border-radius:20px;padding:12px 26px;text-align:center}.rbp .vs-h .old{background:#8f8aa3}.rbp .vs-h .new{background:#13955f}",
    ".rbp .vs-r span{font-size:36px;color:#17144a}.rbp .vs-r em{font-style:normal;font-size:33px;border-radius:18px;padding:16px 24px;display:flex;align-items:center;gap:14px}",
    ".rbp .vs-r .old{background:#f2efe8;color:#7d7892;text-decoration:line-through;text-decoration-color:rgba(196,59,35,.55)}.rbp .vs-r .new{background:#e2f5eb;color:#0b6b45}.rbp .vs-r .new .ic{flex:none;width:36px;height:36px;color:#13955f}",
    ".rbp .flow{display:flex;align-items:center;height:100%;gap:0}.rbp .fl{flex:1;background:#fff;border-radius:32px;padding:36px 24px 34px;text-align:center;border:2px solid var(--bd,#efe9da);box-shadow:0 22px 50px rgba(40,30,90,.08);border-top:10px solid var(--c)}",
    ".rbp .fl-i{display:flex;width:120px;height:120px;margin:0 auto 18px;border-radius:50%;background:var(--c);color:#fff;align-items:center;justify-content:center;box-shadow:0 14px 30px rgba(0,0,0,.15)}.rbp .fl-i .ic{width:66px;height:66px}",
    ".rbp .fl em{display:block;font-style:normal;font-size:28px;color:var(--c)}.rbp .fl b{display:block;font-weight:400;font-size:42px;color:#17144a;margin-top:4px}.rbp .fl small{display:block;font-size:28px;color:#6f6a86;margin-top:8px}",
    ".rbp .fl-ar{flex:none;width:56px;height:6px;background:repeating-linear-gradient(90deg,var(--a) 0 12px,transparent 12px 20px);position:relative}.rbp .fl-ar:after{content:'';position:absolute;right:-6px;top:-9px;border:12px solid transparent;border-left:16px solid var(--a);border-right:0}",
    ".rbp .ph{grid-template-columns:600px 1fr}.rbp .phs{display:flex;justify-content:center;align-items:center;gap:56px;height:100%}",
    ".rbp .phone2{width:330px;flex:none}.rbp .ph-f{border-radius:50px;border:13px solid #17144a;overflow:hidden;box-shadow:0 44px 90px rgba(23,20,74,.32);background:#fff;height:660px}.rbp .ph-f img{display:block;width:100%}",
    ".rbp .go .phone2{animation:up .8s cubic-bezier(.2,.8,.2,1) both}.rbp .go .phone2 .ph-f{animation:float 6s ease-in-out 1.2s infinite}.rbp .go .phone2+.phone2 .ph-f{animation-delay:2.4s}",
    ".rbp .phs.n1 .phone2{width:320px}.rbp .phs.n1 .ph-f{height:680px}",
    ".rbp .roles{display:grid;grid-template-columns:repeat(4,1fr);gap:30px;height:100%;align-items:center}.rbp .role{background:var(--c);color:#fff;border-radius:36px;padding:46px 30px;text-align:center;box-shadow:0 30px 60px rgba(23,20,74,.18)}",
    ".rbp .ro-i{display:flex;width:140px;height:140px;margin:0 auto 24px;border-radius:50%;background:rgba(255,255,255,.2);align-items:center;justify-content:center}.rbp .ro-i .ic{width:80px;height:80px}",
    ".rbp .role b{display:block;font-weight:400;font-size:56px}.rbp .role em{display:block;font-style:normal;font-size:31px;opacity:.92;margin-top:12px;line-height:1.35}",
    ".rbp .prom{display:grid;grid-template-columns:repeat(4,1fr);gap:30px;height:100%;align-items:center}.rbp .pm{background:#fff;border-radius:36px;padding:50px 30px;text-align:center;border:2px solid var(--bd,#efe9da);border-bottom:12px solid var(--c);box-shadow:0 24px 54px rgba(40,30,90,.09)}",
    ".rbp .pm b{display:block;font-weight:400;font-size:110px;line-height:1.1;color:var(--c)}.rbp .pm span{display:block;font-size:36px;color:#4b4766;margin-top:14px}",
    ".rbp .faq{display:grid;grid-template-columns:1fr 1fr;gap:30px}.rbp .fq{background:#fff;border-radius:30px;padding:34px 40px;border:2px solid var(--bd,#efe9da);border-left:12px solid var(--c)}",
    ".rbp .fq b{display:flex;align-items:center;gap:18px;font-weight:400;font-size:44px;color:#17144a}.rbp .fq b i{font-style:normal;flex:none;width:62px;height:62px;border-radius:18px;background:var(--c);color:#fff;font-size:30px;display:flex;align-items:center;justify-content:center}",
    ".rbp .fq span{display:block;font-size:36px;color:#4b4766;margin-top:16px;line-height:1.4}",
    ".rbp .jt{display:flex;flex-direction:column;justify-content:center;height:100%;gap:34px}.rbp .jt-row{display:grid;grid-template-columns:repeat(4,1fr);gap:28px}",
    ".rbp .jt-p{background:#fff;border-radius:32px;padding:34px 20px 30px;text-align:center;border:2px solid var(--bd,#efe9da);border-top:10px solid var(--c);box-shadow:0 22px 50px rgba(40,30,90,.09)}",
    ".rbp .jt-a{display:flex;width:120px;height:120px;margin:0 auto 18px;border-radius:50%;background:var(--c);color:#fff;font-size:58px;align-items:center;justify-content:center;box-shadow:0 14px 30px rgba(0,0,0,.15)}",
    ".rbp .jt-p b{display:block;font-weight:400;font-size:46px;color:#17144a}.rbp .jt-p em{display:block;font-style:normal;font-size:27px;color:#6f6a86;margin-top:6px}",
    ".rbp .jt-lk{display:flex;align-items:center;gap:24px;padding:0 60px}.rbp .jt-lk i{flex:1;height:6px;border-radius:6px;background:repeating-linear-gradient(90deg,var(--a) 0 14px,transparent 14px 24px)}",
    ".rbp .jt-lk span{display:flex;width:96px;height:96px;border-radius:28px;background:var(--a);color:#fff;align-items:center;justify-content:center;box-shadow:0 16px 36px var(--t2)}.rbp .jt-lk .ic{width:56px;height:56px}",
    ".rbp .jt-c{align-self:center;display:flex;align-items:center;gap:18px;font-size:50px;color:#fff;background:#13955f;border-radius:999px;padding:16px 50px;box-shadow:0 20px 50px rgba(19,149,95,.35)}.rbp .jt-c .ic{width:54px;height:54px}",
    ".rbp.pt .jt-row{grid-template-columns:1fr 1fr}.rbp.pt .jt-c{font-size:40px;padding:14px 34px}",
    ".rbp .mt{margin-top:34px}.rbp .mt-l{font-size:118px;line-height:1.18;color:#fff;text-shadow:0 4px 30px rgba(0,0,0,.45)}.rbp .mt-l+.mt-l{color:#ffe2a0}",
    ".rbp .mt-bar{width:160px;height:8px;border-radius:8px;background:#f2c55c;margin:40px auto 26px}.rbp .mt-t{font-size:76px;color:#fff}",
    ".rbp .k-motto .seal{width:190px;height:190px}.rbp .k-motto .seal span{width:132px;height:132px;border-radius:28px}.rbp .k-motto .seal img{border-radius:23px}.rbp .k-motto .c-org{margin-top:18px;font-size:40px}",
    ".rbp.pt .mt-l{font-size:92px}",
    "@keyframes float{0%,100%{transform:translateY(0)}50%{transform:translateY(-14px)}}",
    ".rbp.pt .bq-a{font-size:96px}.rbp.pt .vs-h,.rbp.pt .vs-r{grid-template-columns:1fr 1fr}.rbp.pt .vs-h span,.rbp.pt .vs-r span{grid-column:1/-1}.rbp.pt .vs-r span{font-size:34px;margin-top:8px}.rbp.pt .vs-r em{font-size:28px}",
    ".rbp.pt .flow{flex-direction:column;align-items:stretch;gap:0}.rbp.pt .fl{display:grid;grid-template-columns:120px 1fr;grid-template-rows:auto auto;column-gap:30px;text-align:left;align-items:center;padding:24px 30px;border-top:2px solid var(--bd,#efe9da);border-left:10px solid var(--c)}",
    ".rbp.pt .fl-i{grid-row:1/3;margin:0}.rbp.pt .fl em{display:none}.rbp.pt .fl b{margin:0}.rbp.pt .fl small{margin:0}.rbp.pt .fl-ar{width:6px;height:40px;margin:0 auto;background:repeating-linear-gradient(180deg,var(--a) 0 10px,transparent 10px 16px)}.rbp.pt .fl-ar:after{display:none}",
    ".rbp.pt .ph{grid-template-columns:1fr}.rbp.pt .phs{height:auto}.rbp.pt .phone2{width:300px}.rbp.pt .ph-f{height:620px}.rbp.pt .phs.n1 .phone2{width:330px}.rbp.pt .phs.n1 .ph-f{height:680px}",
    ".rbp.pt .roles,.rbp.pt .prom,.rbp.pt .faq{grid-template-columns:1fr 1fr;height:auto}.rbp.pt .pm b{font-size:88px}.rbp.pt .role{padding:36px 24px}",
    ".rbp .an{opacity:0}.rbp .go .an{animation:up .75s cubic-bezier(.2,.8,.2,1) both}",
    ".rbp .go .grow{animation:grow 1.1s cubic-bezier(.2,.8,.2,1) both;transform-origin:left center}.rbp .go .col{animation:rise 1s cubic-bezier(.2,.8,.2,1) both;transform-box:fill-box;transform-origin:center bottom}",
    ".rbp .go .seg{animation:fade .7s ease both}.rbp .go .hb-row.top{animation:up .75s cubic-bezier(.2,.8,.2,1) both,glow 2.4s ease-in-out 1.4s 2}",
    ".rbp.static .an,.rbp.static .go .an{opacity:1;animation:none}.rbp.static *{animation:none!important}",
    "@keyframes up{from{opacity:0;transform:translateY(28px)}to{opacity:1;transform:none}}@keyframes grow{from{transform:scaleX(0)}to{transform:scaleX(1)}}",
    "@keyframes rise{from{transform:scaleY(0)}to{transform:scaleY(1)}}@keyframes fade{from{opacity:0}to{opacity:1}}@keyframes pop{from{transform:scale(.5);opacity:0}to{transform:none;opacity:1}}",
    "@keyframes spin{to{transform:rotate(360deg)}}@keyframes glow{0%,100%{box-shadow:inset 0 0 0 2px #f3d57a}50%{box-shadow:inset 0 0 0 2px #f3d57a,0 0 0 10px rgba(243,213,122,.35)}}",
    ".rbp .prog{position:absolute;left:0;bottom:0;height:7px;background:#f0a020;width:0;z-index:3}",
    ".rbp.black .cv{opacity:0;transition:opacity .4s}"
  ].join("\n");

  function injectCss(doc, fontUrl) {
    doc = doc || document;
    var old = doc.getElementById("rbp-css");
    if (old && old.getAttribute("data-v") === "5") return;
    if (old) old.parentNode.removeChild(old);
    var st = doc.createElement("style"); st.id = "rbp-css"; st.setAttribute("data-v", "5");
    // কালপুরুষ ফন্ট নিজে লোড করা (সাইটের ফন্টের নাম আলাদা হতে পারে)
    st.textContent = "@font-face{font-family:'RBPKalpurush';src:url(" + (fontUrl || FONT_URL) + ") format('woff2');font-display:swap}\n" + CSS;
    doc.head.appendChild(st);
  }

  // লেখা বেশি হলে স্লাইডের ভেতরের অংশ নিজে থেকে ছোট হয়, যাতে নিচের লেখা (ফুটার) ঢেকে না যায়
  function fitSlide(sl) {
    var body = sl && sl.querySelector(".body"), f = body && body.querySelector(".fit");
    if (!f) return;
    f.style.transform = ""; f.style.width = "";
    var H = body.clientHeight, W = body.clientWidth;
    if (!H || !W) return;
    var need = f.scrollHeight, wide = f.scrollWidth;
    var k = Math.min(1, H / need, W / wide);
    if (k < 0.995) { k = Math.max(0.55, k * 0.98); f.style.width = (100 / k) + "%"; f.style.transformOrigin = "top left"; f.style.transform = "scale(" + k + ")";
      // প্রস্থ বাড়ানোর পর উচ্চতা আবার মেপে দেখা
      var k2 = Math.min(1, H / (f.scrollHeight * k)); if (k2 < 0.995) { k = Math.max(0.5, k * k2 * 0.98); f.style.width = (100 / k) + "%"; f.style.transform = "scale(" + k + ")"; } }
  }
  function fitAll(root2) { var sl = root2.querySelectorAll(".slide"); for (var i = 0; i < sl.length; i++) fitSlide(sl[i]); }

  // সংখ্যা ০ থেকে গুনে ওঠা
  function countUp(scope) {
    var els = scope.querySelectorAll(".cnt"), t0 = null, dur = 1200;
    if (!els.length) return;
    var fmt = function (v, t) { return t === "n" ? bn(Math.round(v)) : t === "p" ? bn(Math.round(v)) + "%" : money(v); };
    var step = function (t) {
      if (!t0) t0 = t;
      var k = Math.min(1, (t - t0) / dur), e = 1 - Math.pow(1 - k, 3);
      for (var i = 0; i < els.length; i++) { var n = Number(els[i].getAttribute("data-n")) || 0; els[i].textContent = fmt(n * e, els[i].getAttribute("data-t")); }
      if (k < 1) requestAnimationFrame(step);
    };
    requestAnimationFrame(step);
  }

  /* প্লেয়ার: কোনো ঘরে স্লাইড দেখায় (মাপ ও দিক নিজে মেলায়)। opts.onChange(i) */
  function Player(el, deck, opts) {
    opts = opts || {};
    injectCss(el.ownerDocument, opts.fontUrl);
    var self = this, i = 0, timer = null, raf = null;
    el.innerHTML = '<div class="rbp"><div class="cv"></div><div class="prog"></div></div>';
    var box = el.firstChild, cv = box.querySelector(".cv"), prog = box.querySelector(".prog");
    function fit() {
      var w = box.clientWidth || el.clientWidth, h = box.clientHeight || el.clientHeight;
      var portrait = h > w * 1.15 && !opts.landscape;
      if (portrait) box.classList.add("pt"); else box.classList.remove("pt");
      var s = portrait ? Math.min(w / 1080, h / 1920) : Math.min(w / 1920, h / 1080);
      cv.style.transformOrigin = "center center";
      cv.style.transform = "translate(-50%,-50%) scale(" + s + ")";
      fitAll(cv);
    }
    function show(n, instant) {
      var N = deck.slides.length; if (!N) return;
      n = ((n % N) + N) % N;
      var old = cv.querySelector(".slide:not(.out)");
      var wrap = document.createElement("div"); wrap.innerHTML = renderSlide(deck.slides[n], deck, n); var nu = wrap.firstChild;
      var start = function () { fitSlide(nu); nu.classList.add("go"); countUp(nu); };
      if (document.fonts && document.fonts.ready) document.fonts.ready.then(function () { fitSlide(nu); });
      if (old && !instant) {
        nu.classList.add("in"); cv.appendChild(nu); old.classList.add("out");
        setTimeout(function () { if (old.parentNode) old.parentNode.removeChild(old); }, 700);
        requestAnimationFrame(function () { requestAnimationFrame(function () { nu.classList.remove("in"); start(); }); });
      } else {
        var olds = cv.querySelectorAll(".slide"); for (var q = 0; q < olds.length; q++) cv.removeChild(olds[q]);
        cv.appendChild(nu); requestAnimationFrame(start);
      }
      i = n;
      if (opts.onChange) opts.onChange(n);
    }
    function stopProg() { if (raf) cancelAnimationFrame(raf); raf = null; prog.style.width = "0"; }
    this.go = function (n, instant) { show(n, instant); if (self.playing) self.play(true, self.interval); };
    this.next = function () { self.go(i + 1); };
    this.prev = function () { self.go(i - 1); };
    this.index = function () { return i; };
    this.count = function () { return deck.slides.length; };
    this.slide = function (n) { return deck.slides[n == null ? i : n]; };
    this.playing = false; this.interval = opts.interval || 12;
    this.play = function (on, sec, startAt) {
      clearTimeout(timer); stopProg(); self.playing = !!on; if (sec) self.interval = sec;
      if (!on) return;
      var ms = self.interval * 1000, t0 = startAt || Date.now();
      var tick = function () { var k = (Date.now() - t0) / ms; prog.style.width = Math.min(100, (k - Math.floor(k)) * 100) + "%"; raf = requestAnimationFrame(tick); };
      raf = requestAnimationFrame(tick);
      var wait = ms - ((Date.now() - t0) % ms);
      timer = setTimeout(function step() { show(i + 1); timer = setTimeout(step, ms); }, wait);
    };
    this.setDeck = function (d, n) { deck = d; show(Math.min(n || 0, d.slides.length - 1), true); };
    this.black = function (on) { if (on) box.classList.add("black"); else box.classList.remove("black"); };
    this.destroy = function () { clearTimeout(timer); stopProg(); window.removeEventListener("resize", fit); el.innerHTML = ""; };
    window.addEventListener("resize", fit);
    fit(); show(opts.start || 0, true); setTimeout(fit, 50);
  }

  // ---------- PDF (প্রিন্ট): প্রতিটি স্লাইড এক পাতায় ----------
  function printDeck(deck, title, fontUrl) {
    injectCss(document, fontUrl);
    var host = document.createElement("div");
    host.id = "rbp-print";
    host.innerHTML = deck.slides.map(function (s, n) { return '<div class="rbp static pp"><div class="cv">' + renderSlide(s, deck, n).replace('class="slide ', 'class="slide go ') + "</div></div>"; }).join("");
    var st = document.createElement("style");
    st.textContent = "@page{size:1920px 1080px;margin:0}#rbp-print{position:fixed;left:-30000px;top:0;width:1920px}#rbp-print .pp{position:relative;width:1920px;height:1080px;overflow:hidden}@media print{#rbp-print{position:static!important;left:auto!important}html,body{background:#fff!important}body>*:not(#rbp-print){display:none!important}#rbp-print{display:block!important}" +
      "#rbp-print .pp{position:relative!important;width:1920px;height:1080px;page-break-after:always;break-after:page;overflow:hidden}#rbp-print .pp:last-child{page-break-after:auto;break-after:auto}" +
      "#rbp-print .cv{position:absolute;left:0;top:0;transform:none!important}*{-webkit-print-color-adjust:exact!important;print-color-adjust:exact!important}}";
    document.head.appendChild(st); document.body.appendChild(host);
    var old = document.title; if (title) document.title = title;
    var done = function () { document.title = old; host.parentNode && host.parentNode.removeChild(host); st.parentNode && st.parentNode.removeChild(st); window.removeEventListener("afterprint", done); };
    window.addEventListener("afterprint", done);
    var go = function () { fitAll(host); setTimeout(function () { window.print(); }, 150); };
    if (document.fonts && document.fonts.ready) document.fonts.ready.then(go); else go();
  }

  // ---------- অফলাইন ফাইল ----------
  function offlineHtml(deck, engineSource, fontDataUrl) {
    return '<!doctype html><html lang="bn"><head><meta charset="utf-8"><meta name="viewport" content="width=device-width,initial-scale=1">' +
      "<title>" + esc(deck.org + " · " + (deck.slides[0] && deck.slides[0].title)) + "</title>" +
      "<style>html,body{margin:0;height:100%;background:#121027;overflow:hidden}#p{position:fixed;top:0;right:0;bottom:0;left:0}#h{position:fixed;left:50%;bottom:16px;transform:translateX(-50%);font:16px sans-serif;color:#cfc9ff;background:rgba(0,0,0,.45);padding:8px 16px;border-radius:12px;transition:opacity 1s}</style></head><body>" +
      '<div id="p"></div><div id="h">← → স্লাইড বদল · স্পেস: চালু/থামান · F: পূর্ণ পর্দা · ফোনে আঙুল দিয়ে বামে/ডানে সরান</div>' +
      "<script>" + engineSource.replace(/<\/script/gi, "<\\/script") + "<\/script><script>var D=" + JSON.stringify(deck).replace(/</g, "\\u003c") + ";" +
      "var P=new RBCPresent.Player(document.getElementById('p'),D,{interval:12,fontUrl:" + JSON.stringify(fontDataUrl || FONT_URL) + "});RBCPresent.bindKeys(P,document.getElementById('p'));setTimeout(function(){document.getElementById('h').style.opacity=0},6000);<\/script></body></html>";
  }

  function bindKeys(P, el, onAny) {
    var tx = null;
    document.addEventListener("keydown", function (e) {
      var k = e.key;
      if (k === "ArrowRight" || k === "PageDown" || k === "MediaTrackNext") { P.next(); }
      else if (k === "ArrowLeft" || k === "PageUp" || k === "MediaTrackPrevious") { P.prev(); }
      else if (k === " " || k === "Enter" || k === "MediaPlayPause") { P.play(!P.playing); }
      else if (k === "f" || k === "F") { fullscreen(document.documentElement); }
      else if (k === "Home") { P.go(0); }
      else if (k === "b" || k === "B" || k === ".") { el.classList.toggle("blackout"); P.black(el.classList.contains("blackout")); }
      else return;
      e.preventDefault(); if (onAny) onAny();
    });
    el.addEventListener("touchstart", function (e) { tx = e.touches[0].clientX; }, { passive: true });
    el.addEventListener("touchend", function (e) { if (tx == null) return; var dx = e.changedTouches[0].clientX - tx; if (Math.abs(dx) > 50) { if (dx < 0) P.next(); else P.prev(); if (onAny) onAny(); } tx = null; });
  }
  function fullscreen(node) {
    var d = document;
    if (d.fullscreenElement || d.webkitFullscreenElement) { try { var x = (d.exitFullscreen || d.webkitExitFullscreen).call(d); if (x && x.catch) x.catch(function () {}); } catch (e) {} return; }
    var f = node.requestFullscreen || node.webkitRequestFullscreen;
    if (f) try { var r = f.call(node); if (r && r.catch) r.catch(function () {}); } catch (e) {}
  }

  root.RBCPresent = { fitAll: fitAll, buildDeck: buildDeck, renderSlide: renderSlide, Player: Player, injectCss: injectCss, printDeck: printDeck, offlineHtml: offlineHtml, bindKeys: bindKeys, fullscreen: fullscreen, yearsIn: yearsIn, pujaTypes: pujaTypes, DECKS: DECKS, CAT: CAT, bn: bn, money: money };
})(typeof window !== "undefined" ? window : this);
