//! Our own loudspeaker taken out of what the microphone hears: the radio is known, so what is left of the sound is
//! the room - and claps in it. All at 16000 Hz.
//! qpmeter writes what it plays into a ring in a file: how many samples so far (8 bytes), then the last SIZE of them.
#![allow(dead_code)] // qpmeter writes the ring, qpclap reads it and does the rest
use std::io::{Read, Seek, SeekFrom, Write};

pub const SIZE: usize = 32768; // two seconds
const B: usize = 256; // a block, 16 ms
const PARTS: usize = 6; // the room answers for 96 ms
const LEAD: i64 = 32; // the radio is given to the filter this much ahead: the sound may start before its loudest part
const SEEK: usize = 32768; // looking for the place: the microphone's last second in two of the radio's

pub struct Ring {
    file: std::fs::File,
    count: u64,
}

impl Ring {
    pub fn create(path: &str) -> Option<Ring> {
        let mut file = std::fs::File::create(path).ok()?;
        file.write_all(&vec![0u8; 8 + SIZE * 2]).ok()?;
        Some(Ring { file, count: 0 })
    }
    pub fn put(&mut self, x: &[f32]) {
        let mut at = (self.count % SIZE as u64) as usize;
        let mut rest = x;
        while !rest.is_empty() {
            let n = rest.len().min(SIZE - at);
            let bytes: Vec<u8> = rest[..n].iter().flat_map(|v| (v.round().clamp(-32768.0, 32767.0) as i16).to_le_bytes()).collect();
            let _ = self.file.seek(SeekFrom::Start(8 + at as u64 * 2)).and_then(|_| self.file.write_all(&bytes));
            (rest, at) = (&rest[n..], 0);
        }
        self.count += x.len() as u64;
        let _ = self.file.seek(SeekFrom::Start(0)).and_then(|_| self.file.write_all(&self.count.to_le_bytes()));
    }
    pub fn open(path: &str) -> Option<Ring> {
        Some(Ring { file: std::fs::File::open(path).ok()?, count: 0 })
    }
    /// What has been played since the last look; None: it began anew or ran ahead of us.
    pub fn get(&mut self) -> Option<Vec<f32>> {
        let mut head = [0u8; 8];
        self.file.seek(SeekFrom::Start(0)).and_then(|_| self.file.read_exact(&mut head)).ok()?;
        let count = u64::from_le_bytes(head);
        let new = count.wrapping_sub(self.count) as usize;
        if new > SIZE / 2 {
            self.count = count;
            return None;
        }
        let mut out = Vec::with_capacity(new);
        let mut at = (self.count % SIZE as u64) as usize;
        while out.len() < new {
            let n = (new - out.len()).min(SIZE - at);
            let mut bytes = vec![0u8; n * 2];
            self.file.seek(SeekFrom::Start(8 + at as u64 * 2)).and_then(|_| self.file.read_exact(&mut bytes)).ok()?;
            out.extend(bytes.chunks_exact(2).map(|p| i16::from_le_bytes([p[0], p[1]]) as f32));
            at = 0;
        }
        self.count = count;
        Some(out)
    }
}

type C = (f32, f32);

struct Fft {
    n: usize,
    turn: Vec<C>,
}

impl Fft {
    fn new(n: usize) -> Fft {
        let turn = (0..n / 2).map(|k| (-2.0 * std::f64::consts::PI * k as f64 / n as f64).sin_cos()).map(|(s, c)| (c as f32, s as f32)).collect();
        Fft { n, turn }
    }
    fn run(&self, x: &mut [C], back: bool) {
        let n = self.n;
        let mut j = 0;
        for i in 1..n {
            let mut bit = n >> 1;
            while j & bit != 0 {
                j ^= bit;
                bit >>= 1;
            }
            j |= bit;
            if i < j {
                x.swap(i, j);
            }
        }
        let mut length = 2;
        while length <= n {
            let (half, step) = (length / 2, n / length);
            for part in x.chunks_exact_mut(length) {
                let (low, high) = part.split_at_mut(half);
                for k in 0..half {
                    let (w_re, w_im) = (self.turn[k * step].0, if back { -self.turn[k * step].1 } else { self.turn[k * step].1 });
                    let t = (high[k].0 * w_re - high[k].1 * w_im, high[k].0 * w_im + high[k].1 * w_re);
                    high[k] = (low[k].0 - t.0, low[k].1 - t.1);
                    low[k] = (low[k].0 + t.0, low[k].1 + t.1);
                }
            }
            length <<= 1;
        }
        if back {
            let part = 1.0 / n as f32;
            x.iter_mut().for_each(|v| *v = (v.0 * part, v.1 * part));
        }
    }
}

pub struct Echo {
    fft: Fft,
    mic: Vec<f32>,      // the last second of the microphone, and what is not worked on yet
    done: usize,        // of it, already worked on
    radio: Vec<f32>,    // what was played; its first sample is number `first`
    first: i64,
    now: i64,           // samples of the microphone so far
    place: Option<i64>, // the radio's sample that sounds in the microphone's sample 0
    maybe: Option<i64>,
    next_try: i64,
    x: Vec<Vec<C>>,     // spectra of the played blocks, newest first
    w: Vec<Vec<C>>,     // the room, block by block
    power: Vec<f32>,
    turn: usize,
    blocks: u32,
    usual: f32,
    heard: f32,         // loudness of the microphone and of what is left, over about three seconds
    left: f32,
    known: bool,        // the room is known from the station before
}

impl Echo {
    /// The same room, another station: only its place in the sound is to be found.
    pub fn again(before: Echo) -> Echo {
        let known = before.known || before.blocks > 250;
        Echo { w: before.w, known, next_try: if known { 17600 } else { 24000 }, ..Echo::new() }
    }
    pub fn new() -> Echo {
        Echo {
            fft: Fft::new(2 * B), mic: Vec::new(), done: 0, radio: Vec::new(), first: 0, now: 0, place: None, maybe: None,
            next_try: 24000, x: vec![vec![(0.0, 0.0); 2 * B]; PARTS], w: vec![vec![(0.0, 0.0); 2 * B]; PARTS],
            power: vec![1e6; 2 * B], turn: 0, blocks: 0, usual: 0.0, heard: 0.0, left: 0.0, known: false,
        }
    }
    pub fn played(&mut self, x: &[f32]) {
        self.radio.extend_from_slice(x);
        if self.radio.len() > 5 * 16000 {
            let old = self.radio.len() - 4 * 16000;
            self.radio.drain(..old);
            self.first += old as i64;
        }
    }
    /// The microphone's next samples -> (what is left, how the radio sounds in it), a block at a time once the
    /// place in the radio is found.
    pub fn take(&mut self, x: &[f32], mut each: impl FnMut(&[f32], &[f32])) {
        self.mic.extend_from_slice(x);
        self.now += x.len() as i64;
        if self.place.is_none() {
            if self.now >= self.next_try {
                self.next_try = self.now + if self.known { 4000 } else { 8000 };
                let found = self.seek();
                // twice the same: music repeats itself, a place does not
                if found.is_some() && self.maybe.is_some() && (found.unwrap() - self.maybe.unwrap()).abs() <= 2 {
                    self.place = found;
                    self.start();
                }
                self.maybe = found;
            }
            self.done = self.mic.len();
        }
        while self.mic.len() - self.done >= B {
            let from = self.now - (self.mic.len() - self.done) as i64 + self.place.unwrap_or(0) + LEAD - self.first;
            if self.place.is_none() || from < 0 || from as usize + B > self.radio.len() {
                break; // not played yet as far as we know: later
            }
            let new: Vec<f32> = self.radio[from as usize..from as usize + B].to_vec();
            let before: Vec<f32> = (0..B).map(|i| (from - B as i64 + i as i64).try_into().ok().and_then(|k: usize| self.radio.get(k)).copied().unwrap_or(0.0)).collect();
            let mic: Vec<f32> = self.mic[self.done..self.done + B].to_vec();
            self.done += B;
            let (left, said) = self.block(&before, &new, &mic);
            each(&left, &said);
        }
        // stuck behind, or it does not come out any more: the radio stumbled and its place has moved
        let lost = self.blocks > 250 && self.heard > 60.0 && self.left > 0.6 * self.heard;
        if self.place.is_some() && (lost || self.mic.len() - self.done > 16000) {
            (self.place, self.maybe, self.known) = (None, None, false);
            self.next_try = self.now + 8000;
        }
        if self.mic.len() > 3 * 16000 {
            let old = (self.mic.len() - 2 * 16000).min(self.done);
            self.mic.drain(..old);
            self.done -= old;
        }
    }
    fn start(&mut self) {
        self.x.iter_mut().for_each(|v| v.fill((0.0, 0.0)));
        if !self.known {
            self.w.iter_mut().for_each(|v| v.fill((0.0, 0.0)));
        }
        self.power.fill(1e6);
        (self.blocks, self.usual, self.heard, self.left) = (0, 0.0, 0.0, 0.0);
    }
    /// Where in the radio the microphone's last second is: both flattened in pitch, so that a sharp peak comes out.
    fn seek(&self) -> Option<i64> {
        let half = SEEK / 2;
        if self.mic.len() < half || self.radio.len() < half + 4000 {
            return None;
        }
        let begin = self.mic.len() - half;
        let mic_at = self.now - half as i64; // the number of its first sample
        let from = self.radio.len() as i64 - SEEK as i64; // silence stands for what was before the start
        let fft = Fft::new(SEEK);
        let mut m: Vec<C> = self.mic[begin..].iter().map(|&v| (v, 0.0)).collect();
        m.resize(SEEK, (0.0, 0.0));
        let mut r: Vec<C> = vec![(0.0, 0.0); (-from).max(0) as usize];
        r.extend(self.radio[from.max(0) as usize..].iter().map(|&v| (v, 0.0)));
        fft.run(&mut m, false);
        fft.run(&mut r, false);
        for (k, (a, b)) in m.iter_mut().zip(&r).enumerate() {
            let p = (a.0 * b.0 + a.1 * b.1, a.0 * b.1 - a.1 * b.0); // conj(mic) * radio
            let size = (p.0 * p.0 + p.1 * p.1).sqrt().max(1.0);
            let pitch = k.min(SEEK - k) as f32 * 16000.0 / SEEK as f32;
            *a = if (200.0..6000.0).contains(&pitch) { (p.0 / size, p.1 / size) } else { (0.0, 0.0) };
        }
        fft.run(&mut m, true);
        let (mut best, mut top, mut sum) = (0, 0f32, 0f32);
        for (i, v) in m[..half].iter().enumerate() {
            sum += v.0 * v.0;
            if v.0.abs() > top {
                (best, top) = (i, v.0.abs());
            }
        }
        if top > 9.0 * (sum / half as f32).sqrt() {
            Some(self.first + from + best as i64 - mic_at)
        } else {
            None
        }
    }
    fn block(&mut self, before: &[f32], new: &[f32], mic: &[f32]) -> (Vec<f32>, Vec<f32>) {
        let mut spectrum: Vec<C> = before.iter().chain(new).map(|&v| (v, 0.0)).collect();
        self.fft.run(&mut spectrum, false);
        self.x.rotate_right(1);
        self.x[0] = spectrum;
        let mut y = vec![(0f32, 0f32); 2 * B];
        for (x, w) in self.x.iter().zip(&self.w) {
            for k in 0..2 * B {
                y[k].0 += x[k].0 * w[k].0 - x[k].1 * w[k].1;
                y[k].1 += x[k].0 * w[k].1 + x[k].1 * w[k].0;
            }
        }
        self.fft.run(&mut y, true);
        let said: Vec<f32> = y[B..].iter().map(|v| v.0).collect();
        let left: Vec<f32> = mic.iter().zip(&said).map(|(m, s)| m - s).collect();
        let size = |v: &[f32]| (v.iter().map(|a| a * a).sum::<f32>() / B as f32).sqrt();
        let (level, loud) = (size(&left), size(mic));
        for (p, x) in self.power.iter_mut().zip(&self.x[0]) {
            *p = 0.9 * *p + 0.1 * (x.0 * x.0 + x.1 * x.1);
        }
        // a clap is not the radio: where much more is left than usual, nothing is learnt from it
        let clap = self.blocks >= 125 && level >= 3.0 * self.usual;
        self.usual = if self.blocks == 0 { level } else { self.usual * 0.98 + 0.02 * level.min(3.0 * self.usual + 1.0) };
        if !clap {
            self.heard += (loud.min(self.heard * 4.0 + 50.0) - self.heard) * 0.006;
            self.left += (level.min(self.left * 4.0 + 50.0) - self.left) * 0.006;
            let mut e: Vec<C> = vec![(0.0, 0.0); B];
            e.extend(left.iter().map(|&v| (v, 0.0)));
            self.fft.run(&mut e, false);
            for (x, w) in self.x.iter().zip(self.w.iter_mut()) {
                for k in 0..2 * B {
                    let step = 0.35 / (PARTS as f32 * self.power[k] + 1e4);
                    w[k].0 += step * (x[k].0 * e[k].0 + x[k].1 * e[k].1);
                    w[k].1 += step * (x[k].0 * e[k].1 - x[k].1 * e[k].0);
                }
            }
            // each part answers for its own 16 ms only; put right in turn, two of them a block
            for _ in 0..2 {
                self.turn = (self.turn + 1) % PARTS;
                let w = &mut self.w[self.turn];
                self.fft.run(w, true);
                w[B..].fill((0.0, 0.0));
                w[..B].iter_mut().for_each(|v| v.1 = 0.0);
                self.fft.run(w, false);
            }
        }
        self.blocks += 1;
        (left, said)
    }
    /// What is left can be trusted: the place is found and the room is learnt.
    pub fn found(&self) -> bool {
        self.place.is_some() && self.blocks > if self.known { 30 } else { 125 }
    }
}
