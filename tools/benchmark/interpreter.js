// Work typical of web pages, used to compare SpiderMonkey's interpreters.
function time(name, run) {
  run();
  let best = Infinity;
  for (let i = 0; i < 5; i++) { const start = dateNow(); run(); best = Math.min(best, dateNow() - start); }
  print(name.padEnd(12) + best.toFixed(0).padStart(7) + " ms");
}
time("objects", () => { class P { constructor(x, y) { this.x = x; this.y = y; } add(o) { return new P(this.x + o.x, this.y + o.y); } }
  let p = new P(0, 0); const q = new P(1, 2); for (let i = 0; i < 400000; i++) p = p.add(q); return p.x; });
time("closures", () => { const a = Array.from({ length: 1000 }, (_, i) => i); let s = 0;
  for (let i = 0; i < 150; i++) s += a.map(x => x * 2).filter(x => x % 3).reduce((x, y) => x + y, 0); return s; });
time("hashing", () => { let h = 0x811c9dc5; for (let i = 0; i < 1500000; i++) { h ^= i & 255; h = Math.imul(h, 0x01000193) >>> 0; h = (h << 5 | h >>> 27) >>> 0; } return h; });
time("strings", () => { let n = 0; for (let i = 0; i < 60000; i++) { const s = "item-" + i; n += s.split("-")[1].length + s.indexOf("9") + s.charCodeAt(3); } return n; });
time("maps", () => { const m = new Map(); for (let i = 0; i < 100000; i++) m.set("k" + (i % 5000), i); let s = 0; for (const [, v] of m) s += v; return s; });
time("bytecode vm", () => { const code = [0, 1, 2, 3, 1, 2, 4]; const ops = [s => s.push(1), s => s.push(s[s.length - 1] + 3), s => { const b = s.pop(); s[s.length - 1] ^= b; }, s => s.push(7), s => { s.length = 1; }];
  const st = [0]; for (let i = 0; i < 60000; i++) for (const c of code) { ops[c](st); if (st.length === 0) st.push(0); } return st[0]; });
time("regexp", () => { let n = 0; const re = /(\w+)@(\w+)\.com/; for (let i = 0; i < 20000; i++) if (re.test("hello user" + i + "@example.com bye")) n++; return n; });
time("json", () => { const o = { a: Array.from({ length: 2000 }, (_, i) => ({ id: i, name: "n" + i })) }; let n = 0; for (let i = 0; i < 20; i++) n += JSON.parse(JSON.stringify(o)).a.length; return n; });
