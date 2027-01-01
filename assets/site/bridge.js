// অ্যাপের ভেতরের ওয়েব পাতায় বসে: ডাউনলোড, শেয়ার ও নতুন ট্যাব, যেগুলো WebView নিজে পারে না।
// একই পাতায় একাধিকবার চললেও ক্ষতি নেই।
(function () {
  if (window.__rbcBridge || !window.RbcApp) return;
  window.__rbcBridge = true;
  var send = function (type, data) {
    window.RbcApp.postMessage(JSON.stringify({ id: "", type: type, data: data || null }));
  };

  // ---- ফাইল: টুকরো টুকরো করে অ্যাপে যায় ----
  var CHUNK = 768 * 1024; // ৩ এর গুণিতক, তাই base64 টুকরোগুলো আলাদাভাবে পড়া যায়
  var seq = 0;
  var toBase64 = function (blob) {
    return new Promise(function (resolve, reject) {
      var r = new FileReader();
      r.onload = function () { resolve(String(r.result).split(",")[1] || ""); };
      r.onerror = function () { reject(r.error); };
      r.readAsDataURL(blob);
    });
  };
  var sendFile = async function (blob, name, share, text) {
    var key = Date.now() + "-" + ++seq;
    var total = Math.max(1, Math.ceil(blob.size / CHUNK));
    for (var i = 0; i < total; i++) {
      var part = await toBase64(blob.slice(i * CHUNK, (i + 1) * CHUNK));
      send("file", { key: key, index: i, total: total, size: blob.size, name: name || "file", mime: blob.type || "", share: !!share, text: text || "", part: part });
    }
  };

  // blob: ঠিকানা ডাউনলোডের সাথে সাথে বাতিল হতে পারে, তাই ফাইলটি মনে রাখা
  var blobs = new Map();
  var make = URL.createObjectURL.bind(URL);
  var drop = URL.revokeObjectURL.bind(URL);
  URL.createObjectURL = function (obj) {
    var url = make(obj);
    if (obj instanceof Blob) blobs.set(url, obj);
    return url;
  };
  URL.revokeObjectURL = function (url) {
    setTimeout(function () { blobs.delete(url); }, 1000);
    drop(url);
  };
  var getBlob = async function (href) {
    return blobs.get(href) || (await (await fetch(href)).blob());
  };

  /** ডাউনলোডের লিংক হলে অ্যাপকে দেয় এবং true ফেরায়। */
  var takeDownload = function (a) {
    var href = a.href || "";
    if (!/^(blob|data):/i.test(href)) return false;
    getBlob(href).then(function (b) { return sendFile(b, a.download, false); }).catch(function () { send("notice", "ফাইলটি ডাউনলোড করা যায়নি"); });
    return true;
  };
  var click = HTMLAnchorElement.prototype.click;
  HTMLAnchorElement.prototype.click = function () {
    if (takeDownload(this)) return;
    if (this.target === "_blank") this.target = "_self";
    click.call(this);
  };
  document.addEventListener("click", function (e) {
    var a = e.target && e.target.closest ? e.target.closest("a[href]") : null;
    if (!a) return;
    if (takeDownload(a)) { e.preventDefault(); e.stopImmediatePropagation(); return; }
    if (a.target === "_blank") a.target = "_self"; // নতুন ট্যাব নেই: একই পাতায়, বাইরের সাইট অ্যাপ নিজে বাইরে খোলে
  }, true);
  window.open = function (url) {
    if (url) window.location.href = new URL(url, window.location.href).href;
    return window;
  };

  // ---- শেয়ার ----
  var define = function (name, value) {
    try { Object.defineProperty(navigator, name, { value: value, configurable: true }); } catch (e) { /* আগেই আছে */ }
  };
  define("canShare", function () { return true; });
  define("share", async function (d) {
    d = d || {};
    var file = d.files && d.files[0];
    if (file) return sendFile(file, file.name, true, d.text || d.title);
    send("share", { text: [d.text || d.title, d.url].filter(Boolean).join("\n") });
  });
  window.print = function () { send("notice", "অ্যাপ থেকে সরাসরি প্রিন্ট হয় না। PDF বা ছবি ডাউনলোড করে প্রিন্ট করুন।"); };

  // ---- স্ট্যাটাস বারের রং পাতার সাথে মেলানো ----
  var last = "";
  var paint = function () {
    var metas = [].slice.call(document.querySelectorAll('meta[name="theme-color"]'));
    var m = metas.filter(function (x) { return !x.media || matchMedia(x.media).matches; })[0];
    var c = m ? m.content : "";
    if (c && c !== last) send("color", (last = c));
  };
  var start = function () {
    paint();
    if (document.head) new MutationObserver(paint).observe(document.head, { childList: true, subtree: true, attributes: true, attributeFilter: ["content"] });
  };
  if (document.readyState === "loading") document.addEventListener("DOMContentLoaded", start);
  else start();
})();
