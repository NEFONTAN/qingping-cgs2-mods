//! qpmeter FILE [RING]: sits between the radio's player and aplay, 16-bit stereo 48000 Hz. The device's one
//! loudspeaker plays the left channel only, so both channels go out as their mean: nothing of the music is lost.
//! It writes to FILE how loud each of twelve frequency bands is (0..100), about twenty times a second: the
//! bars on the screen dance to it. A band is measured against its own recent loudest, so any volume moves them.
//! What is played also goes to RING, for the ear that listens for claps through it (echo.rs).
use std::collections::VecDeque;
use std::io::{Read, Write};

mod echo;
mod thin;

const RATE: f32 = 48000.0;
const BLOCK: usize = 2048; // frames, 43 ms
// where the twelve bands begin and end, Hz: narrower below, as the ear has it
const EDGES: [f32; 13] = [40.0, 90.0, 150.0, 240.0, 370.0, 560.0, 850.0, 1300.0, 2000.0, 3100.0, 4800.0, 7500.0, 12000.0];
const LATE: usize = 4; // blocks a figure waits here: that much sound is still queued after us
const F_SETPIPE_SZ: i32 = 1031;

extern "C" {
    fn fcntl(fd: i32, command: i32, argument: i32) -> i32;
}

/// The spectrum in place: a radix-2 fast Fourier transform of BLOCK points.
fn transform(re: &mut [f32; BLOCK], im: &mut [f32; BLOCK]) {
    let mut j = 0;
    for i in 1..BLOCK {
        let mut bit = BLOCK >> 1;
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
    while length <= BLOCK {
        let angle = -2.0 * std::f32::consts::PI / length as f32;
        let (step_re, step_im) = (angle.cos(), angle.sin());
        for start in (0..BLOCK).step_by(length) {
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

fn main() {
    let path = std::env::args().nth(1).unwrap_or_else(|| "/tmp/qp_radio_levels".into());
    let fresh = format!("{path}.new");
    // short pipes on both sides: what is queued in them is heard late, after a stop too
    unsafe {
        fcntl(0, F_SETPIPE_SZ, 8192);
        fcntl(1, F_SETPIPE_SZ, 8192);
    }
    let bin = EDGES.map(|f| ((f * BLOCK as f32 / RATE).round() as usize).max(1));
    let window: Vec<f32> = (0..BLOCK)
        .map(|i| 0.5 - 0.5 * (2.0 * std::f32::consts::PI * i as f32 / BLOCK as f32).cos())
        .collect();
    let (mut input, mut output) = (std::io::stdin().lock(), std::io::stdout().lock());
    let mut bytes = [0u8; BLOCK * 4];
    let mut top = [8.0f32; 12];
    let mut waiting = VecDeque::new();
    let mut ring = std::env::args().nth(2).and_then(|p| echo::Ring::create(&p));
    let mut thin = thin::Thin::new(3, 7900.0);
    let (mut mono, mut spare, mut slow) = ([0f32; BLOCK], Vec::new(), Vec::new());
    while input.read_exact(&mut bytes).is_ok() {
        for (m, frame) in mono.iter_mut().zip(bytes.chunks_exact_mut(4)) {
            let left = i16::from_le_bytes([frame[0], frame[1]]) as i32;
            let right = i16::from_le_bytes([frame[2], frame[3]]) as i32;
            let both = ((left + right) / 2) as i16;
            frame[..2].copy_from_slice(&both.to_le_bytes());
            frame[2..].copy_from_slice(&both.to_le_bytes());
            *m = both as f32;
        }
        if let Some(ring) = ring.as_mut() { // before it sounds, never after
            spare.extend_from_slice(&mono);
            let whole = spare.len() / 3 * 3;
            slow.resize(whole / 3, 0.0);
            thin.take(&spare[..whole], &mut slow);
            spare.drain(..whole);
            ring.put(&slow);
        }
        if output.write_all(&bytes).and_then(|_| output.flush()).is_err() {
            break;
        }
        let (mut re, mut im) = ([0.0f32; BLOCK], [0.0f32; BLOCK]);
        for (i, sample) in re.iter_mut().enumerate() {
            *sample = mono[i] * window[i];
        }
        transform(&mut re, &mut im);
        let mut line = String::new();
        for band in 0..12 {
            let power: f32 = (bin[band]..bin[band + 1].max(bin[band] + 1)).map(|k| re[k] * re[k] + im[k] * im[k]).sum();
            let strength = power.sqrt() / BLOCK as f32;
            top[band] = (top[band] * 0.99).max(strength).max(8.0);
            line += &format!("{} ", ((strength / top[band]).powf(0.8) * 100.0) as u32);
        }
        waiting.push_back(line);
        if waiting.len() > LATE {
            if let Some(line) = waiting.pop_front() {
                if std::fs::write(&fresh, line).is_ok() {
                    let _ = std::fs::rename(&fresh, &path);
                }
            }
        }
    }
}
