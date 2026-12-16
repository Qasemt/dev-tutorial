# 🖥️ Slint dashboard for Linux boards

Build a small native dashboard in Rust and Slint that shows live CPU, memory, and temperature on the board's own display.

> 📌 **Scope.** Board: ARM64 (RK3568 class), 2 GB RAM, a local display (HDMI, LCD, or touch panel), Buildroot or Debian.
> Host: Debian/Ubuntu x86_64. Slint `1.19`, Rust edition `2024`.
> The text follows Simplified Technical English (ASD-STE100) at about 80%.
>
> ⚠️ **Status.** The code on this page is not compiled or tested yet — on the PC or on a board. Do a check before you use it in a product.
> <!-- UNVERIFIED: needs a check on real hardware -->

New to Rust? Read the [Rust handbook](./rust-handbook.md) first, at minimum to the [Traits](./rust-handbook.md#traits) section.

---

## 🎯 Why Slint on a board

| | Slint | Web UI in a webview |
| :--- | :--- | :--- |
| Display stack | Draws straight to the screen (DRM/KMS). No X11, no Wayland | Needs GTK + WebKit + X11 or Wayland |
| CPU without a GPU | Software renderer, made for weak CPUs | HTML/CSS layout is heavy on a weak CPU |
| Start time | Fast: one native binary | Slow: the web engine starts first |
| UI language | `.slint` files, similar to QML | HTML / CSS / JS |

⚠️ **License.** On an embedded device, Slint is free under GPLv3 only. For a closed-source product, buy a commercial license. Read the current terms on [slint.dev](https://slint.dev/) before you ship.

---

## 🗺️ How it works

```text
            ┌─────────────── one binary ───────────────┐
            │                                          │
 /proc  ──► │  stats.rs ──► main.rs ──properties──► app.slint  │ ──► screen
 /sys       │  (no GUI)    (Rust)  ◄──callbacks───  (UI)       │ ◄── touch / mouse
            │                                          │
            └──────────────────────────────────────────┘
                     backend: winit on the PC  ·  linuxkms on the board
```

- **Properties** send data from Rust to the UI (`ui.set_cpu(0.42)`).
- **Callbacks** send events from the UI to Rust (a button calls `root.refresh()`).
- `stats.rs` has no GUI code. You can test it with `cargo test` with no display.
- The same code runs on the PC (in a window) and on the board (full screen). A Cargo feature selects the backend.

---

## 🗂️ Project layout

```text
board_dashboard/
├── Cargo.toml
├── build.rs          compiles ui/app.slint to Rust at build time
├── ui/
│   └── app.slint     the UI: layout, colors, widgets
└── src/
    ├── main.rs       wiring: timer, properties, callbacks
    └── stats.rs      reads /proc and /sys — no GUI code
```

## 1️⃣ Make the project

1. Make a new project:

   ```bash
   cargo new board_dashboard
   cd board_dashboard
   ```

2. Replace `Cargo.toml` with this:

   ```toml
   [package]
   name = "board_dashboard"
   version = "0.1.0"
   edition = "2024"

   [dependencies]
   slint = { version = "1.19", default-features = false, features = ["std", "compat-1-2"] }

   [build-dependencies]
   slint-build = "1.19"

   [features]
   default = ["desktop"]
   # PC preview: a normal window (X11/Wayland), same software renderer as the board
   desktop = ["slint/backend-winit", "slint/renderer-software"]
   # Board: draw straight to the screen with DRM/KMS, no X11/Wayland
   board = ["slint/backend-linuxkms-noseat", "slint/renderer-software"]
   ```

   📌 The PC preview uses the software renderer too. Then the PC shows the same pixels as the board.

3. Make `build.rs` in the project root:

   ```rust
   fn main() {
       // Compile the .slint file to Rust at build time. "fluent-dark" = dark built-in widgets.
       let config = slint_build::CompilerConfiguration::new().with_style("fluent-dark".into());
       slint_build::compile_with_config("ui/app.slint", config).expect("the .slint file must compile");
   }
   ```

## 2️⃣ Write the UI

Make `ui/app.slint`. The window is 800 × 480, a common 7-inch LCD size.

```slint
import { Button, Switch, ListView } from "std-widgets.slint";

// One status card: a title, a big value, and a level bar.
component Card inherits Rectangle {
    in property <string> title;
    in property <string> value;
    in property <float> level; // 0.0 .. 1.0
    border-radius: 12px;
    background: #1c2430;

    VerticalLayout {
        padding: 16px;
        spacing: 10px;
        Text {
            text: root.title;
            color: #8b98ac;
            font-size: 14px;
        }
        Text {
            text: root.value;
            color: #f0f3f6;
            font-size: 34px;
            font-weight: 700;
        }
        Rectangle {
            height: 8px;
            border-radius: 4px;
            background: #2b3545;
            Rectangle {
                x: 0;
                width: parent.width * clamp(root.level, 0, 1);
                border-radius: 4px;
                // green → amber → red
                background: root.level < 0.6 ? #3fb950 : root.level < 0.85 ? #d29922 : #f85149;
                animate width { duration: 400ms; }
            }
        }
    }
}

export component Dashboard inherits Window {
    title: "Board dashboard";
    width: 800px;
    height: 480px;
    background: #0e131a;

    // Rust → UI
    in property <string> hostname;
    in property <string> uptime;
    in property <float> cpu;
    in property <float> ram;
    in property <string> ram-text;
    in property <float> temp-level;
    in property <string> temp-text;
    in property <[string]> log-lines;

    // UI ↔ Rust
    in-out property <bool> paused;

    // UI → Rust
    callback refresh();
    callback clear-log();

    VerticalLayout {
        padding: 20px;
        spacing: 16px;

        HorizontalLayout {
            Text {
                text: root.hostname;
                color: #f0f3f6;
                font-size: 20px;
                font-weight: 600;
            }
            Text {
                text: "uptime " + root.uptime;
                color: #8b98ac;
                font-size: 14px;
                horizontal-alignment: right;
                vertical-alignment: center;
            }
        }

        HorizontalLayout {
            spacing: 16px;
            Card {
                title: "CPU";
                value: Math.round(root.cpu * 100) + " %";
                level: root.cpu;
            }
            Card {
                title: "Memory";
                value: root.ram-text;
                level: root.ram;
            }
            Card {
                title: "Temperature";
                value: root.temp-text;
                level: root.temp-level;
            }
        }

        Rectangle {
            border-radius: 12px;
            background: #1c2430;
            ListView {
                for line in root.log-lines: Text {
                    text: line;
                    color: #c9d1d9;
                    font-size: 13px;
                    height: 22px;
                    x: 12px;
                    vertical-alignment: center;
                }
            }
        }

        HorizontalLayout {
            spacing: 12px;
            alignment: end;
            Switch {
                text: "Pause";
                checked <=> root.paused;
            }
            Button {
                text: "Refresh now";
                clicked => { root.refresh(); }
            }
            Button {
                text: "Clear log";
                clicked => { root.clear-log(); }
            }
        }
    }
}
```

💡 **Preview with no build.** Open [SlintPad](https://slintpad.com/), paste this file, and see the UI in the browser. Change a color or a size, and the preview changes at once. The values are empty there, because Rust does not run in SlintPad.

| Slint syntax | Meaning |
| :--- | :--- |
| `in property <T> x;` | Rust writes it, the UI reads it |
| `in-out property <T> x;` | Both sides can write it |
| `callback name();` | The UI calls it, Rust handles it |
| `checked <=> root.paused;` | Two-way binding |
| `a ? b : c` | Condition in a binding. It updates automatically |
| `animate width { ... }` | Smooth change when the value changes |
| `for item in model: Text { }` | One element per item in a list |

## 3️⃣ Read the board status

Make `src/stats.rs`. It reads Linux files only. It has no GUI code and has its own tests.

```rust
//! Read board status from /proc and /sys. No GUI code here.

use std::fs;

/// CPU time counters from the first line of /proc/stat.
#[derive(Clone, Copy, Default)]
pub struct CpuTimes {
    idle: u64,
    total: u64,
}

pub fn parse_cpu_times(stat: &str) -> Option<CpuTimes> {
    let line = stat.lines().next()?;
    let values: Vec<u64> = line
        .split_whitespace()
        .skip(1) // the "cpu" label
        .filter_map(|v| v.parse().ok())
        .collect();
    if values.len() < 4 {
        return None;
    }
    let idle = values[3] + values.get(4).copied().unwrap_or(0); // idle + iowait
    Some(CpuTimes { idle, total: values.iter().sum() })
}

/// CPU load between two samples, from 0.0 to 1.0.
pub fn cpu_load(prev: CpuTimes, now: CpuTimes) -> f32 {
    let total = now.total.saturating_sub(prev.total);
    let idle = now.idle.saturating_sub(prev.idle);
    if total == 0 { 0.0 } else { 1.0 - idle as f32 / total as f32 }
}

/// (total, available) memory in KiB from /proc/meminfo.
pub fn parse_meminfo(text: &str) -> Option<(u64, u64)> {
    let field = |name: &str| {
        text.lines()
            .find(|l| l.starts_with(name))?
            .split_whitespace()
            .nth(1)?
            .parse::<u64>()
            .ok()
    };
    Some((field("MemTotal:")?, field("MemAvailable:")?))
}

/// Uptime in seconds → "3d 04:12" or "04:12".
pub fn format_uptime(seconds: u64) -> String {
    let (d, h, m) = (seconds / 86_400, seconds / 3_600 % 24, seconds / 60 % 60);
    if d > 0 { format!("{d}d {h:02}:{m:02}") } else { format!("{h:02}:{m:02}") }
}

pub fn read_cpu_times() -> CpuTimes {
    fs::read_to_string("/proc/stat")
        .ok()
        .and_then(|s| parse_cpu_times(&s))
        .unwrap_or_default()
}

pub fn read_memory() -> Option<(u64, u64)> {
    parse_meminfo(&fs::read_to_string("/proc/meminfo").ok()?)
}

pub fn read_uptime() -> u64 {
    fs::read_to_string("/proc/uptime")
        .ok()
        .and_then(|s| s.split('.').next()?.parse().ok())
        .unwrap_or(0)
}

/// SoC temperature in °C. `None` if the board has no thermal zone.
pub fn read_temperature() -> Option<f32> {
    let milli: f32 = fs::read_to_string("/sys/class/thermal/thermal_zone0/temp")
        .ok()?
        .trim()
        .parse()
        .ok()?;
    Some(milli / 1000.0)
}

pub fn read_hostname() -> String {
    fs::read_to_string("/proc/sys/kernel/hostname")
        .map(|s| s.trim().to_string())
        .unwrap_or_else(|_| "unknown".to_string())
}

#[cfg(test)]
mod tests {
    use super::*;

    #[test]
    fn parses_proc_stat() {
        let t = parse_cpu_times("cpu  100 0 50 800 50 0 0 0 0 0\ncpu0 1 2 3 4").unwrap();
        assert_eq!((t.idle, t.total), (850, 1000));
    }

    #[test]
    fn computes_cpu_load() {
        let a = CpuTimes { idle: 800, total: 1000 };
        let b = CpuTimes { idle: 850, total: 1100 };
        assert!((cpu_load(a, b) - 0.5).abs() < 1e-6);
    }

    #[test]
    fn parses_meminfo() {
        let text = "MemTotal:  2000000 kB\nMemFree: 1 kB\nMemAvailable:  1500000 kB\n";
        assert_eq!(parse_meminfo(text), Some((2_000_000, 1_500_000)));
    }

    #[test]
    fn formats_uptime() {
        assert_eq!(format_uptime(3_725), "01:02");
        assert_eq!(format_uptime(90_061), "1d 01:01");
    }
}
```

📌 `thermal_zone0` is the SoC sensor on most Rockchip boards. On other boards the number can be different. Find it with `cat /sys/class/thermal/thermal_zone*/type`.

## 4️⃣ Connect Rust to the UI

Replace `src/main.rs` with this:

```rust
mod stats;

use slint::{Model, ModelRc, SharedString, Timer, TimerMode, VecModel};
use std::cell::Cell;
use std::rc::Rc;
use std::time::Duration;

slint::include_modules!(); // the `Dashboard` type from ui/app.slint

const MAX_LOG_LINES: usize = 50;
const TEMP_MAX_C: f32 = 85.0; // full bar; check the SoC datasheet for your board

fn main() -> Result<(), slint::PlatformError> {
    let ui = Dashboard::new()?;
    ui.set_hostname(stats::read_hostname().into());

    // The log list: Rust keeps the model, the UI shows it.
    let log = Rc::new(VecModel::<SharedString>::default());
    ui.set_log_lines(ModelRc::from(log.clone()));

    // One update step. `prev` keeps the last CPU sample between calls.
    let prev = Rc::new(Cell::new(stats::read_cpu_times()));
    let update = {
        let ui = ui.as_weak();
        let log = log.clone();
        move || {
            let Some(ui) = ui.upgrade() else { return };
            let now = stats::read_cpu_times();
            let cpu = stats::cpu_load(prev.replace(now), now);
            ui.set_cpu(cpu);
            ui.set_uptime(stats::format_uptime(stats::read_uptime()).into());

            if let Some((total, avail)) = stats::read_memory() {
                let used = total - avail;
                ui.set_ram(used as f32 / total as f32);
                ui.set_ram_text(format!("{} / {} MB", used / 1024, total / 1024).into());
            }

            match stats::read_temperature() {
                Some(t) => {
                    ui.set_temp_level(t / TEMP_MAX_C);
                    ui.set_temp_text(format!("{t:.1} °C").into());
                }
                None => ui.set_temp_text("n/a".into()),
            }

            if cpu > 0.85 {
                log.push(format!("[{}] high CPU load: {:.0} %", stats::format_uptime(stats::read_uptime()), cpu * 100.0).into());
                if log.row_count() > MAX_LOG_LINES {
                    log.remove(0);
                }
            }
        }
    };
    let update = Rc::new(update);

    // UI → Rust: button callbacks
    ui.on_refresh({
        let update = update.clone();
        let log = log.clone();
        move || {
            update();
            log.push("manual refresh".into());
        }
    });
    ui.on_clear_log({
        let log = log.clone();
        move || log.set_vec(Vec::new())
    });

    // Rust → UI: update once per second. The timer must stay alive, so keep it in a variable.
    let timer = Timer::default();
    timer.start(TimerMode::Repeated, Duration::from_secs(1), {
        let ui = ui.as_weak();
        let update = update.clone();
        move || {
            if ui.upgrade().is_some_and(|ui| !ui.get_paused()) {
                update();
            }
        }
    });

    update();
    log.push("dashboard started".into());
    ui.run()
}
```

| Rule | Why |
| :--- | :--- |
| Use `ui.as_weak()` in closures | A strong handle in a closure that the UI owns makes a reference cycle: memory is never freed |
| Keep `timer` in a variable | When `timer` is dropped, it stops |
| Names change between Slint and Rust | `ram-text` in `.slint` → `set_ram_text()` in Rust, `clear-log` → `on_clear_log()` |
| Change the UI only on the UI thread | From another thread, use `slint::invoke_from_event_loop` or `upgrade_in_event_loop` |

## 5️⃣ Run on the PC

1. Run the tests (no display necessary):

   ```bash
   cargo test
   ```

2. Open the dashboard in a window:

   ```bash
   cargo run
   ```

   <!-- UNVERIFIED: needs a check on real hardware -->

## 6️⃣ Build for the board

The `board` feature removes the window backend and adds `linuxkms`. The binary then draws straight to `/dev/dri/card*` and reads input from `/dev/input/*`.

1. Add the target:

   ```bash
   rustup target add aarch64-unknown-linux-gnu
   ```

2. Tell Cargo which linker to use. Put this in `.cargo/config.toml` in the project root:

   ```toml
   [target.aarch64-unknown-linux-gnu]
   linker = "<CROSS_GCC>"
   ```

   | Board OS | `<CROSS_GCC>` |
   | :--- | :--- |
   | Buildroot | The Buildroot SDK compiler: `<BUILDROOT_OUTPUT>/host/bin/aarch64-buildroot-linux-gnu-gcc`. It already knows the board's sysroot |
   | Debian / Ubuntu | `aarch64-linux-gnu-gcc` (package `gcc-aarch64-linux-gnu`) plus the board's libraries in a sysroot |

3. Build:

   ```bash
   cargo build --release --target aarch64-unknown-linux-gnu --no-default-features --features board
   ```

   <!-- UNVERIFIED: needs a check on real hardware -->

4. Copy `target/aarch64-unknown-linux-gnu/release/board_dashboard` to the board.

⚠️ **The step people miss: the libraries on the board.** The `linuxkms` backend links against system libraries. The board image, and the sysroot that you link against, must have them:

| Library | Use | Buildroot | Debian |
| :--- | :--- | :--- | :--- |
| libinput | Touch, mouse, keyboard | `BR2_PACKAGE_LIBINPUT` | `libinput10` |
| libudev | Device discovery | `BR2_PACKAGE_EUDEV` (or systemd) | `libudev1` |
| libxkbcommon | Keyboard layouts | `BR2_PACKAGE_LIBXKBCOMMON` | `libxkbcommon0` |
| A TTF font | Text. With no font, the UI has no text | `BR2_PACKAGE_DEJAVU` | `fonts-dejavu-core` |

<!-- UNVERIFIED: needs a check on real hardware — exact library list for slint 1.19 linuxkms + software renderer -->

## 7️⃣ Run on the board

1. Stop all other programs that use the display (a desktop, X11, Weston). Only one program can control the screen at a time.

2. Run the dashboard as root. The `noseat` backend needs direct access to `/dev/dri` and `/dev/input`:

   ```bash
   ./board_dashboard
   ```

   <!-- UNVERIFIED: needs a check on real hardware -->

3. To start it at boot, use the boot system of the board:

   <details><summary><b>Debian: systemd unit</b></summary>

   Put this in `/etc/systemd/system/board-dashboard.service`:

   ```systemd
   [Unit]
   Description=Board dashboard (Slint)
   After=systemd-udev-settle.service

   [Service]
   ExecStart=/usr/local/bin/board_dashboard
   Restart=on-failure

   [Install]
   WantedBy=multi-user.target
   ```

   Then turn it on:

   ```bash
   sudo systemctl daemon-reload
   sudo systemctl enable --now board-dashboard.service
   ```

   </details>

   <details><summary><b>Buildroot: BusyBox init script</b></summary>

   Put this in `/etc/init.d/S99dashboard` and make it executable (`chmod +x`):

   ```sh
   #!/bin/sh
   case "$1" in
       start) start-stop-daemon -S -b -m -p /var/run/dashboard.pid -x /usr/bin/board_dashboard ;;
       stop)  start-stop-daemon -K -p /var/run/dashboard.pid ;;
       *)     echo "Usage: $0 {start|stop}"; exit 1 ;;
   esac
   ```

   </details>

   <!-- UNVERIFIED: needs a check on real hardware -->

## 🩺 Troubleshooting

| Problem | Usual cause | What to do |
| :--- | :--- | :--- |
| `Permission denied` on `/dev/dri/card0` | Not root, or no access to the device | Run as root, or add the user to the `video` and `input` groups |
| Black screen, no error | Another program controls the display | Stop X11, Wayland, or Weston first |
| The UI shows boxes, but no text | No font on the board | Install a TTF font (see step 6) |
| Touch does not work | libinput cannot open `/dev/input/event*` | Check the permissions. Test with `evtest` if it is installed |
| The binary does not start: `GLIBC_2.xx not found` | Built against a newer glibc than the board has | Link with the board's own sysroot (Buildroot SDK), or see [Cross-compile](./rust-handbook.md#cross-compile) |
| The temperature card shows `n/a` | No `thermal_zone0` | Find the correct zone, then change the path in `stats.rs` |

## 🔗 Resources

| Resource | Use it for |
| :--- | :--- |
| 📖 [Slint docs](https://docs.slint.dev/) | Language reference, widgets, Rust API |
| 🧪 [SlintPad](https://slintpad.com/) | Edit `.slint` code in the browser and see the result |
| 🎨 [Slint demos](https://slint.dev/demos) | Live demos. *Energy Monitor* is close to a board HMI |
| 🦀 [Rust handbook](./rust-handbook.md) | The Rust basics that this page uses |
