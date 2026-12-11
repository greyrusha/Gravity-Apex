// Minimal read-only XLSX reader: returns { sheetName: { rowNum: { col: value } } }
const fs = require('fs');
const zlib = require('zlib');
module.exports = function readXlsx(path) {
  const buf = fs.readFileSync(path);
  let eocd = -1;
  for (let i = buf.length - 22; i >= 0; i--) if (buf.readUInt32LE(i) === 0x06054b50) { eocd = i; break; }
  const cdCount = buf.readUInt16LE(eocd + 10);
  let p = buf.readUInt32LE(eocd + 16);
  const entries = {};
  for (let n = 0; n < cdCount; n++) {
    const method = buf.readUInt16LE(p + 10), csize = buf.readUInt32LE(p + 20);
    const nlen = buf.readUInt16LE(p + 28), elen = buf.readUInt16LE(p + 30), clen = buf.readUInt16LE(p + 32);
    const lho = buf.readUInt32LE(p + 42);
    entries[buf.toString('utf8', p + 46, p + 46 + nlen)] = { method, csize, lho };
    p += 46 + nlen + elen + clen;
  }
  const read = name => {
    const e = entries[name]; if (!e) return null;
    const nlen = buf.readUInt16LE(e.lho + 26), elen = buf.readUInt16LE(e.lho + 28);
    const data = buf.subarray(e.lho + 30 + nlen + elen, e.lho + 30 + nlen + elen + e.csize);
    return (e.method === 8 ? zlib.inflateRawSync(data) : data).toString('utf8');
  };
  const dec = s => s.replace(/&lt;/g, '<').replace(/&gt;/g, '>').replace(/&quot;/g, '"').replace(/&apos;/g, "'").replace(/&#10;/g, ' ').replace(/&amp;/g, '&');
  const textOf = x => dec((x.match(/<t[^>]*>([\s\S]*?)<\/t>/g) || []).map(t => t.replace(/<t[^>]*>|<\/t>/g, '')).join(''));
  const ss = [];
  const sx = read('xl/sharedStrings.xml');
  if (sx) for (const m of sx.match(/<si>[\s\S]*?<\/si>/g) || []) ss.push(textOf(m));
  const wb = read('xl/workbook.xml'), rels = read('xl/_rels/workbook.xml.rels');
  const relMap = {};
  for (const m of rels.match(/<Relationship [^>]*>/g)) relMap[m.match(/Id="([^"]+)"/)[1]] = m.match(/Target="([^"]+)"/)[1].replace(/^\/?xl\//, '');
  const out = {};
  for (const m of wb.match(/<sheet [^>]*>/g)) {
    const name = dec(m.match(/name="([^"]+)"/)[1]);
    const sh = read('xl/' + relMap[m.match(/r:id="([^"]+)"/)[1]]);
    const rows = {};
    for (const row of sh.match(/<row [^>]*>[\s\S]*?<\/row>/g) || []) {
      const r = +row.match(/ r="(\d+)"/)[1];
      for (const c of row.match(/<c [^>]*\/>|<c [^>]*>[\s\S]*?<\/c>/g) || []) {
        const col = c.match(/ r="([A-Z]+)\d+"/)[1];
        const t = (c.match(/ t="([^"]+)"/) || [])[1];
        let v = (c.match(/<v>([\s\S]*?)<\/v>/) || [])[1];
        if (t === 's') v = ss[+v]; else if (t === 'inlineStr') v = textOf(c); else if (v !== undefined) v = dec(v);
        if (v !== undefined && String(v).trim() !== '') (rows[r] = rows[r] || {})[col] = String(v).replace(/\s+/g, ' ').trim();
      }
    }
    out[name] = rows;
  }
  return out;
};
