// Canonical JSON (RFC 8785) + a from-scratch SHA-256.
//
// The ledger's content-addressing (op ids, version hashes) rests on a stable,
// dependency-free canonical serialization and its hash. This is the Moonbit
// port of core/src/canonical.rs — pure data in, pure data out, no effect.

// --- u32 arithmetic ----------------------------------------------------------------
// Moonbit Int is arbitrary-precision; we model u32 by masking to [0, 2^32) after
// every operation. Masked values are non-negative, so `>>` is a logical shift.

let mask32 : Int = (1 << 32) - 1

fn u32_add(a : Int, b : Int) -> Int {
  (a + b) & mask32
}

fn u32_rot_right(x : Int, n : Int) -> Int {
  ((x >> n) | (x << (32 - n))) & mask32
}

fn u32_wrap(x : Int) -> Int {
  x & mask32
}

// --- SHA-256 ------------------------------------------------------------------------
// Grounded on FIPS 180-4. 64 round constants.

fn sha256_k() -> Array[Int] {
  [
    0x428a2f98, 0x71374491, 0xb5c0fbcf, 0xe9b5dba5, 0x3956c25b, 0x59f111f1,
    0x923f82a4, 0xab1c5ed5, 0xd807aa98, 0x12835b01, 0x243185be, 0x550c7dc3,
    0x72be5d74, 0x80deb1fe, 0x9bdc06a7, 0xc19bf174, 0xe49b69c1, 0xefbe4786,
    0x0fc19dc6, 0x240ca1cc, 0x2de92c6f, 0x4a7484aa, 0x5cb0a9dc, 0x76f988da,
    0x983e5152, 0xa831c66d, 0xb00327c8, 0xbf597fc7, 0xc6e00bf3, 0xd5a79147,
    0x06ca6351, 0x14292967, 0x27b70a85, 0x2e1b2138, 0x4d2c6dfc, 0x53380d13,
    0x650a7354, 0x766a0abb, 0x81c2c92e, 0x92722c85, 0xa2bfe8a1, 0xa81a664b,
    0xc24b8b70, 0xc76c51a3, 0xd192e819, 0xd6990624, 0xf40e3585, 0x106aa070,
    0x19a4c116, 0x1e376c08, 0x2748774c, 0x34b0bcb5, 0x391c0cb3, 0x4ed8aa4a,
    0x5b9cca4f, 0x682e6ff3, 0x748f82ee, 0x78a5636f, 0x84c87814, 0x8cc70208,
    0x90befffa, 0xa4506ceb, 0xbef9a3f7, 0xc67178f2,
  ]
}

fn sha256_iv() -> Array[Int] {
  [
    0x6a09e667, 0xbb67ae85, 0x3c6ef372, 0xa54ff53a, 0x510e527f, 0x9b05688c,
    0x1f83d9ab, 0x5be0cd19,
  ]
}

/// SHA-256 of the given bytes, returned as a 64-hex-char lowercase string.
pub fn sha256(data : Bytes) -> String {
  let k = sha256_k()
  let mut hh = sha256_iv()

  // padding: append 0x80, then 0x00 until length ≡ 56 (mod 64), then 64-bit big-endian bit length
  let orig_bit_len = data.length() * 8
  let mut padded = data.to_array()
  padded.push(0x80)
  while (padded.length() + 8) % 64 != 0 {
    padded.push(0x00)
  }
  // 64-bit big-endian length — high 32 bits are zero for any realistic payload
  padded.push((orig_bit_len >> 56).to_byte())
  padded.push((orig_bit_len >> 48).to_byte())
  padded.push((orig_bit_len >> 40).to_byte())
  padded.push((orig_bit_len >> 32).to_byte())
  padded.push((orig_bit_len >> 24).to_byte())
  padded.push((orig_bit_len >> 16).to_byte())
  padded.push((orig_bit_len >> 8).to_byte())
  padded.push(orig_bit_len.to_byte())

  let mut pos = 0
  while pos < padded.length() {
    let w = Array::make(64, 0)
    for i = 0; i < 16; i = i + 1 {
      let base = pos + i * 4
      let b0 = padded[base].to_int() << 24
      let b1 = padded[base + 1].to_int() << 16
      let b2 = padded[base + 2].to_int() << 8
      let b3 = padded[base + 3].to_int()
      w[i] = u32_wrap(b0 | b1 | b2 | b3)
    }
    for i = 16; i < 64; i = i + 1 {
      let s0 = u32_rot_right(w[i - 15], 7) ^ u32_rot_right(w[i - 15], 18) ^ (w[i - 15] >> 3)
      let s1 = u32_rot_right(w[i - 2], 17) ^ u32_rot_right(w[i - 2], 19) ^ (w[i - 2] >> 10)
      w[i] = u32_add(u32_add(u32_add(w[i - 16], s0), w[i - 7]), s1)
    }
    let a = hh[0]
    let b = hh[1]
    let c = hh[2]
    let d = hh[3]
    let e = hh[4]
    let f = hh[5]
    let g = hh[6]
    let hv = hh[7]
    let mut aa = a
    let mut bb = b
    let mut cc = c
    let mut dd = d
    let mut ee = e
    let mut ff = f
    let mut gg = g
    let mut hhv = hv
    for i = 0; i < 64; i = i + 1 {
      let s1 = u32_rot_right(ee, 6) ^ u32_rot_right(ee, 11) ^ u32_rot_right(ee, 25)
      let ch = (ee & ff) ^ (ee.lnot() & gg)
      let t1 = u32_add(u32_add(u32_add(u32_add(hhv, s1), ch), k[i]), w[i])
      let s0 = u32_rot_right(aa, 2) ^ u32_rot_right(aa, 13) ^ u32_rot_right(aa, 22)
      let maj = (aa & bb) ^ (aa & cc) ^ (bb & cc)
      let t2 = u32_add(s0, maj)
      hhv = gg
      gg = ff
      ff = ee
      ee = u32_add(dd, t1)
      dd = cc
      cc = bb
      bb = aa
      aa = u32_add(t1, t2)
    }
    hh.set(0, u32_add(hh[0], aa))
    hh.set(1, u32_add(hh[1], bb))
    hh.set(2, u32_add(hh[2], cc))
    hh.set(3, u32_add(hh[3], dd))
    hh.set(4, u32_add(hh[4], ee))
    hh.set(5, u32_add(hh[5], ff))
    hh.set(6, u32_add(hh[6], gg))
    hh.set(7, u32_add(hh[7], hhv))
    pos = pos + 64
  }

  let buf = StringBuilder::new()
  for i = 0; i < 8; i = i + 1 {
    let v = hh[i]
    for shift = 24; shift >= 0; shift = shift - 8 {
      let nibble = (v >> shift) & 0xFF
      let hi = nibble >> 4
      let lo = nibble & 0xF
      buf.write_char(hex_char(hi))
      buf.write_char(hex_char(lo))
    }
  }
  buf.to_string()
}

fn hex_val(c : Char) -> Int {
  if c >= '0' && c <= '9' { c.to_int() - 48 }
  else if c >= 'a' && c <= 'f' { c.to_int() - 87 }
  else if c >= 'A' && c <= 'F' { c.to_int() - 55 }
  else { 0 }
}

fn hex_char(n : Int) -> Char {
  if n < 10 {
    Char::from_int(48 + n)  // '0'
  } else {
    Char::from_int(87 + n)  // 'a' - 10
  }
}

pub fn sha256_str(s : String) -> String {
  sha256(Bytes::from_array(s.to_array().map(fn(c : Char) { c.to_int().to_byte() })))
}

// --- Json ---------------------------------------------------------------------------
// The closed JSON value type. Floats are unrepresentable by construction — the
// parser rejects any fractional/exponential number, matching the ledger's
// integers-only payload law.

pub enum Json {
  JNull
  JBool(Bool)
  JInt(Int)
  JString(String)
  JArray(Array[Json])
  JObject(@sorted_map.SortedMap[String, Json])
} derive(Debug)

/// Canonical RFC 8785 serialization. Object keys are sorted (SortedMap), strings
/// escape control chars as \\uXXXX, no whitespace, no float forms.
pub fn serialize(json : Json) -> String {
  let buf = StringBuilder::new()
  write_canonical(json, buf)
  buf.to_string()
}

fn write_canonical(json : Json, buf : StringBuilder) -> Unit {
  match json {
    JNull => buf.write_string("null")
    JBool(true) => buf.write_string("true")
    JBool(false) => buf.write_string("false")
    JInt(i) => buf.write_string(i.to_string())
    JString(s) => {
      buf.write_char('"')
      let chars = s.to_array()
      for i = 0; i < chars.length(); i = i + 1 {
        let c = chars[i]
        if c == '"' {
          buf.write_string("\\\"")
        } else if c == '\\' {
          buf.write_string("\\\\")
        } else if c == '\n' {
          buf.write_string("\\n")
        } else if c == '\r' {
          buf.write_string("\\r")
        } else if c == '\t' {
          buf.write_string("\\t")
        } else if c.to_int() < 0x20 {
          buf.write_string("\\u00")
          let n = c.to_int()
          buf.write_char(hex_char(n >> 4))
          buf.write_char(hex_char(n & 0xF))
        } else {
          buf.write_char(c)
        }
      }
      buf.write_char('"')
    }
    JArray(arr) => {
      buf.write_char('[')
      for i = 0; i < arr.length(); i = i + 1 {
        if i > 0 { buf.write_char(',') }
        write_canonical(arr[i], buf)
      }
      buf.write_char(']')
    }
    JObject(obj) => {
      buf.write_char('{')
      let pairs = obj.to_array()
      for i = 0; i < pairs.length(); i = i + 1 {
        if i > 0 { buf.write_char(',') }
        let key = pairs[i].0
        let val = pairs[i].1
        write_canonical(JString(key), buf)
        buf.write_char(':')
        write_canonical(val, buf)
      }
      buf.write_char('}')
    }
  }
}

/// Parse a canonical JSON string. Rejects floats by construction.
pub fn parse(s : String) -> Result[Json, String] {
  let chars = s.to_array()
  let mut pos = 0
  fn skip_ws(chars : Array[Char], pos : Int) -> Int {
    let mut p = pos
    while p < chars.length() {
      let c = chars[p]
      if c == ' ' || c == '\t' || c == '\n' || c == '\r' {
        p = p + 1
      } else {
        break
      }
    }
    p
  }
  fn parse_value(chars : Array[Char], pos : Int) -> Result[(Json, Int), String] {
    let p = skip_ws(chars, pos)
    if p >= chars.length() {
      return Err("unexpected end")
    }
    let c = chars[p]
    if c == '"' {
      parse_string_val(chars, p)
    } else if c == '{' {
      parse_object(chars, p)
    } else if c == '[' {
      parse_array(chars, p, 0)
    } else if c == 't' {
      parse_literal(chars, p, "true", JBool(true))
    } else if c == 'f' {
      parse_literal(chars, p, "false", JBool(false))
    } else if c == 'n' {
      parse_literal(chars, p, "null", JNull)
    } else if c == '-' || (c >= '0' && c <= '9') {
      parse_number(chars, p)
    } else {
      Err("unexpected token \{c} at \{p}")
    }
  }
  fn match_at(chars : Array[Char], p : Int, lit : String) -> Bool {
    let lc = lit.to_array()
    if p + lc.length() > chars.length() {
      return false
    }
    for i = 0; i < lc.length(); i = i + 1 {
      if chars[p + i] != lc[i] { return false }
    }
    true
  }
  fn parse_literal(chars, p, lit, val) {
    if match_at(chars, p, lit) {
      Ok((val, p + lit.length()))
    } else {
      Err("expected \{lit}")
    }
  }
  fn parse_string_val(chars : Array[Char], p : Int) -> Result[(Json, Int), String] {
    // assumes chars[p] == '"'
    let mut q = p + 1
    let acc = StringBuilder::new()
    let mut done = false
    while q < chars.length() && !done {
      let c = chars[q]
      if c == '"' {
        done = true
      } else if c == '\\' {
        q = q + 1
        if q >= chars.length() { return Err("truncated escape") }
        let e = chars[q]
        if e == '"' { acc.write_char('"') }
        else if e == '\\' { acc.write_char('\\') }
        else if e == '/' { acc.write_char('/') }
        else if e == 'n' { acc.write_char('\n') }
        else if e == 'r' { acc.write_char('\r') }
        else if e == 't' { acc.write_char('\t') }
        else if e == 'b' { acc.write_char('\u{8}') }
        else if e == 'f' { acc.write_char('\u{c}') }
        else if e == 'u' {
          q = q + 4
          if q >= chars.length() { return Err("truncated \\u") }
          // re-read the 4 hex chars we stepped over
          let code = hex_val(chars[q - 3]) * 4096 + hex_val(chars[q - 2]) * 256 + hex_val(chars[q - 1]) * 16 + hex_val(chars[q])
          acc.write_char(Char::from_int(code))
        } else { return Err("bad escape") }
      } else {
        acc.write_char(c)
      }
      q = q + 1
    }
    if !done { return Err("unclosed string") }
    Ok((JString(acc.to_string()), q))
  }
  fn parse_number(chars : Array[Char], p : Int) -> Result[(Json, Int), String] {
    let mut q = p
    if q < chars.length() && chars[q] == '-' { q = q + 1 }
    let mut has_digits = false
    while q < chars.length() && chars[q] >= '0' && chars[q] <= '9' {
      has_digits = true
      q = q + 1
    }
    if !has_digits { return Err("expected digits") }
    if q < chars.length() && (chars[q] == '.' || chars[q] == 'e' || chars[q] == 'E') {
      return Err("floats are rejected")
    }
    let num_str = chars[p:q].iter().collect()
    let val = Int::from_string(num_str) or { return Err("bad number") }
    Ok((JInt(val), q))
  }
  fn parse_array(chars, p, _depth) {
    // assumes chars[p] == '['
    let mut q = p + 1
    let arr = Array::new()
    let mut first = true
    let mut done = false
    while q < chars.length() && !done {
      q = skip_ws(chars, q)
      if q < chars.length() && chars[q] == ']' {
        done = true
        q = q + 1
      } else {
        if !first {
          if !(q < chars.length() && chars[q] == ',') {
            return Err("expected ',' or ']'")
          }
          q = q + 1
          q = skip_ws(chars, q)
        }
        let res = parse_value(chars, q)?
        arr.push(res.0)
        q = res.1
        first = false
      }
    }
    if !done { return Err("unclosed array") }
    Ok((JArray(arr), q))
  }
  fn parse_object(chars, p) {
    // assumes chars[p] == '{'
    let mut q = p + 1
    let map = @sorted_map.SortedMap[String, Json]([])
    let mut first = true
    let mut done = false
    while q < chars.length() && !done {
      q = skip_ws(chars, q)
      if q < chars.length() && chars[q] == '}' {
        done = true
        q = q + 1
      } else {
        if !first {
          if !(q < chars.length() && chars[q] == ',') {
            return Err("expected ',' or '}'")
          }
          q = q + 1
          q = skip_ws(chars, q)
        }
        let key_res = parse_value(chars, q)?
        let key = match key_res.0 {
          JString(s) => s
          _ => return Err("key must be string")
        }
        q = key_res.1
        q = skip_ws(chars, q)
        if !(q < chars.length() && chars[q] == ':') {
          return Err("expected ':'")
        }
        q = q + 1
        let val_res = parse_value(chars, q)?
        map.set(key, val_res.0)
        q = val_res.1
        first = false
      }
    }
    if !done { return Err("unclosed object") }
    Ok((JObject(map), q))
  }

  let res = parse_value(chars, pos)?
  Ok(res.0)
}
