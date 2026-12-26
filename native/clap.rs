//! qpclap ASK SAY DIR RING: listens to the microphone from stdin (16 bits, 48000 Hz, four channels: the third is the
//! microphone, not amplified) and does two jobs with it, no sound is kept.
//! Claps: while ASK holds "level=0..2", SAY holds how many times two claps came in a row, and three (three are
//! told apart only with "three=1" in ASK). A tenth of a second is looked at around each sharp sound - how loud it is,
//! how fast it dies, what pitches it is made of - and a small model tells a clap from the rest.
//! While the radio plays (RING, see echo.rs) it is taken out of the sound first. A drum is in the radio too, a clap is
//! not: what is left at a clap is loud beside the radio of that moment.
//! Noise: the number the factory's analyze_noise.sh gets with arecord, sox, grep and three awks each second, by
//! the same rule and into the same files in DIR.
//! qpclap LEVEL --sounds [three] prints a line for each sharp sound (time, the model's numbers, its verdict) and
//! "PAIR time" or "THREE time", qpclap --noise a line for each noise reading, both of the amplified microphone alone;
//! qpclap LEVEL --radio FILE [CHANGE] prints the same heard through the radio, FILE what it played: training and tests.
use std::io::{Read, Write};

mod echo;
mod model;
mod thin;

use thin::{Thin, RATE};

const HOP: usize = 160; // 10 ms at 16000 Hz, what claps are looked at in
const LOOK: usize = 12; // frames of a sound looked at
const FEATURES: usize = 19;

// LEVEL 0, 1, 2: low, medium, high sensitivity: the least loudness of a clap and how sure the model must be
const LOUDEST_NEEDED: [f32; 3] = [4000.0, 3000.0, 2000.0];
const SURE: [f32; 3] = [0.775, 0.6, 0.385];
// all in frames of 10 ms
const GAP: (u64, u64) = (15, 75); // between the two claps
const BEFORE: u64 = 40; // no other loud sound this long before the first
const AFTER: u64 = 35; // a third one this soon: knocking or typing, not claps
const ECHO: u64 = 30; // a much quieter sound this soon is the room answering
const EVEN: u64 = 6; // three claps: how much their gaps may differ, and a quarter of the gap

fn transform(re: &mut [f32; 512], im: &mut [f32; 512]) {
    let mut j = 0;
    for i in 1..512 {
        let mut bit = 256;
        while j & bit != 0 {
            j ^= bit;
            bit >>= 1;
        }
        j |= bit;
        if i < j {
            re.swap(i, j);
            im.swap(i, j);
        }
    }
    let mut length = 2;
    while length <= 512 {
        let angle = -2.0 * std::f32::consts::PI / length as f32;
        let (step_re, step_im) = (angle.cos(), angle.sin());
        for start in (0..512).step_by(length) {
            let (mut w_re, mut w_im) = (1.0f32, 0.0f32);
            for a in start..start + length / 2 {
                let b = a + length / 2;
                let (t_re, t_im) = (re[b] * w_re - im[b] * w_im, re[b] * w_im + im[b] * w_re);
                (re[b], im[b]) = (re[a] - t_re, im[a] - t_im);
                (re[a], im[a]) = (re[a] + t_re, im[a] + t_im);
                (w_re, w_im) = (w_re * step_re - w_im * step_im, w_re * step_im + w_im * step_re);
            }
        }
        length <<= 1;
    }
}

/// Energy of 32 ms in six bands of pitch, the centre of the spectrum and how even it is (noise even, a tone not).
fn bands(x: &[f32]) -> ([f32; 6], f32, f32) {
    let (mut re, mut im) = ([0f32; 512], [0f32; 512]);
    for (i, v) in x.iter().take(512).enumerate() {
        re[i] = *v;
    }
    transform(&mut re, &mut im);
    const EDGES: [f32; 7] = [60.0, 300.0, 1000.0, 2000.0, 3500.0, 5500.0, 8000.0];
    let (mut e, mut sum, mut moment, mut logs, mut n) = ([0f32; 6], 0f32, 0f32, 0f32, 0f32);
    for k in 2..256 {
        let f = k as f32 * 16000.0 / 512.0;
        let p = re[k] * re[k] + im[k] * im[k];
        if let Some(b) = (0..6).find(|&b| f >= EDGES[b] && f < EDGES[b + 1]) {
            e[b] += p;
            sum += p;
            moment += p * f;
            logs += (p + 1.0).ln();
            n += 1.0;
        }
    }
    (e, moment / sum.max(1.0), (logs / n.max(1.0)).exp() / (sum / n.max(1.0) + 1.0))
}

/// How loud the sound is and what the model is told about it.
fn describe(x: &[f32]) -> (f32, [f32; FEATURES]) {
    let env: Vec<f32> = x.chunks(16).map(|c| (c.iter().map(|v| v * v).sum::<f32>() / c.len() as f32).sqrt()).collect();
    let (mut peak, mut top) = (0, 1f32);
    for (i, &v) in env.iter().take(60).enumerate() {
        if v > top {
            (peak, top) = (i, v);
        }
    }
    let from = env.iter().position(|&v| v > 0.2 * top).unwrap_or(0);
    // milliseconds until it stays below a part of its loudest
    let fell = |part: f32| {
        let at = (peak..env.len()).find(|&i| env[i..(i + 5).min(env.len())].iter().all(|&v| v < part * top));
        (at.unwrap_or(env.len()) - peak).min(90) as f32
    };
    let begin = from * 16;
    let cut = |a: usize, b: usize| &x[(begin + a).min(x.len())..(begin + b).min(x.len())];
    let (head, centre, even) = bands(cut(0, 512));
    let (tail, _, _) = bands(cut(512, 1024));
    let rms = |part: &[f32]| (part.iter().map(|v| v * v).sum::<f32>() / part.len().max(1) as f32).sqrt();
    let rise = peak - env.iter().position(|&v| v > 0.05 * top).unwrap_or(0).min(peak);
    let total: f32 = head.iter().sum::<f32>().max(1.0);
    let crossings = cut(0, 512).windows(2).filter(|w| (w[0] >= 0.0) != (w[1] >= 0.0)).count();
    let clipped = cut(0, 1600).iter().filter(|v| v.abs() > 32000.0).count();
    let biggest = cut(0, 512).iter().fold(0f32, |a, v| a.max(v.abs()));
    let power = (cut(0, 512).iter().map(|v| v * v).sum::<f32>() / 512.0).sqrt().max(1.0);
    let mut f = [0f32; FEATURES];
    f[0] = top.ln();
    f[1] = fell(0.3) / 10.0;
    f[2] = fell(0.1) / 10.0;
    f[3] = centre.max(1.0).ln();
    f[4] = (tail.iter().sum::<f32>() / total + 0.01).ln();
    f[5] = (crossings as f32 + 1.0).ln();
    for b in 0..6 {
        f[6 + b] = (head[b] / total).sqrt();
    }
    f[12] = (clipped as f32 + 1.0).ln();
    f[13] = biggest / power;
    f[14] = rise.min(60) as f32 / 10.0;
    f[15] = ((rms(cut(160, 480)) + 1.0) / (rms(cut(0, 160)) + 1.0)).ln();
    f[16] = ((rms(cut(480, 960)) + 1.0) / top).ln();
    f[17] = ((rms(cut(960, 1760)) + 1.0) / top).ln();
    f[18] = even;
    (top, f)
}

/// The sound as a small picture: 12 pitches from 200 to 7500 Hz at 12 moments 8 ms apart, each against the loudest.
fn picture(x: &[f32]) -> Vec<f32> {
    let env: Vec<f32> = x.chunks(16).map(|c| c.iter().map(|v| v * v).sum::<f32>() / 16.0).collect();
    let top = env.iter().take(60).fold(1f32, |a, &v| a.max(v));
    let begin = (env.iter().position(|&v| v > 0.04 * top).unwrap_or(0) * 16).saturating_sub(48);
    let mut all = Vec::with_capacity(144);
    for t in 0..12 {
        let (mut re, mut im) = ([0f32; 512], [0f32; 512]);
        for i in 0..256 {
            let w = 0.5 - 0.5 * (2.0 * std::f32::consts::PI * (i as f32 + 0.5) / 256.0).cos();
            re[i] = x.get(begin + t * 128 + i).copied().unwrap_or(0.0) * w;
        }
        transform(&mut re, &mut im);
        for b in 0..12 {
            let edge = |k: usize| (200.0 * 37.5f32.powf(k as f32 / 12.0) / 31.25) as usize;
            let (from, to) = (edge(b), edge(b + 1).max(edge(b) + 1));
            all.push((from..to).map(|k| re[k] * re[k] + im[k] * im[k]).sum::<f32>());
        }
    }
    let most = all.iter().fold(1f32, |a, &v| a.max(v));
    all.iter().map(|v| (v / most + 1e-5).ln()).collect()
}

/// How loud the sound is, and all that the model wants to know of it.
fn numbers(x: &[f32]) -> (f32, Vec<f32>) {
    let (top, f) = describe(x);
    (top, f.into_iter().chain(picture(x)).collect())
}

/// The model's belief, 0..1, that the sound is a clap.
fn belief(f: &[f32]) -> f32 {
    let z: Vec<f32> = (0..f.len()).map(|i| ((f[i] - model::MEAN[i]) / model::SCALE[i]).clamp(-5.0, 5.0)).collect();
    let mut s = model::BIAS;
    for h in 0..model::HIDDEN {
        let row = &model::INNER[h * z.len()..(h + 1) * z.len()];
        s += model::OUTER[h] * (model::INNER_BIAS[h] + row.iter().zip(&z).map(|(w, v)| w * v).sum::<f32>()).tanh();
    }
    1.0 / (1.0 + (-s).exp())
}

/// Two or three claps in a row among the loud sounds.
struct Pairs {
    level: usize,
    three: bool,                 // three are asked for too: then two are sure only when a third is late
    before: Option<(u64, f32)>,  // the latest loud sound: when, how loud
    first: Option<(u64, f32)>,   // a clap that may be the first
    second: Option<(u64, f32)>,  // the next one, waiting for the quiet after it
    gap: u64,                    // between them
    third: Option<(u64, f32)>,
}

impl Pairs {
    fn sound(&mut self, start: u64, top: f32, sure: f32) {
        if let Some((when, loud)) = self.before {
            if start - when <= ECHO && top < 0.35 * loud {
                return; // the room answering
            }
        }
        let quiet = self.before.map_or(true, |(when, loud)| start - when > BEFORE || loud < 0.2 * top);
        self.before = Some((start, top));
        let clap = top >= LOUDEST_NEEDED[self.level] && sure >= SURE[self.level];
        if let Some((_, loud)) = self.third {
            if top > 0.2 * loud {
                (self.first, self.second, self.third) = (None, None, None); // a fourth one: none of them counts
            }
            return;
        }
        if let Some((second, loud)) = self.second {
            if self.three && clap && (start - second).abs_diff(self.gap) <= EVEN + self.gap / 4 && start - second >= GAP.0 {
                self.third = Some((start, top));
            } else if top > 0.2 * loud {
                (self.first, self.second) = (None, None); // one more, and not like them: none counts
            }
            return;
        }
        match self.first {
            Some((first, _)) if clap && start - first >= GAP.0 && start - first <= GAP.1 => {
                (self.first, self.second, self.gap) = (None, Some((start, top)), start - first);
            }
            _ => self.first = if clap && quiet { Some((start, top)) } else { None },
        }
    }

    /// 2 or 3 once nothing more has followed the last clap, else 0.
    fn heard(&mut self, now: u64) -> u32 {
        if let Some((third, _)) = self.third {
            if now > third + AFTER {
                (self.second, self.third) = (None, None);
                return 3;
            }
        } else if let Some((second, _)) = self.second {
            let wait = if self.three { AFTER.max(self.gap + self.gap / 4 + EVEN) } else { AFTER };
            if now > second + wait {
                self.second = None;
                return 2;
            }
        }
        0
    }
}

/// Two or three claps through the radio, by steps of 5 ms of what is left of the sound and of the radio in it.
struct Through {
    level: usize,
    echo: echo::Echo,
    left: Vec<f32>,
    said: Vec<f32>,
    last: (f32, f32),
    seen: usize, // steps looked at
    floor: f32,
    peak: f32,   // what is left of the latest clap: the next one must rise above it
    hold: usize,
    row: Vec<usize>,
    before: usize, // the peak before the first of the row
    rest: Vec<f32>, // what is left of the sound itself
}

const STEP: usize = 80; // 5 ms
const APART: usize = 24; // steps: no two claps are closer than 120 ms
const PART: [f32; 3] = [0.55, 0.45, 0.4]; // of the radio's loudness at that moment; its own drums stay below 0.35
const LEAST: [f32; 3] = [160.0, 110.0, 60.0];
const RISE: f32 = 2.0;
const ALIKE: (f32, f32) = (0.1, 0.35); // each of two, and on the average

impl Through {
    fn new(level: usize, station_before: Option<echo::Echo>) -> Through {
        let echo = station_before.map_or_else(echo::Echo::new, echo::Echo::again);
        Through { level, echo, left: Vec::new(), said: Vec::new(), last: (0.0, 0.0), seen: 0, floor: 0.0, peak: 0.0, hold: 0, row: Vec::new(), before: 0, rest: Vec::new() }
    }
    /// The microphone's next samples at 16000 Hz -> 2 or 3: so many claps just ended
    fn take(&mut self, x: &[f32]) -> u32 {
        let (left, said, last, rest) = (&mut self.left, &mut self.said, &mut self.last, &mut self.rest);
        self.echo.take(x, |e, y| {
            rest.extend_from_slice(e);
            for (e, y) in e.chunks_exact(16).zip(y.chunks_exact(16)) {
                // by the millisecond, put together to steps below: 256 is not a whole number of steps
                let (mut a, mut b) = (0f32, 0f32);
                for k in 0..16 {
                    let (p, q) = (e[k] - last.0, y[k] - last.1);
                    *last = (e[k], y[k]);
                    a += p * p;
                    b += q * q;
                }
                left.push(a);
                said.push(b);
            }
        });
        let mut heard = 0;
        let loud = |v: &[f32], i: usize| (v[i * 5..i * 5 + 5].iter().sum::<f32>() / STEP as f32).sqrt();
        while self.left.len() / 5 > self.seen + 2 {
            let i = self.seen;
            self.seen += 1;
            let e = loud(&self.left, i);
            if i < 20 || !self.echo.found() {
                self.floor = if i == 0 { e } else { self.floor + (e - self.floor) * 0.02 };
                continue; // the room is still being learnt
            }
            // the loudest the radio was in the last 60 ms and is in the next 10: its echo in the room lags
            let near = (i - 12..i + 3).map(|k| loud(&self.said, k)).fold(0f32, f32::max);
            let need = (PART[self.level] * near).max(6.0 * self.floor).max(LEAST[self.level]);
            self.peak *= 0.9;
            // it starts at once: the room's answer to the clap before only dies away
            let just = (i - 9..i - 1).map(|k| loud(&self.left, k)).fold(0f32, f32::max);
            if e > need && e > RISE * just && e > 1.6 * self.peak && i - self.hold > APART {
                self.hold = i;
                self.clap(i);
            } else if i - self.hold > APART {
                self.floor += (e - self.floor) * if e > self.floor { 0.01 } else { 0.05 };
            }
            if i - self.hold <= APART {
                self.peak = self.peak.max(e);
            }
            // so many and nothing after them; two are sure once a third would be late
            let (count, last) = (self.row.len(), self.row.last().copied().unwrap_or(0));
            let wait = if count == 2 { (last - self.row[0] + 34).max(70) } else { 70 };
            if count >= 2 && i - last > wait {
                // a song's beats often come in twos: these must also sound like claps
                if count == 3 || self.row[0] - self.before > 150 && self.alike() {
                    heard = count as u32;
                }
                self.before = last;
                self.row.clear();
            }
        }
        if self.seen > 4000 { // the past is not needed
            let old = self.seen - 400;
            self.left.drain(..old * 5);
            self.said.drain(..old * 5);
            self.rest.drain(..old * STEP);
            self.seen -= old;
            self.hold = self.hold.saturating_sub(old);
            self.before = self.before.saturating_sub(old);
            self.row.iter_mut().for_each(|v| *v = v.saturating_sub(old));
        }
        heard
    }
    /// The model about what is left of the sound at each of the row.
    fn alike(&self) -> bool {
        let sure = self.row.iter().map(|&at| {
            let from = (at * STEP).saturating_sub(HOP * 3 / 2);
            let part: Vec<f32> = self.rest[from..(from + HOP * (LOOK + 1)).min(self.rest.len())].iter().map(|v| (v * GAIN).clamp(-32768.0, 32767.0)).collect();
            belief(&numbers(&part).1)
        });
        let sure: Vec<f32> = sure.collect();
        sure.iter().all(|&v| v > ALIKE.0) && sure.iter().sum::<f32>() > ALIKE.1 * sure.len() as f32
    }
    fn clap(&mut self, at: usize) {
        // a fourth: somebody applauds, or it is a hammer; or the last one was long ago
        if self.row.len() == 3 || self.row.last().map_or(false, |&v| at - v > 150) {
            self.before = self.row[self.row.len() - 1];
            self.row.clear();
        }
        self.row.push(at);
        while self.row.len() > 1 {
            let n = self.row.len();
            let last = at - self.row[n - 2];
            if last >= 30 && (n == 2 || last.abs_diff(self.row[1] - self.row[0]) <= 26) {
                break;
            }
            self.before = self.row.remove(0); // these do not go together
        }
    }
}

/// analyze_noise.sh: a second is recorded, the second half of it goes to "sox stats", its "RMS Pk dB" - the
/// loudest of the running mean over 50 ms, once a quarter of a second has gone in - to the factory's formula.
struct Noise {
    thin: Thin,
    frame: u32, // in 10 ms
    mean: f64,
    top: f64,
    seen: u32,
}

const NOISE_ROUND: u32 = 120; // the factory's scripts take about this long for one reading
const NOISE_FROM: u32 = 70;

impl Noise {
    fn new() -> Noise {
        Noise { thin: Thin::new(2, 10600.0), frame: 0, mean: 0.0, top: 0.0, seen: 0 }
    }
    /// 10 ms of sound -> (what sox says, the number for the screen), once a round
    fn take(&mut self, x: &[f32]) -> Option<(f64, i64)> {
        let at = self.frame;
        self.frame = (at + 1) % NOISE_ROUND;
        if at + 1 < NOISE_FROM {
            return None;
        }
        let mut y = [0f32; RATE / 100 / 2];
        self.thin.take(x, &mut y);
        if at + 1 == NOISE_FROM {
            (self.mean, self.top, self.seen) = (0.0, 0.0, 0); // that one only filled the filter
            return None;
        }
        let keep = (-1.0 / (0.05 * (RATE / 2) as f64)).exp();
        for v in y {
            let v = v as f64 / 32768.0;
            self.mean = self.mean * keep + (1.0 - keep) * v * v;
            self.seen += 1;
            if self.seen >= RATE as u32 / 8 {
                self.top = self.top.max(self.mean);
            }
        }
        if at + 1 < NOISE_ROUND || self.top <= 0.0 {
            return None; // not yet, or dead silence: a microphone just opened
        }
        let x = (1000.0 * self.top.log10()).round() / 100.0;
        Some((x, (0.0008359 * x * x * x + 0.06354 * x * x + 2.381 * x + 103.2 + 0.5) as i64))
    }
}

/// The ear for claps: what it hears between two looks.
struct Claps {
    pairs: Pairs,
    printing: bool,
    last: [f32; HOP],
    sound: Vec<f32>,
    floor: f32,
    before: f32,
    now: u64,
    start: u64,
    earlier: f32,
}

impl Claps {
    fn new(level: usize, three: bool, printing: bool) -> Claps {
        Claps {
            pairs: Pairs { level, three, before: None, first: None, second: None, gap: 0, third: None },
            printing,
            last: [0f32; HOP],
            sound: Vec::with_capacity(HOP * (LOOK + 1)),
            floor: 100.0,
            before: 0.0,
            now: 0,
            start: 0,
            earlier: 0.0,
        }
    }
    /// 10 ms at 16000 Hz -> 2 or 3: so many claps just ended
    fn take(&mut self, frame: &[f32; HOP]) -> u32 {
        let mut change = 0f32; // the change from sample to sample: the low hum of a room falls out of it
        for &v in frame {
            change += (v - self.before) * (v - self.before);
            self.before = v;
        }
        let loud = (change / HOP as f32).sqrt();
        if !self.sound.is_empty() {
            self.sound.extend_from_slice(frame);
            if self.sound.len() >= HOP * (LOOK + 1) {
                let (top, f) = numbers(&self.sound);
                let sure = belief(&f);
                if self.printing {
                    let numbers: Vec<String> = f.iter().map(|v| format!("{v:.5}")).collect();
                    println!("{:.2} {:.0} {:.3} {}", self.start as f32 / 100.0, top, sure, numbers.join(" "));
                }
                self.pairs.sound(self.start, top, sure);
                self.sound.clear();
            }
        } else if loud > (500f32).max(6.0 * self.floor) && loud > 2.0 * self.earlier {
            self.start = self.now;
            self.sound.extend_from_slice(&self.last);
            self.sound.extend_from_slice(frame);
        } else {
            self.floor += (loud - self.floor) * if loud > self.floor { 0.02 } else { 0.1 };
        }
        let heard = if self.sound.is_empty() { self.pairs.heard(self.now) } else { 0 };
        if heard > 0 && self.printing {
            println!("{} {:.2}", if heard == 2 { "PAIR" } else { "THREE" }, self.now as f32 / 100.0);
        }
        self.earlier = loud;
        self.last = *frame;
        self.now += 1;
        heard
    }
}

/// What the screens ask for: "level=0..2", "three=1", "next=1" (two claps through the radio), or nothing.
fn asked(path: &str) -> Option<(usize, bool, bool)> {
    let text = std::fs::read_to_string(path).ok()?;
    let value = |name: &str| text.lines().find_map(|l| l.strip_prefix(name)?.strip_prefix('=')?.trim().parse::<usize>().ok());
    Some((value("level").filter(|&l| l <= 2)?, value("three") == Some(1), value("next") == Some(1)))
}

fn sample(p: &[u8]) -> f32 {
    i16::from_le_bytes([p[0], p[1]]) as f32
}

const TEN: usize = RATE / 100; // 10 ms
const GAIN: f32 = 16.0; // what the device's "main_mic" does to the microphone, for the noise and for the model

/// Claps through the radio from two files, every CHANGE seconds as if another station came: for tests.
fn through(level: usize, played: &str, change: u32) {
    let radio = std::fs::read(played).unwrap_or_default();
    let mut radio = radio.chunks_exact(4 * TEN);
    let (mut ear, mut mic, mut ring) = (Through::new(level, None), Thin::new(3, 7900.0), Thin::new(3, 7900.0));
    let mut ready = false;
    let mut feed = |ear: &mut Through| {
        let mut x = [0f32; HOP];
        if let Some(part) = radio.next() {
            let wide: Vec<f32> = part.chunks_exact(4).map(|p| (sample(p) + sample(&p[2..])) / 2.0).collect();
            ring.take(&wide, &mut x);
        }
        ear.echo.played(&x);
    };
    for _ in 0..10 {
        feed(&mut ear);
    }
    let (mut input, mut raw, mut now) = (std::io::stdin().lock(), [0u8; TEN * 2], 0u32);
    while input.read_exact(&mut raw).is_ok() {
        feed(&mut ear);
        let wide: Vec<f32> = raw.chunks_exact(2).map(sample).collect();
        let mut x = [0f32; HOP];
        mic.take(&wide, &mut x);
        now += 1;
        let heard = ear.take(&x);
        if heard > 0 {
            println!("{} {:.2}", if heard == 2 { "PAIR" } else { "THREE" }, now as f32 / 100.0);
        }
        if ear.echo.found() != ready {
            ready = !ready;
            println!("{} {:.2}", if ready { "READY" } else { "LOST" }, now as f32 / 100.0);
        }
        if change > 0 && now % change == 0 {
            ear = Through::new(level, Some(ear.echo)); // as when the next station is chosen
        }
    }
}

fn main() {
    let args: Vec<String> = std::env::args().skip(1).collect();
    let arg = |i: usize, or: &str| args.get(i).cloned().unwrap_or_else(|| or.into());
    let (ask, say, dir, heard) = (arg(0, "/tmp/qp_clap.ini"), arg(1, "/tmp/qp_clap"), arg(2, "/data/etc/tmp"), arg(3, "/tmp/qp_radio.ring"));
    let sounds = say == "--sounds";
    let readings = ask == "--noise";
    let testing = sounds || readings;
    if say == "--radio" {
        return through(ask.parse().unwrap_or(1usize).min(2), &dir, arg(3, "0").parse().unwrap_or(0) * 100);
    }
    let fresh = format!("{say}.new");
    let tell = |count: [u64; 2]| {
        let written = std::fs::File::create(&fresh).and_then(|mut f| writeln!(f, "{} {}", count[0], count[1]));
        if written.is_ok() {
            let _ = std::fs::rename(&fresh, &say);
        }
    };
    let mut want = None;
    let mut claps = if sounds { Some(Claps::new(ask.parse().unwrap_or(1usize).min(2), dir == "three", true)) } else { None };
    let mut noise = Noise::new();
    let (mut thin, mut plain) = (Thin::new(3, 7900.0), Thin::new(3, 7900.0));
    let mut count = [0u64; 2];
    let mut round = 0u32;
    let mut ring: Option<echo::Ring> = None;
    let mut radio: Option<Through> = None;
    let mut room: Option<echo::Echo> = None; // what was learnt of it at the station before
    let mut silent = 0u32; // rounds since the radio last played on
    let mut input = std::io::stdin().lock();
    let channels = if testing { 1 } else { 4 };
    let mut raw = vec![0u8; TEN * 2 * channels];
    let (mut wide, mut mic) = ([0f32; TEN], [0f32; TEN]);
    let mut frame = [0f32; HOP];
    if !testing {
        let _ = std::fs::remove_file(&say);
    }
    while input.read_exact(&mut raw).is_ok() {
        for ((v, m), p) in wide.iter_mut().zip(mic.iter_mut()).zip(raw.chunks_exact(2 * channels)) {
            if testing {
                *v = sample(p);
            } else {
                *m = sample(&p[4..]);
                *v = (*m * GAIN).clamp(-32768.0, 32767.0);
            }
        }
        if !testing && round % 100 == 0 {
            let now = asked(&ask);
            if now != want {
                want = now;
                claps = None;
                room = radio.take().map(|r| r.echo).or(room);
                count = [0, 0];
                if want.is_some() {
                    tell(count);
                } else {
                    let _ = std::fs::remove_file(&say);
                }
            }
        }
        if let (false, Some((level, three, next))) = (testing, want) {
            // the radio: is it playing, and what
            if round % 5 == 0 {
                // often: the sound comes a third of a second after the ring, and a song's start is no claps
                if ring.is_none() && round % 10 == 0 && (three || next) {
                    ring = echo::Ring::open(&heard);
                    if let Some(r) = ring.as_mut() {
                        let _ = r.get(); // what was before does not matter
                    }
                    silent = 0;
                }
                if let Some(r) = ring.as_mut() {
                    match r.get() {
                        Some(x) if !x.is_empty() => {
                            silent = 0;
                            radio.get_or_insert_with(|| Through::new(level, room.take())).echo.played(&x);
                        }
                        Some(_) => silent += 5,
                        None => {
                            room = radio.take().map(|r| r.echo).or(room);
                            silent = 0;
                        }
                    }
                    if silent > 60 {
                        room = radio.take().map(|r| r.echo).or(room);
                        ring = None;
                    }
                }
            }
            if let Some(ear) = radio.as_mut() {
                claps = None;
                plain.take(&mic, &mut frame);
                let heard = ear.take(&frame);
                if heard > 0 {
                    count[heard as usize - 2] += 1;
                    tell(count);
                }
            } else {
                claps.get_or_insert_with(|| Claps::new(level, three, false));
            }
        }
        round = round.wrapping_add(1);
        if let Some(ear) = claps.as_mut() {
            thin.take(&wide, &mut frame);
            let heard = ear.take(&frame);
            if heard > 0 && !testing {
                count[heard as usize - 2] += 1;
                tell(count);
            }
        }
        if sounds {
            continue;
        }
        if let Some((raw, shown)) = noise.take(&wide) {
            if readings {
                println!("{raw:.2} {shown}");
            } else {
                let _ = std::fs::write(format!("{dir}/noise_level"), format!("{shown}\n"));
                let _ = std::fs::write(format!("{dir}/raw_noise_level"), format!("{raw:.2}\n"));
            }
        }
    }
}
