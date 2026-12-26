//! Keeps every STEPth sample of a 48000 Hz sound, without what the slower rate cannot hold.
pub const RATE: usize = 48000;

pub struct Thin {
    taps: Vec<f32>,
    past: Vec<f32>,
    step: usize,
}

impl Thin {
    pub fn new(step: usize, cutoff: f32) -> Thin {
        const N: usize = 160;
        let mut taps: Vec<f32> = (0..N)
            .map(|i| {
                let t = i as f32 - (N as f32 - 1.0) / 2.0;
                let x = 2.0 * cutoff / RATE as f32;
                let w = 2.0 * std::f32::consts::PI * i as f32 / (N as f32 - 1.0);
                // Blackman: what is above comes back 70 dB down, not as a false low pitch
                x * (std::f32::consts::PI * x * t).sin() / (std::f32::consts::PI * x * t)
                    * (0.42 - 0.5 * w.cos() + 0.08 * (2.0 * w).cos())
            })
            .collect();
        let sum: f32 = taps.iter().sum();
        taps.iter_mut().for_each(|t| *t /= sum);
        Thin { taps, past: vec![0.0; N], step }
    }
    /// `x` is a whole number of steps long.
    pub fn take(&mut self, x: &[f32], out: &mut [f32]) {
        let n = self.taps.len();
        self.past.extend_from_slice(x);
        for (i, o) in out.iter_mut().enumerate() {
            let from = (i + 1) * self.step;
            let part = &self.past[from..from + n];
            let mut sums = [0f32; 8]; // eight at a time: the compiler makes vector code of it
            for (p, t) in part.chunks_exact(8).zip(self.taps.chunks_exact(8)) {
                for k in 0..8 {
                    sums[k] += p[k] * t[k];
                }
            }
            *o = sums.iter().sum();
        }
        self.past.drain(..x.len());
    }
}
