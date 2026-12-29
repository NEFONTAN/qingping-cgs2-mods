//! Add-on for QingSnow2App of 4.5.6_0182, _0175 and _0181, loaded with LD_PRELOAD. The program file is not changed.
//! Screens: registers the pack built by screens.py or qpbuild before the program's own resources, so ours win.
//! Code: patches a few instructions in memory, only if every one of them is exactly as expected.
#![no_std]

use core::arch::asm;

#[panic_handler]
fn panic(_: &core::panic::PanicInfo) -> ! {
    loop {}
}

#[no_mangle]
pub extern "C" fn rust_eh_personality() {}

// where the running program is: /qingping is a link to /oem on some devices and a folder of its own on others (0181)
const APP_PATHS: [&[u8]; 2] = [b"/oem/bin/QingSnow2App", b"/qingping/bin/QingSnow2App"];
const APP_SIZE: isize = 5_852_584; // 0182 and 0175: one program file
const APP_SIZE_0181: isize = 5_995_864;
const PACK: &[u8] = b"/data/mods/screens.bin\0";

const PLT_REGISTER_RESOURCE: usize = 0x416d00;
const PLT_TIMER_START: usize = 0x417210;
const PLT_TIMER_SET_INTERVAL: usize = 0x4171e0;
const PLT_CURRENT_TIME: usize = 0x415c90; // QTime::currentTime() -> ms since local midnight

const SET_BRIGHTNESS: usize = 0x59b4cc;
const GET_BRIGHTNESS: usize = 0x59ac5c; // the light -> brightness curve
const TARGET_CALL: usize = 0x59b41c; // refreshLight(), once a second: bl getBrightness
const AUTO_BRIGHTNESS_TAIL: usize = 0x59b658; // adjustBrightness(): b setBrightness
const SCREEN_ON_TAIL: usize = 0x59b6ac; // screenOn(): b setBrightness
const CHECK_UPDATE_AUTO: usize = 0x57ffbc;
const APP_UPGRADE: usize = 0x57d574; // UpdateController::onAppStartUpgrade: an update ordered from Mi Home or over MQTT
const PLAY_ALARM_TAIL: usize = 0x58eadc; // playAlarmRintone(): b playRingtone
const IS_PLAYING: usize = 0x58d4ec;
const STOP_PLAY: usize = 0x58d7a0;
const OL_STOP_RECOVERED: usize = 0x599068; // over-limit code: bl stopPlay when a value is back to normal
const OL_STOP_BUTTON: usize = 0x60b614; // overLimitManager.stopPlay() from the screens
const PLAY_OVERLIMIT: usize = 0x58eae4;
const PLAY_RINGTONE: usize = 0x58e6c8;
const TEST_ALARM: usize = 0x58d650; // playAlarmVolumeSound(): the volume page's own way to sound
const TEST_WARNING: usize = 0x58d6f8; // playOverlimitVolumeSound()
const PM_REFRESH: usize = 0x544fe8;
const TIME_IN_RANGE: usize = 0x545a30;
const FROM_JSON_CALL: usize = 0x5cca98; // HttpRunner::sendFinished: bl QJsonDocument::fromJson(reply, &error)
const PLT_FROM_JSON: usize = 0x4166b0;

const EXPECTED: [(usize, u32); 24] = [
    (GET_BRIGHTNESS, 0x7100_0c3f),
    (TARGET_CALL, 0x97ff_fe10),
    (PLT_REGISTER_RESOURCE, 0xd000_22d0),
    (PLT_TIMER_START, 0xb000_22d0),
    (PLT_TIMER_SET_INTERVAL, 0xb000_22d0),
    (PLT_CURRENT_TIME, 0xd000_22d0),
    (SET_BRIGHTNESS, 0x3941_2000),
    (AUTO_BRIGHTNESS_TAIL, 0x17ff_ff9d),
    (SCREEN_ON_TAIL, 0x17ff_ff88),
    (CHECK_UPDATE_AUTO, 0xa9b8_7bfd),
    (APP_UPGRADE, 0xa9b8_7bfd),
    (PLAY_ALARM_TAIL, 0x17ff_fefb),
    (IS_PLAYING, 0xa9be_7bfd),
    (OL_STOP_RECOVERED, 0x97ff_d1ce),
    (OL_STOP_BUTTON, 0x97fe_0863),
    (PLAY_OVERLIMIT, 0xbd40_6c00),
    (PLAY_RINGTONE, 0xa9b6_7bfd),
    (TEST_ALARM, 0xa9ba_7bfd),
    (TEST_WARNING, 0xa9ba_7bfd),
    (PM_REFRESH, 0xa9b6_7bfd),
    (TIME_IN_RANGE, 0xa9bc_7bfd),
    (STOP_PLAY, 0xa9bb_7bfd),
    (FROM_JSON_CALL, 0x97f9_2706),
    (PLT_FROM_JSON, 0xb000_22d0),
];

// 0181 is another build of the program: the same code further on (the stop button's call also moved inside its
// function). The same points in the same order as above.
const EXPECTED_0181: [(usize, u32); 24] = [
    (0x5a0dbc, 0x7100_0c3f), // GET_BRIGHTNESS
    (0x5a157c, 0x97ff_fe10), // TARGET_CALL
    (0x416d60, 0xb000_23d0), // PLT_REGISTER_RESOURCE
    (0x417270, 0x9000_23d0), // PLT_TIMER_START
    (0x417240, 0x9000_23d0), // PLT_TIMER_SET_INTERVAL
    (0x415cf0, 0xb000_23d0), // PLT_CURRENT_TIME
    (0x5a162c, 0x3941_2000), // SET_BRIGHTNESS
    (0x5a17b8, 0x17ff_ff9d), // AUTO_BRIGHTNESS_TAIL
    (0x5a180c, 0x17ff_ff88), // SCREEN_ON_TAIL
    (0x585a7c, 0xa9b8_7bfd), // CHECK_UPDATE_AUTO
    (0x583034, 0xa9b8_7bfd), // APP_UPGRADE
    (0x5946dc, 0x17ff_fefb), // PLAY_ALARM_TAIL
    (0x5930ec, 0xa9be_7bfd), // IS_PLAYING
    (0x59f11c, 0x97ff_d0a1), // OL_STOP_RECOVERED
    (0x6122b4, 0x97fe_043b), // OL_STOP_BUTTON
    (0x5946e4, 0xbd40_6c00), // PLAY_OVERLIMIT
    (0x5942c8, 0xa9b6_7bfd), // PLAY_RINGTONE
    (0x593250, 0xa9ba_7bfd), // TEST_ALARM
    (0x5932f8, 0xa9ba_7bfd), // TEST_WARNING
    (0x54aa14, 0xa9b6_7bfd), // PM_REFRESH
    (0x54b45c, 0xa9bc_7bfd), // TIME_IN_RANGE
    (0x5933a0, 0xa9bb_7bfd), // STOP_PLAY
    (0x5d2d20, 0x97f9_0e7c), // FROM_JSON_CALL
    (0x416710, 0x9000_23d0), // PLT_FROM_JSON
];

static mut OTHER_BUILD: bool = false; // the running program is 0181
static mut FROM_JSON_PLT: usize = 0; // for qp_json_tap, which jumps on to it

/// Where a point is in the running program: the constants above are 0182's.
unsafe fn at(point: usize) -> usize {
    if OTHER_BUILD {
        for (i, &(address, _)) in EXPECTED.iter().enumerate() {
            if address == point {
                return EXPECTED_0181[i].0;
            }
        }
    }
    point
}

unsafe fn syscall6(n: usize, a: usize, b: usize, c: usize, d: usize, e: usize, f: usize) -> isize {
    let ret: isize;
    asm!(
        "svc 0",
        in("x8") n,
        inlateout("x0") a => ret,
        in("x1") b,
        in("x2") c,
        in("x3") d,
        in("x4") e,
        in("x5") f,
        options(nostack)
    );
    ret
}
const SYS_OPENAT: usize = 56;
const SYS_CLOSE: usize = 57;
const SYS_LSEEK: usize = 62;
const SYS_READ: usize = 63;
const SYS_WRITE: usize = 64;
const SYS_READLINKAT: usize = 78;
const SYS_CLOCK_GETTIME: usize = 113;
const SYS_MMAP: usize = 222;
const SYS_MPROTECT: usize = 226;
const SYS_RENAMEAT: usize = 38;
const SYS_NANOSLEEP: usize = 101;
const SYS_KILL: usize = 129;
const AT_FDCWD: usize = -100isize as usize;

fn log(msg: &[u8]) {
    unsafe {
        syscall6(SYS_WRITE, 2, msg.as_ptr() as usize, msg.len(), 0, 0, 0);
    }
}

fn read_file(path: &[u8], buf: &mut [u8]) -> usize {
    unsafe {
        let fd = syscall6(SYS_OPENAT, AT_FDCWD, path.as_ptr() as usize, 0, 0, 0, 0);
        if fd < 0 {
            return 0;
        }
        let n = syscall6(SYS_READ, fd as usize, buf.as_mut_ptr() as usize, buf.len(), 0, 0, 0);
        syscall6(SYS_CLOSE, fd as usize, 0, 0, 0, 0, 0);
        if n < 0 {
            0
        } else {
            n as usize
        }
    }
}

fn file_size(path: &[u8]) -> isize {
    unsafe {
        let fd = syscall6(SYS_OPENAT, AT_FDCWD, path.as_ptr() as usize, 0, 0, 0, 0);
        if fd < 0 {
            return -1;
        }
        let n = syscall6(SYS_LSEEK, fd as usize, 0, 2, 0, 0, 0);
        syscall6(SYS_CLOSE, fd as usize, 0, 0, 0, 0, 0);
        n
    }
}

fn monotonic_seconds() -> i64 {
    let mut ts = [0i64; 2];
    unsafe {
        syscall6(SYS_CLOCK_GETTIME, 1, ts.as_mut_ptr() as usize, 0, 0, 0, 0);
    }
    ts[0]
}

fn setting(key: &[u8], default: i32) -> i32 {
    let mut buf = [0u8; 8192]; // the radio's favourites make the file long
    let n = read_file(b"/data/etc/mods.ini\0", &mut buf);
    parse_setting(&buf[..n], key, default)
}

fn parse_setting(text: &[u8], key: &[u8], default: i32) -> i32 {
    for line in text.split(|&c| c == b'\n') {
        if line.len() <= key.len() || &line[..key.len()] != key || line[key.len()] != b'=' {
            continue;
        }
        let v = &line[key.len() + 1..];
        if v.starts_with(b"true") {
            return 1;
        }
        if v.starts_with(b"false") {
            return 0;
        }
        let mut num: i32 = 0;
        let mut digits = 0;
        for &c in v {
            if !c.is_ascii_digit() || digits > 6 {
                break;
            }
            num = num * 10 + (c - b'0') as i32;
            digits += 1;
        }
        return if digits > 0 { num } else { default };
    }
    default
}

type SetBrightness = unsafe extern "C" fn(*mut u8, i32);

unsafe extern "C" fn hook_brightness(this: *mut u8, value: i32) {
    let min = setting(b"minBrightness", 0).min(1000);
    let v = if value > 0 && value < min { min } else { value };
    let orig: SetBrightness = core::mem::transmute(at(SET_BRIGHTNESS));
    orig(this, v)
}

unsafe extern "C" fn hook_target(this: *mut u8, lux: i32) -> i32 {
    let orig: unsafe extern "C" fn(*mut u8, i32) -> i32 = core::mem::transmute(at(GET_BRIGHTNESS));
    let value = orig(this, lux);
    let min = setting(b"minBrightness", 0).min(1000);
    if value > 0 && value < min {
        min
    } else {
        value
    }
}

const OUTPUT: &[u8] = b"/proc/asound/card0/pcm0p/sub0/status\0";
const RADIO_PLAYER: &[u8] = b"aplay\0-q\0-t\0raw\0"; // how radio.sh starts it

/// The sound output takes one program at a time. When the radio's player holds it, it is stopped before the
/// device plays a sound of its own (an alarm, a warning); radio.sh brings the radio back when the output is free.
unsafe fn free_output() {
    let mut status = [0u8; 256];
    let n = read_file(OUTPUT, &mut status);
    let Some(owner) = number(&status[..n], b"owner_pid") else {
        return; // nobody plays
    };
    let owner = (owner / 1000) as usize;
    let mut path = [0u8; 32];
    let mut at = 0;
    put(&mut path, &mut at, b"/proc/");
    put_number(&mut path, &mut at, owner as u64);
    put(&mut path, &mut at, b"/cmdline\0");
    let mut line = [0u8; 64];
    let m = read_file(&path, &mut line);
    if !line[..m].starts_with(RADIO_PLAYER) {
        return;
    }
    syscall6(SYS_KILL, owner, 9, 0, 0, 0, 0);
    let pause = [0i64, 5_000_000]; // 5 ms
    for _ in 0..40 {
        let n = read_file(OUTPUT, &mut status);
        if status[..n].starts_with(b"closed") {
            break;
        }
        syscall6(SYS_NANOSLEEP, pause.as_ptr() as usize, 0, 0, 0, 0, 0);
    }
}

type Play = unsafe extern "C" fn(*mut u8, *const u8, u32);
type SetInterval = unsafe extern "C" fn(*mut u8, i32);
static mut ORIG_OVERLIMIT: usize = 0;
static mut ORIG_RINGTONE: usize = 0;
const FACTORY_STOP_MS: i32 = 600_000;

unsafe fn ringtone_timer(this: *mut u8) -> *mut u8 {
    *(this.add(0x60) as *const *mut u8)
}

fn quiet_now(minute: i32, from: i32, to: i32) -> bool {
    if from == to {
        false
    } else if from < to {
        minute >= from && minute < to
    } else {
        minute >= from || minute < to
    }
}

static mut ALARM_STARTED: bool = false;

unsafe fn alarm_ringing(this: *mut u8) -> bool {
    let playing: unsafe extern "C" fn(*mut u8) -> u32 = core::mem::transmute(at(IS_PLAYING));
    ALARM_STARTED && playing(this) & 0xff != 0
}

unsafe extern "C" fn hook_alarm_play(this: *mut u8, path: *const u8, looped: u32) {
    ALARM_STARTED = true;
    let ring: Play = core::mem::transmute(at(PLAY_RINGTONE)); // goes on through hook_ringtone
    ring(this, path, looped)
}

unsafe extern "C" fn hook_overlimit_stop(this: *mut u8) {
    if alarm_ringing(this) {
        return;
    }
    let stop: unsafe extern "C" fn(*mut u8) = core::mem::transmute(at(STOP_PLAY));
    stop(this)
}

unsafe extern "C" fn hook_overlimit(this: *mut u8, path: *const u8, looped: u32) {
    if alarm_ringing(this) {
        return; // never replace or cut short a ringing alarm
    }
    if setting(b"quietEnabled", 0) == 1 {
        let now: unsafe extern "C" fn() -> i32 = core::mem::transmute(at(PLT_CURRENT_TIME));
        if quiet_now(now() / 60_000, setting(b"quietFrom", 23 * 60), setting(b"quietTo", 8 * 60)) {
            return;
        }
    }
    free_output();
    let orig: Play = core::mem::transmute(ORIG_OVERLIMIT);
    orig(this, path, looped);
    ALARM_STARTED = false;
    let seconds = setting(b"alarmSeconds", 10);
    if seconds > 0 && seconds < 600 {
        let set: SetInterval = core::mem::transmute(at(PLT_TIMER_SET_INTERVAL));
        set(ringtone_timer(this), seconds * 1000); // restarts the running timer
    }
}

unsafe extern "C" fn hook_ringtone(this: *mut u8, path: *const u8, looped: u32) {
    let set: SetInterval = core::mem::transmute(at(PLT_TIMER_SET_INTERVAL));
    set(ringtone_timer(this), FACTORY_STOP_MS);
    free_output();
    let orig: Play = core::mem::transmute(ORIG_RINGTONE);
    orig(this, path, looped)
}

type Runner = unsafe extern "C" fn(*mut u8);
static mut ORIG_TEST_ALARM: usize = 0;
static mut ORIG_TEST_WARNING: usize = 0;

unsafe extern "C" fn hook_test_alarm(this: *mut u8) {
    free_output();
    let orig: Runner = core::mem::transmute(ORIG_TEST_ALARM);
    orig(this)
}

unsafe extern "C" fn hook_test_warning(this: *mut u8) {
    free_output();
    let orig: Runner = core::mem::transmute(ORIG_TEST_WARNING);
    orig(this)
}
static mut ORIG_PM_REFRESH: usize = 0;
static mut CYCLE_START: i64 = -1;
static mut POWERED_SINCE: i64 = -1;
const WARMUP_SECONDS: i64 = 30;

fn pm_cycle(mode: i32) -> Option<(i64, i64)> {
    match mode {
        1 => Some((5 * 60, 30 * 60)),
        2 => Some((5 * 60, 60 * 60)),
        _ => None,
    }
}

unsafe fn sensor_power(this: *mut u8, on: bool) {
    let api = *(this.add(0x60) as *const *mut u8);
    let vtable = *(api as *const *const usize);
    let f: Runner = core::mem::transmute(*vtable.add(if on { 0x88 / 8 } else { 0x90 / 8 }));
    f(api)
}

unsafe fn next_poll(this: *mut u8) {
    let start: Runner = core::mem::transmute(at(PLT_TIMER_START));
    start(*(this.add(0x50) as *const *mut u8))
}

unsafe extern "C" fn hook_pm_refresh(this: *mut u8) {
    let orig: Runner = core::mem::transmute(ORIG_PM_REFRESH);
    let in_range: unsafe extern "C" fn(*const u8) -> u32 = core::mem::transmute(at(TIME_IN_RANGE));
    let cycle = pm_cycle(setting(b"pmMode", 0));
    let (on, period) = match cycle {
        Some(c) if in_range(this.add(0x70)) & 0xff == 0 => c,
        _ => {
            CYCLE_START = -1;
            POWERED_SINCE = -1;
            return orig(this);
        }
    };
    let now = monotonic_seconds();
    if CYCLE_START < 0 {
        CYCLE_START = now;
    }
    if (now - CYCLE_START) % period >= on {
        sensor_power(this, false);
        POWERED_SINCE = -1;
        return next_poll(this);
    }
    if POWERED_SINCE < 0 {
        sensor_power(this, true);
        POWERED_SINCE = now;
    }
    if now - POWERED_SINCE < WARMUP_SECONDS {
        return next_poll(this);
    }
    orig(this)
}

core::arch::global_asm!(
    ".global qp_json_tap",
    ".hidden qp_json_tap",
    "qp_json_tap:",
    "stp x29, x30, [sp, #-48]!",
    "mov x29, sp",
    "stp x0, x1, [sp, #16]",
    "str x8, [sp, #32]",
    "bl {scan}",
    "ldp x0, x1, [sp, #16]",
    "ldr x8, [sp, #32]",
    "ldp x29, x30, [sp], #48",
    "adrp x16, {plt}",
    "ldr x16, [x16, :lo12:{plt}]",
    "br x16",
    scan = sym scan_reply,
    plt = sym FROM_JSON_PLT,
);
extern "C" {
    fn qp_json_tap();
}

fn after<'a>(text: &'a [u8], key: &[u8]) -> Option<&'a [u8]> {
    let at = text.windows(key.len()).position(|w| w == key)?;
    Some(&text[at + key.len()..])
}

fn number(text: &[u8], key: &[u8]) -> Option<u32> {
    let mut rest = after(text, key)?;
    while let [b' ' | b':', tail @ ..] = rest {
        rest = tail;
    }
    let (mut whole, mut thousandths, mut place) = (0u32, 0u32, 100u32);
    let mut digits = 0;
    while let [c @ b'0'..=b'9', tail @ ..] = rest {
        if whole < 100_000 {
            whole = whole * 10 + (c - b'0') as u32;
        }
        digits += 1;
        rest = tail;
    }
    if digits == 0 {
        return None;
    }
    if let [b'.', tail @ ..] = rest {
        rest = tail;
        while let [c @ b'0'..=b'9', tail @ ..] = rest {
            thousandths += (c - b'0') as u32 * place;
            place /= 10;
            rest = tail;
        }
    }
    Some(whole * 1000 + thousandths)
}

fn outdoor(reply: &[u8]) -> Option<(u32, u32)> {
    let weather = after(reply, b"\"weather\"")?;
    after(weather, b"\"pub_time\"")?;
    let humidity = number(weather, b"\"humidity\"")?;
    let dust = number(weather, b"\"pm25\"")?;
    Some(((humidity + 5) / 10, (dust + 500) / 1000))
}

fn put(out: &mut [u8], at: &mut usize, text: &[u8]) {
    for &c in text {
        if *at < out.len() {
            out[*at] = c;
            *at += 1;
        }
    }
}

fn put_number(out: &mut [u8], at: &mut usize, mut value: u64) {
    let mut digits = [0u8; 20];
    let mut n = digits.len();
    loop {
        n -= 1;
        digits[n] = b'0' + (value % 10) as u8;
        value /= 10;
        if value == 0 {
            break;
        }
    }
    put(out, at, &digits[n..]);
}

unsafe fn save_outdoor(humidity: u32, dust: u32) {
    let mut now = [0i64; 2];
    syscall6(SYS_CLOCK_GETTIME, 0, now.as_mut_ptr() as usize, 0, 0, 0, 0); // wall clock
    let mut out = [0u8; 96];
    let mut n = 0;
    put(&mut out, &mut n, b"{\"humidity\":");
    put_number(&mut out, &mut n, humidity as u64);
    put(&mut out, &mut n, b",\"pm25\":");
    put_number(&mut out, &mut n, dust as u64);
    put(&mut out, &mut n, b",\"time\":");
    put_number(&mut out, &mut n, now[0] as u64);
    put(&mut out, &mut n, b"}");
    let tmp = b"/tmp/qp_outdoor.tmp\0";
    let fd = syscall6(SYS_OPENAT, AT_FDCWD, tmp.as_ptr() as usize, 0o1101, 0o644, 0, 0);
    if fd < 0 {
        return;
    }
    syscall6(SYS_WRITE, fd as usize, out.as_ptr() as usize, n, 0, 0, 0);
    syscall6(SYS_CLOSE, fd as usize, 0, 0, 0, 0, 0);
    let path = b"/tmp/qp_outdoor.json\0"; // swapped in whole, the screen never reads half a file
    syscall6(SYS_RENAMEAT, AT_FDCWD, tmp.as_ptr() as usize, AT_FDCWD, path.as_ptr() as usize, 0, 0);
}

unsafe extern "C" fn scan_reply(reply: *const *const u8) {
    let data = *reply;
    let size = *(data.add(4) as *const i32);
    let offset = *(data.add(16) as *const isize);
    if size <= 0 || size > 65_536 {
        return;
    }
    let text = core::slice::from_raw_parts(data.offset(offset), size as usize);
    if let Some((humidity, dust)) = outdoor(text) {
        save_outdoor(humidity, dust);
    }
}

const VENEER_AREA: usize = 0x200000; // within branch range of the program
const RET: u32 = 0xd65f_03c0;

fn branch(from: usize, to: usize) -> u32 {
    0x1400_0000 | ((to.wrapping_sub(from) >> 2) as u32 & 0x03ff_ffff)
}

unsafe fn flush(addr: usize, len: usize) {
    let mut p = addr & !63;
    while p < addr + len {
        asm!("dc cvau, {p}", p = in(reg) p);
        p += 64;
    }
    asm!("dsb ish");
    p = addr & !63;
    while p < addr + len {
        asm!("ic ivau, {p}", p = in(reg) p);
        p += 64;
    }
    asm!("dsb ish", "isb");
}

unsafe fn protect(addr: usize, prot: usize) -> bool {
    syscall6(SYS_MPROTECT, addr & !0xfff, 0x1000, prot, 0, 0, 0) == 0
}

unsafe fn write_code(addr: usize, word: u32) {
    if protect(addr, 3) {
        core::ptr::write_volatile(addr as *mut u32, word);
        protect(addr, 5);
        flush(addr, 4);
    }
}

unsafe fn veneer(slot: usize, target: usize) -> usize {
    core::ptr::write_volatile(slot as *mut u32, 0x5800_0050);
    core::ptr::write_volatile((slot + 4) as *mut u32, 0xd61f_0200);
    core::ptr::write_volatile((slot + 8) as *mut usize, target);
    slot
}

unsafe fn trampoline(slot: usize, site: usize) -> usize {
    core::ptr::write_volatile(slot as *mut u32, core::ptr::read_volatile(site as *const u32));
    core::ptr::write_volatile((slot + 4) as *mut u32, branch(slot + 4, site + 4));
    slot
}

unsafe fn install_hooks() -> bool {
    let page = syscall6(SYS_MMAP, VENEER_AREA, 0x1000, 3, 0x02 | 0x20 | 0x100000, usize::MAX, 0);
    if page as usize != VENEER_AREA {
        return false;
    }
    let v = VENEER_AREA;
    let brightness = veneer(v, hook_brightness as *const () as usize);
    let overlimit = veneer(v + 16, hook_overlimit as *const () as usize);
    let ringtone = veneer(v + 32, hook_ringtone as *const () as usize);
    let pm = veneer(v + 48, hook_pm_refresh as *const () as usize);
    let target = veneer(v + 96, hook_target as *const () as usize);
    let alarm = veneer(v + 112, hook_alarm_play as *const () as usize);
    let silence = veneer(v + 128, hook_overlimit_stop as *const () as usize);
    let json = veneer(v + 144, qp_json_tap as *const () as usize);
    ORIG_OVERLIMIT = trampoline(v + 64, at(PLAY_OVERLIMIT));
    ORIG_RINGTONE = trampoline(v + 72, at(PLAY_RINGTONE));
    ORIG_PM_REFRESH = trampoline(v + 80, at(PM_REFRESH));
    let test_alarm = veneer(v + 160, hook_test_alarm as *const () as usize);
    let test_warning = veneer(v + 176, hook_test_warning as *const () as usize);
    ORIG_TEST_ALARM = trampoline(v + 192, at(TEST_ALARM));
    ORIG_TEST_WARNING = trampoline(v + 200, at(TEST_WARNING));
    if syscall6(SYS_MPROTECT, VENEER_AREA, 0x1000, 5, 0, 0, 0) != 0 {
        return false;
    }
    flush(VENEER_AREA, 208);

    write_code(at(AUTO_BRIGHTNESS_TAIL), branch(at(AUTO_BRIGHTNESS_TAIL), brightness));
    write_code(at(SCREEN_ON_TAIL), branch(at(SCREEN_ON_TAIL), brightness));
    write_code(at(TARGET_CALL), branch(at(TARGET_CALL), target) | 0x8000_0000); // bl
    write_code(at(PLAY_OVERLIMIT), branch(at(PLAY_OVERLIMIT), overlimit));
    write_code(at(PLAY_RINGTONE), branch(at(PLAY_RINGTONE), ringtone));
    write_code(at(TEST_ALARM), branch(at(TEST_ALARM), test_alarm));
    write_code(at(TEST_WARNING), branch(at(TEST_WARNING), test_warning));
    write_code(at(PM_REFRESH), branch(at(PM_REFRESH), pm));
    write_code(at(PLAY_ALARM_TAIL), branch(at(PLAY_ALARM_TAIL), alarm));
    write_code(at(OL_STOP_RECOVERED), branch(at(OL_STOP_RECOVERED), silence) | 0x8000_0000); // bl
    write_code(at(OL_STOP_BUTTON), branch(at(OL_STOP_BUTTON), silence) | 0x8000_0000);
    write_code(at(FROM_JSON_CALL), branch(at(FROM_JSON_CALL), json) | 0x8000_0000); // bl
    write_code(at(CHECK_UPDATE_AUTO), RET);
    write_code(at(APP_UPGRADE), RET);
    true
}

unsafe fn right_program() -> bool {
    let mut link = [0u8; 64];
    let n = syscall6(
        SYS_READLINKAT,
        AT_FDCWD,
        b"/proc/self/exe\0".as_ptr() as usize,
        link.as_mut_ptr() as usize,
        link.len(),
        0,
        0,
    );
    let size = file_size(b"/proc/self/exe\0");
    if n < 0 || !APP_PATHS.iter().any(|&path| &link[..n as usize] == path) || (size != APP_SIZE && size != APP_SIZE_0181) {
        return false; // a child process (shell etc.) or another firmware
    }
    OTHER_BUILD = size == APP_SIZE_0181;
    let points = if OTHER_BUILD { &EXPECTED_0181 } else { &EXPECTED };
    if !points.iter().all(|&(addr, word)| core::ptr::read_volatile(addr as *const u32) == word) {
        return false;
    }
    FROM_JSON_PLT = at(PLT_FROM_JSON);
    true
}

unsafe fn load_pack() -> Option<(*const u8, *const u8, *const u8)> {
    let size = file_size(PACK);
    if size < 16 {
        return None;
    }
    let fd = syscall6(SYS_OPENAT, AT_FDCWD, PACK.as_ptr() as usize, 0, 0, 0, 0);
    if fd < 0 {
        return None;
    }
    let map = syscall6(SYS_MMAP, 0, size as usize, 1, 2, fd as usize, 0); // PROT_READ, MAP_PRIVATE
    syscall6(SYS_CLOSE, fd as usize, 0, 0, 0, 0, 0);
    if map < 0 {
        return None;
    }
    let base = map as usize as *const u8;
    let word = |at: usize| unsafe { u32::from_le_bytes(*(base.add(at) as *const [u8; 4])) as usize };
    let (tree, names, data) = (word(4), word(8), word(12));
    if core::slice::from_raw_parts(base, 4) != if OTHER_BUILD { b"QPM2" } else { b"QPM1" } || 16 + tree + names + data != size as usize {
        return None;
    }
    Some((base.add(16), base.add(16 + tree), base.add(16 + tree + names)))
}

unsafe extern "C" fn init() {
    if !right_program() {
        return;
    }
    let Some((tree, names, data)) = load_pack() else {
        log(b"qpmods: no screens pack, nothing is changed\n");
        return;
    };
    let register: unsafe extern "C" fn(i32, *const u8, *const u8, *const u8) -> u32 =
        core::mem::transmute(at(PLT_REGISTER_RESOURCE));
    register(2, tree, names, data);
    if install_hooks() {
        log(b"qpmods: screens and code hooks are on\n");
    } else {
        log(b"qpmods: screens are on, code hooks are OFF\n");
    }
}

#[used]
#[link_section = ".init_array"]
static INIT: unsafe extern "C" fn() = init;
