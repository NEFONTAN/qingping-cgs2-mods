//! qpbuild PROGRAM ADDON OUT [TIME]: the screens pack, built on the device itself from the program on it, so an
//! update needs no computer and no screen of the maker is ever published. It does what mods/screens.py does: the
//! factory screens are taken out of the program, our edits applied (ADDON/patches), our screens (ADDON/qml/Mods)
//! and Russian texts (ADDON/translations.tsv) added. TIME (ms) fixes the date in the pack, for comparing.
//! qpbuild verify FILE SIGNATURE: whether FILE was signed with the key of the add-on's releases.
use std::collections::{BTreeMap, HashMap};
use std::fs;
use std::process::exit;

/// Qt resource tables inside QingSnow2App 4.5.6_0182 and _0175: file offsets of (tree, names, data), version
const BUNDLES: [(usize, usize, usize, u16); 2] =
    [(0x228910, 0x22A254, 0x22C65E, 3), (0x3A9BC1, 0x3A9AF1, 0x3A9C87, 3)];
/// 4.5.6_0181 is another build: its program's size and tables
const SIZE_0181: usize = 5_995_864;
const BUNDLES_0181: [(usize, usize, usize, u16); 2] =
    [(0x22F768, 0x2310AC, 0x2334B6, 3), (0x3B6248, 0x3B6144, 0x3B633A, 3)];
const DIRECTORY: u16 = 0x02;
const COMPRESSED: u16 = 0x01;

fn fail(what: &str) -> ! {
    eprintln!("qpbuild: {what}");
    exit(1)
}

fn read(path: &str) -> Vec<u8> {
    fs::read(path).unwrap_or_else(|e| fail(&format!("cannot read {path}: {e}")))
}

fn be16(b: &[u8], at: usize) -> u16 {
    u16::from_be_bytes([b[at], b[at + 1]])
}

fn be32(b: &[u8], at: usize) -> u32 {
    u32::from_be_bytes([b[at], b[at + 1], b[at + 2], b[at + 3]])
}

// ---------------------------------------------------------------- the program's resources

/// resource path -> (flags, where its data starts) for every file of a bundle; a later bundle wins
fn walk(app: &[u8], bundle: (usize, usize, usize, u16), node: usize, path: &str, out: &mut HashMap<String, (u16, usize)>) {
    let (tree, names, data, version) = bundle;
    let step = if version >= 2 { 22 } else { 14 };
    let at = tree + node * step;
    let flags = be16(app, at + 4);
    if flags & DIRECTORY == 0 {
        out.insert(path.to_string(), (flags, data + be32(app, at + 10) as usize));
        return;
    }
    let (count, first) = (be32(app, at + 6) as usize, be32(app, at + 10) as usize);
    for child in first..first + count {
        let name_at = names + be32(app, tree + child * step) as usize;
        let length = be16(app, name_at) as usize;
        let units: Vec<u16> = (0..length).map(|i| be16(app, name_at + 6 + 2 * i)).collect();
        let name = String::from_utf16_lossy(&units);
        let child_path = if path.is_empty() { name } else { format!("{path}/{name}") };
        walk(app, bundle, child, &child_path, out);
    }
}

fn content(app: &[u8], files: &HashMap<String, (u16, usize)>, path: &str) -> Vec<u8> {
    let Some(&(flags, start)) = files.get(path) else {
        fail(&format!("the program has no {path}: another firmware"))
    };
    let size = be32(app, start) as usize;
    let raw = &app[start + 4..start + 4 + size];
    if flags & COMPRESSED != 0 {
        inflate(&raw[4..])
    } else {
        raw.to_vec()
    }
}

// ---------------------------------------------------------------- zlib (RFC 1950/1951)

struct Bits<'a> {
    data: &'a [u8],
    pos: usize,
    buffer: u32,
    count: u32,
}

impl Bits<'_> {
    fn take(&mut self, n: u32) -> u32 {
        while self.count < n {
            let byte = *self.data.get(self.pos).unwrap_or_else(|| fail("cut off compressed data"));
            self.buffer |= (byte as u32) << self.count;
            self.pos += 1;
            self.count += 8;
        }
        let value = self.buffer & ((1u32 << n) - 1);
        self.buffer >>= n;
        self.count -= n;
        value
    }
}

/// canonical Huffman code: how many codes of each length, and the symbols in code order
struct Code {
    count: [u16; 16],
    symbol: Vec<u16>,
}

fn code(lengths: &[u8]) -> Code {
    let mut count = [0u16; 16];
    for &l in lengths {
        count[l as usize] += 1;
    }
    count[0] = 0;
    let mut start = [0u16; 16];
    for l in 1..16 {
        start[l] = start[l - 1] + count[l - 1];
    }
    let mut symbol = vec![0u16; lengths.len()];
    for (s, &l) in lengths.iter().enumerate() {
        if l != 0 {
            symbol[start[l as usize] as usize] = s as u16;
            start[l as usize] += 1;
        }
    }
    Code { count, symbol }
}

fn decode(bits: &mut Bits, code: &Code) -> u16 {
    let (mut value, mut first, mut index) = (0i32, 0i32, 0i32);
    for length in 1..16 {
        value |= bits.take(1) as i32;
        let count = code.count[length] as i32;
        if value - count < first {
            return code.symbol[(index + value - first) as usize];
        }
        index += count;
        first = (first + count) << 1;
        value <<= 1;
    }
    fail("bad compressed data")
}

const LENGTH_BASE: [u16; 29] = [3, 4, 5, 6, 7, 8, 9, 10, 11, 13, 15, 17, 19, 23, 27, 31, 35, 43, 51, 59, 67, 83, 99,
    115, 131, 163, 195, 227, 258];
const LENGTH_EXTRA: [u8; 29] = [0, 0, 0, 0, 0, 0, 0, 0, 1, 1, 1, 1, 2, 2, 2, 2, 3, 3, 3, 3, 4, 4, 4, 4, 5, 5, 5, 5, 0];
const DIST_BASE: [u16; 30] = [1, 2, 3, 4, 5, 7, 9, 13, 17, 25, 33, 49, 65, 97, 129, 193, 257, 385, 513, 769, 1025,
    1537, 2049, 3073, 4097, 6145, 8193, 12289, 16385, 24577];
const DIST_EXTRA: [u8; 30] = [0, 0, 0, 0, 1, 1, 2, 2, 3, 3, 4, 4, 5, 5, 6, 6, 7, 7, 8, 8, 9, 9, 10, 10, 11, 11, 12, 12,
    13, 13];

fn inflate(zlib: &[u8]) -> Vec<u8> {
    let mut bits = Bits { data: &zlib[2..], pos: 0, buffer: 0, count: 0 };
    let mut out = Vec::new();
    loop {
        let last = bits.take(1);
        match bits.take(2) {
            0 => {
                bits.buffer = 0;
                bits.count = 0;
                let at = bits.pos;
                let length = bits.data[at] as usize | (bits.data[at + 1] as usize) << 8;
                out.extend_from_slice(&bits.data[at + 4..at + 4 + length]);
                bits.pos = at + 4 + length;
            }
            kind @ (1 | 2) => {
                let (literals, distances) = if kind == 1 {
                    let mut l = [8u8; 288];
                    l[144..256].fill(9);
                    l[256..280].fill(7);
                    (code(&l), code(&[5u8; 30]))
                } else {
                    let n_lit = bits.take(5) as usize + 257;
                    let n_dist = bits.take(5) as usize + 1;
                    let n_code = bits.take(4) as usize + 4;
                    let order = [16, 17, 18, 0, 8, 7, 9, 6, 10, 5, 11, 4, 12, 3, 13, 2, 14, 1, 15];
                    let mut l = [0u8; 19];
                    for &i in order.iter().take(n_code) {
                        l[i] = bits.take(3) as u8;
                    }
                    let lengths_code = code(&l);
                    let mut all = Vec::with_capacity(n_lit + n_dist);
                    while all.len() < n_lit + n_dist {
                        match decode(&mut bits, &lengths_code) {
                            s @ 0..=15 => all.push(s as u8),
                            16 => {
                                let previous = *all.last().unwrap_or_else(|| fail("bad compressed data"));
                                for _ in 0..3 + bits.take(2) {
                                    all.push(previous);
                                }
                            }
                            17 => all.extend(std::iter::repeat(0).take(3 + bits.take(3) as usize)),
                            _ => all.extend(std::iter::repeat(0).take(11 + bits.take(7) as usize)),
                        }
                    }
                    (code(&all[..n_lit]), code(&all[n_lit..]))
                };
                loop {
                    let s = decode(&mut bits, &literals);
                    if s < 256 {
                        out.push(s as u8);
                    } else if s == 256 {
                        break;
                    } else {
                        let i = s as usize - 257;
                        let length = LENGTH_BASE[i] as usize + bits.take(LENGTH_EXTRA[i] as u32) as usize;
                        let d = decode(&mut bits, &distances) as usize;
                        let back = DIST_BASE[d] as usize + bits.take(DIST_EXTRA[d] as u32) as usize;
                        let from = out.len().checked_sub(back).unwrap_or_else(|| fail("bad compressed data"));
                        for k in 0..length {
                            out.push(out[from + k]);
                        }
                    }
                }
            }
            _ => fail("bad compressed data"),
        }
        if last == 1 {
            return out;
        }
    }
}

// ---------------------------------------------------------------- SHA-256

fn sha256(data: &[u8]) -> String {
    digest(data).iter().map(|b| format!("{b:02x}")).collect()
}

fn digest(data: &[u8]) -> [u8; 32] {
    const K: [u32; 64] = [0x428a2f98, 0x71374491, 0xb5c0fbcf, 0xe9b5dba5, 0x3956c25b, 0x59f111f1, 0x923f82a4,
        0xab1c5ed5, 0xd807aa98, 0x12835b01, 0x243185be, 0x550c7dc3, 0x72be5d74, 0x80deb1fe, 0x9bdc06a7, 0xc19bf174,
        0xe49b69c1, 0xefbe4786, 0x0fc19dc6, 0x240ca1cc, 0x2de92c6f, 0x4a7484aa, 0x5cb0a9dc, 0x76f988da, 0x983e5152,
        0xa831c66d, 0xb00327c8, 0xbf597fc7, 0xc6e00bf3, 0xd5a79147, 0x06ca6351, 0x14292967, 0x27b70a85, 0x2e1b2138,
        0x4d2c6dfc, 0x53380d13, 0x650a7354, 0x766a0abb, 0x81c2c92e, 0x92722c85, 0xa2bfe8a1, 0xa81a664b, 0xc24b8b70,
        0xc76c51a3, 0xd192e819, 0xd6990624, 0xf40e3585, 0x106aa070, 0x19a4c116, 0x1e376c08, 0x2748774c, 0x34b0bcb5,
        0x391c0cb3, 0x4ed8aa4a, 0x5b9cca4f, 0x682e6ff3, 0x748f82ee, 0x78a5636f, 0x84c87814, 0x8cc70208, 0x90befffa,
        0xa4506ceb, 0xbef9a3f7, 0xc67178f2];
    let mut h: [u32; 8] = [0x6a09e667, 0xbb67ae85, 0x3c6ef372, 0xa54ff53a, 0x510e527f, 0x9b05688c, 0x1f83d9ab,
        0x5be0cd19];
    let mut message = data.to_vec();
    message.push(0x80);
    while message.len() % 64 != 56 {
        message.push(0);
    }
    message.extend_from_slice(&((data.len() as u64) * 8).to_be_bytes());
    for block in message.chunks_exact(64) {
        let mut w = [0u32; 64];
        for i in 0..16 {
            w[i] = be32(block, 4 * i);
        }
        for i in 16..64 {
            let s0 = w[i - 15].rotate_right(7) ^ w[i - 15].rotate_right(18) ^ (w[i - 15] >> 3);
            let s1 = w[i - 2].rotate_right(17) ^ w[i - 2].rotate_right(19) ^ (w[i - 2] >> 10);
            w[i] = w[i - 16].wrapping_add(s0).wrapping_add(w[i - 7]).wrapping_add(s1);
        }
        let [mut a, mut b, mut c, mut d, mut e, mut f, mut g, mut hh] = h;
        for i in 0..64 {
            let s1 = e.rotate_right(6) ^ e.rotate_right(11) ^ e.rotate_right(25);
            let t1 = hh.wrapping_add(s1).wrapping_add((e & f) ^ (!e & g)).wrapping_add(K[i]).wrapping_add(w[i]);
            let s0 = a.rotate_right(2) ^ a.rotate_right(13) ^ a.rotate_right(22);
            let t2 = s0.wrapping_add((a & b) ^ (a & c) ^ (b & c));
            (hh, g, f, e, d, c, b, a) = (g, f, e, d.wrapping_add(t1), c, b, a, t1.wrapping_add(t2));
        }
        for (s, v) in h.iter_mut().zip([a, b, c, d, e, f, g, hh]) {
            *s = s.wrapping_add(v);
        }
    }
    let mut out = [0u8; 32];
    for (bytes, v) in out.chunks_exact_mut(4).zip(h) {
        bytes.copy_from_slice(&v.to_be_bytes());
    }
    out
}

// ---------------------------------------------------------------- release signatures (RSA-2048, PKCS#1 v1.5)

/// the public half of the key releases are signed with (tools/release.py keeps the private one off the device)
const RELEASE_KEY: &str = include_str!("release_key.hex");

/// little-endian limbs of a big-endian number
fn number(bytes: &[u8]) -> Vec<u64> {
    bytes.rchunks(8).map(|chunk| chunk.iter().fold(0, |v, &b| v << 8 | b as u64)).collect()
}

fn at_least(a: &[u64], b: &[u64]) -> bool {
    a.iter().rev().cmp(b.iter().rev()) != std::cmp::Ordering::Less
}

/// a * b mod n: schoolbook product, then the remainder a bit at a time
fn times(a: &[u64], b: &[u64], n: &[u64]) -> Vec<u64> {
    let size = n.len();
    let mut product = vec![0u64; 2 * size];
    for i in 0..size {
        let mut carry = 0u128;
        for j in 0..size {
            let v = a[i] as u128 * b[j] as u128 + product[i + j] as u128 + carry;
            product[i + j] = v as u64;
            carry = v >> 64;
        }
        product[i + size] = carry as u64;
    }
    let modulus: Vec<u64> = n.iter().copied().chain([0]).collect();
    let mut rest = vec![0u64; size + 1];
    for bit in (0..128 * size).rev() {
        let mut carry = product[bit / 64] >> (bit % 64) & 1;
        for limb in rest.iter_mut() {
            (*limb, carry) = (*limb << 1 | carry, *limb >> 63);
        }
        if at_least(&rest, &modulus) {
            let mut borrow = false;
            for (limb, &m) in rest.iter_mut().zip(&modulus) {
                let (v, first) = limb.overflowing_sub(m);
                let (v, second) = v.overflowing_sub(borrow as u64);
                (*limb, borrow) = (v, first || second);
            }
        }
    }
    rest.truncate(size);
    rest
}

fn signed(message: &[u8], signature: &[u8]) -> bool {
    let key = RELEASE_KEY.trim();
    let modulus: Vec<u8> = (0..key.len() / 2)
        .map(|i| u8::from_str_radix(&key[2 * i..2 * i + 2], 16).unwrap_or_else(|_| fail("bad release key")))
        .collect();
    let n = number(&modulus);
    if signature.len() != modulus.len() {
        return false;
    }
    let s = number(signature);
    if at_least(&s, &n) {
        return false;
    }
    let mut power = s.clone(); // s^65537 = s^(2^16) * s
    for _ in 0..16 {
        power = times(&power, &power, &n);
    }
    power = times(&power, &s, &n);
    let shown: Vec<u8> = power.iter().rev().flat_map(|limb| limb.to_be_bytes()).collect();
    const HEADER: [u8; 19] = [0x30, 0x31, 0x30, 0x0d, 0x06, 0x09, 0x60, 0x86, 0x48, 0x01, 0x65, 0x03, 0x04, 0x02,
        0x01, 0x05, 0x00, 0x04, 0x20];
    let mut expected = vec![0u8, 1];
    expected.resize(modulus.len() - HEADER.len() - 32 - 1, 0xff);
    expected.push(0);
    expected.extend_from_slice(&HEADER);
    expected.extend_from_slice(&digest(message));
    shown == expected
}

// ---------------------------------------------------------------- our edits

fn text(bytes: Vec<u8>, what: &str) -> String {
    String::from_utf8(bytes).unwrap_or_else(|_| fail(&format!("{what} is not text")))
}

fn entries(folder: &str) -> Vec<String> {
    let dir = fs::read_dir(folder).unwrap_or_else(|e| fail(&format!("cannot read {folder}: {e}")));
    let mut names: Vec<String> = dir
        .map(|entry| entry.unwrap_or_else(|e| fail(&e.to_string())).file_name().to_string_lossy().into_owned())
        .collect();
    names.sort();
    names
}

/// a patch: "file <path>", "sha256 <of the factory file>", then "@ <first line> <lines removed>" and "+" lines
/// None: the patch is for this screen as another firmware has it
fn patched(app: &[u8], files: &HashMap<String, (u16, usize)>, patch: &str) -> Option<(String, Vec<u8>)> {
    let lines: Vec<&str> = patch.split('\n').collect();
    let target = lines[0].get(5..).unwrap_or_else(|| fail("bad patch"));
    let digest = lines.get(1).and_then(|l| l.get(7..)).unwrap_or_else(|| fail("bad patch"));
    let original = content(app, files, target);
    if sha256(&original) != digest {
        return None;
    }
    let mut hunks: Vec<(usize, usize, Vec<String>)> = Vec::new();
    for line in &lines[2..] {
        if let Some(rest) = line.strip_prefix("@ ") {
            let mut parts = rest.split_whitespace().map(|p| p.parse().unwrap_or_else(|_| fail("bad patch")));
            let (first, count) = (parts.next(), parts.next());
            hunks.push((first.unwrap_or_else(|| fail("bad patch")), count.unwrap_or_else(|| fail("bad patch")), Vec::new()));
        } else if let Some(rest) = line.strip_prefix('+') {
            hunks.last_mut().unwrap_or_else(|| fail("bad patch")).2.push(rest.to_string());
        }
    }
    let source = text(original, target).replace("\r\n", "\n");
    let mut out: Vec<String> = source.split('\n').map(str::to_string).collect();
    for (first, count, new) in hunks.into_iter().rev() {
        let start = (first - 1).min(out.len());
        let end = (start + count).min(out.len());
        out.splice(start..end, new);
    }
    Some((target.to_string(), out.join("\n").into_bytes()))
}

// ---------------------------------------------------------------- Russian texts (.qm)

const QM_MAGIC: [u8; 16] = [0x3c, 0xb8, 0x64, 0x18, 0xca, 0xef, 0x9c, 0x95, 0xcd, 0x21, 0x1c, 0xbf, 0x60, 0xa1,
    0xbd, 0xdd];
type Message = Vec<(u8, Option<Vec<u8>>)>;

fn field<'a>(message: &'a Message, tag: u8) -> &'a [u8] {
    message.iter().find(|f| f.0 == tag).and_then(|f| f.1.as_deref()).unwrap_or(&[])
}

fn elf_hash(data: &[u8]) -> u32 {
    let mut h: u32 = 0;
    for &c in data {
        h = (h << 4).wrapping_add(c as u32);
        let g = h & 0xF000_0000;
        if g != 0 {
            h ^= g >> 24;
        }
        h &= !g;
    }
    h.max(1)
}

fn unescape(s: &str) -> String {
    let mut out = String::new();
    let mut chars = s.chars();
    while let Some(c) = chars.next() {
        if c != '\\' {
            out.push(c);
            continue;
        }
        match chars.next() {
            Some('n') => out.push('\n'),
            Some('t') => out.push('\t'),
            Some(other) => out.push(other),
            None => {}
        }
    }
    out
}

/// the factory translation with our texts replacing or added
fn merge(blob: &[u8], texts: &str) -> Vec<u8> {
    if blob.len() < 16 || blob[..16] != QM_MAGIC {
        fail("the program's translation is not a .qm file");
    }
    let mut sections: Vec<(u8, &[u8])> = Vec::new();
    let mut pos = 16;
    while pos < blob.len() {
        let size = be32(blob, pos + 1) as usize;
        sections.push((blob[pos], &blob[pos + 5..pos + 5 + size]));
        pos += 5 + size;
    }
    let body = sections.iter().find(|s| s.0 == 0x69).unwrap_or_else(|| fail("no messages in .qm")).1;
    let mut messages: Vec<Message> = Vec::new();
    let mut current: Message = Vec::new();
    let mut pos = 0;
    while pos < body.len() {
        let tag = body[pos];
        pos += 1;
        if tag == 1 {
            messages.push(std::mem::take(&mut current));
            continue;
        }
        let size = be32(body, pos);
        pos += 4;
        let real = if size == 0xFFFF_FFFF { 0 } else { size as usize };
        current.push((tag, (size != 0xFFFF_FFFF).then(|| body[pos..pos + real].to_vec())));
        pos += real;
    }

    // (context, source) -> text, in the file's order
    let ours: Vec<((String, String), Vec<u8>)> = texts
        .lines()
        .filter_map(|line| {
            let mut parts = line.split('\t');
            let (context, source, translation) = (parts.next()?, parts.next()?, parts.next()?);
            let wide: Vec<u8> = unescape(translation).encode_utf16().flat_map(u16::to_be_bytes).collect();
            Some(((unescape(context), unescape(source)), wide))
        })
        .collect();
    let mut todo: HashMap<&(String, String), &Vec<u8>> = ours.iter().map(|(k, v)| (k, v)).collect();
    for message in messages.iter_mut() {
        let key = (
            String::from_utf8_lossy(field(message, 7)).into_owned(),
            String::from_utf8_lossy(field(message, 6)).into_owned(),
        );
        if let Some(translation) = todo.remove(&key) {
            for f in message.iter_mut().filter(|f| f.0 == 3) {
                f.1 = Some(translation.clone());
            }
        }
    }
    for (key, _) in &ours {
        if let Some(translation) = todo.remove(key) {
            messages.push(vec![
                (3, Some(translation.clone())),
                (8, Some(Vec::new())),
                (6, Some(key.1.clone().into_bytes())),
                (7, Some(key.0.clone().into_bytes())),
            ]);
        }
    }

    let (mut out_body, mut table) = (Vec::new(), Vec::new());
    for message in &messages {
        let mut key = field(message, 6).to_vec();
        key.extend_from_slice(field(message, 8));
        table.push((elf_hash(&key), out_body.len() as u32));
        for (tag, value) in message {
            out_body.push(*tag);
            match value {
                None => out_body.extend_from_slice(&0xFFFF_FFFFu32.to_be_bytes()),
                Some(v) => {
                    out_body.extend_from_slice(&(v.len() as u32).to_be_bytes());
                    out_body.extend_from_slice(v);
                }
            }
        }
        out_body.push(1);
    }
    table.sort_unstable();
    let hashes: Vec<u8> = table.iter().flat_map(|(h, at)| [h.to_be_bytes(), at.to_be_bytes()].concat()).collect();
    let mut out = QM_MAGIC.to_vec();
    for (tag, payload) in sections {
        let payload: &[u8] = match tag {
            0x42 => &hashes,
            0x69 => &out_body,
            _ => payload,
        };
        out.push(tag);
        out.extend_from_slice(&(payload.len() as u32).to_be_bytes());
        out.extend_from_slice(payload);
    }
    out
}

// ---------------------------------------------------------------- the pack

enum Node {
    Folder(BTreeMap<String, Node>),
    File(Vec<u8>),
}

fn qt_hash(name: &str) -> u32 {
    let mut h: u32 = 0;
    for c in name.chars() {
        h = (h << 4).wrapping_add(c as u32);
        h ^= (h & 0xF000_0000) >> 23;
        h &= 0x0FFF_FFFF;
    }
    h
}

fn insert(folder: &mut BTreeMap<String, Node>, parts: &[&str], data: Vec<u8>) {
    if parts.len() == 1 {
        folder.insert(parts[0].to_string(), Node::File(data));
        return;
    }
    match folder.entry(parts[0].to_string()).or_insert_with(|| Node::Folder(BTreeMap::new())) {
        Node::Folder(inner) => insert(inner, &parts[1..], data),
        Node::File(_) => fail("a file and a folder of one name"),
    }
}

/// Qt resource format, version 2: (tree, names, data)
fn rcc(root: &Node, modified: u64) -> (Vec<u8>, Vec<u8>, Vec<u8>) {
    let (mut tree, mut names, mut data) = (Vec::new(), Vec::new(), Vec::new());
    let mut name_at: HashMap<&str, u32> = HashMap::new();
    let mut order: Vec<(&str, &Node)> = vec![("", root)];
    let mut index = 0;
    while index < order.len() {
        let (name, node) = order[index];
        let at = *name_at.entry(name).or_insert_with(|| {
            let at = names.len() as u32;
            names.extend_from_slice(&(name.chars().count() as u16).to_be_bytes());
            names.extend_from_slice(&qt_hash(name).to_be_bytes());
            names.extend(name.encode_utf16().flat_map(u16::to_be_bytes));
            at
        });
        tree.extend_from_slice(&at.to_be_bytes());
        match node {
            Node::Folder(children) => {
                let mut sorted: Vec<(&str, &Node)> = children.iter().map(|(k, v)| (k.as_str(), v)).collect();
                sorted.sort_by_key(|(k, _)| (qt_hash(k), *k));
                tree.extend_from_slice(&DIRECTORY.to_be_bytes());
                tree.extend_from_slice(&(sorted.len() as u32).to_be_bytes());
                tree.extend_from_slice(&(order.len() as u32).to_be_bytes());
                order.extend(sorted);
            }
            Node::File(content) => {
                tree.extend_from_slice(&[0, 0, 0, 0, 0, 1]);
                tree.extend_from_slice(&(data.len() as u32).to_be_bytes());
                data.extend_from_slice(&(content.len() as u32).to_be_bytes());
                data.extend_from_slice(content);
            }
        }
        tree.extend_from_slice(&modified.to_be_bytes());
        index += 1;
    }
    (tree, names, data)
}

fn main() {
    let args: Vec<String> = std::env::args().collect();
    if args.len() == 4 && args[1] == "verify" {
        if !signed(&read(&args[2]), &read(&args[3])) {
            fail("the signature does not fit: not a release of the add-on");
        }
        return;
    }
    if args.len() < 4 {
        fail("usage: qpbuild PROGRAM ADDON OUT [TIME] | qpbuild verify FILE SIGNATURE");
    }
    let (app, addon, out) = (read(&args[1]), &args[2], &args[3]);
    let modified = match args.get(4) {
        Some(t) => t.parse().unwrap_or_else(|_| fail("bad time")),
        None => std::time::SystemTime::now()
            .duration_since(std::time::UNIX_EPOCH)
            .map_or(0, |d| d.as_millis() as u64),
    };
    if app.len() < 0x400000 {
        fail("this is not the program");
    }
    let mut factory = HashMap::new();
    for bundle in if app.len() == SIZE_0181 { BUNDLES_0181 } else { BUNDLES } {
        walk(&app, bundle, 0, "", &mut factory);
    }

    let mut ours: Vec<(String, Vec<u8>)> = Vec::new();
    // a screen that differs between firmwares has a patch for each: every screen needs one made for this program's
    let mut screens: BTreeMap<String, bool> = BTreeMap::new();
    for entry in entries(&format!("{addon}/patches")) {
        let patch = text(read(&format!("{addon}/patches/{entry}")), &entry);
        let target = patch.split('\n').next().and_then(|l| l.get(5..)).unwrap_or_else(|| fail("bad patch"));
        let fits = screens.entry(target.to_string()).or_insert(false);
        if let Some(screen) = patched(&app, &factory, &patch) {
            *fits = true;
            ours.push(screen);
        }
    }
    if let Some((target, _)) = screens.iter().find(|(_, fits)| !**fits) {
        fail(&format!("{target} differs from the expected firmware, nothing done"));
    }
    for entry in entries(&format!("{addon}/qml/Mods")) {
        let screen = text(read(&format!("{addon}/qml/Mods/{entry}")), &entry).replace("\r\n", "\n");
        ours.push((format!("Mods/{entry}"), screen.into_bytes()));
    }
    let texts = text(read(&format!("{addon}/translations.tsv")), "translations.tsv");
    ours.push(("LANG_RU.qm".to_string(), merge(&content(&app, &factory, "LANG_RU.qm"), &texts)));

    let count = ours.len();
    let mut root = BTreeMap::new();
    for (path, data) in ours {
        insert(&mut root, &path.split('/').collect::<Vec<_>>(), data);
    }
    let (tree, names, data) = rcc(&Node::Folder(root), modified);
    // a pack fits only the build it was made from: 0181 has its own mark
    let mut pack = if app.len() == SIZE_0181 { b"QPM2" } else { b"QPM1" }.to_vec();
    for part in [&tree, &names, &data] {
        pack.extend_from_slice(&(part.len() as u32).to_le_bytes());
    }
    for part in [tree, names, data] {
        pack.extend(part);
    }
    // whole or not at all
    let temporary = format!("{out}.tmp");
    fs::write(&temporary, &pack).unwrap_or_else(|e| fail(&format!("cannot write {temporary}: {e}")));
    fs::rename(&temporary, out).unwrap_or_else(|e| fail(&format!("cannot write {out}: {e}")));
    println!("qpbuild: {count} files, {} bytes", pack.len());
}
