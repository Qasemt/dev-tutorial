# 🦀 Rust handbook

A desk reference to learn Rust step by step and to find a syntax or command fast.

> 📌 **Scope.** Host: Debian/Ubuntu x86_64. Tested with `rustc 1.99.0`, `cargo 1.99.0`, edition `2024`.
> All `rust` examples on this page compile with that version.
> The text follows Simplified Technical English (ASD-STE100) at about 80%: short sentences, one instruction per step, active voice.
>
> 🔤 **Placeholders.** In a command, `<UPPER_CASE>` is a value that you replace — for example `<CRATE>` is a crate name. A name such as `my_app` or `serde` is an example only, with the word *Example* in front of it.

**Contents**

- 🧭 [Learning path](#learning-path)
- ⚙️ [Install and set up](#install)
- 📦 [Cargo and the toolset](#cargo)
- 🔤 [Basic syntax](#syntax)
- 🔑 [Ownership and borrowing](#ownership)
- 🧱 [Structs, enums, and match](#structs-enums)
- 🚨 [Error handling](#errors)
- 🧩 [Traits and generics](#traits)
- 📚 [Collections and strings](#collections)
- 🔁 [Iterators and closures](#iterators)
- 🗂️ [Modules and project layout](#modules)
- 🧪 [Tests](#tests)
- 🧵 [Threads and smart pointers](#concurrency)
- 🏛️ [Sample: clean architecture](#clean-architecture)
- 🔧 [Cross-compile for ARM boards](#cross-compile)
- 💎 [Field tips](#field-tips)
- 🩺 [Compiler errors you will see first](#compiler-errors)
- 🔗 [Resources](#resources)

---

<a id="learning-path"></a>

## 🧭 Learning path

Do one row per week. Read the chapter in *The Rust Programming Language* ("the Book"), then do the practice.
Do not skip ownership (week 2). All the other topics use it.

| Week | Topic | The Book | Practice |
| :--- | :--- | :--- | :--- |
| 1 | Setup, variables, functions, control flow | Ch. 1–3 | Write the guessing game (Ch. 2) |
| 2 | 🔑 Ownership, borrowing, slices | Ch. 4 | Fix each `E0382` / `E0502` error yourself — do not copy the fix |
| 3 | Structs, enums, `match`, `Option` | Ch. 5–6 | Model a board config as a struct + enum |
| 4 | Modules, collections, error handling | Ch. 7–9 | Parse a config file into a `HashMap`, return `Result` |
| 5 | Generics, traits, lifetimes | Ch. 10 | Write one trait with two `impl` blocks |
| 6 | Tests, a small CLI tool | Ch. 11–12 | Do the `minigrep` project |
| 7 | Closures, iterators, Cargo | Ch. 13–14 | Change your `for` loops to iterator chains |
| 8 | Smart pointers, threads | Ch. 15–16 | A worker pool with `mpsc` + `Arc<Mutex<T>>` |
| 9+ | Async, patterns, advanced features | Later chapters | A real tool for your work |

✅ Do [Rustlings](https://github.com/rust-lang/rustlings) exercises in parallel with the Book. They are short and the compiler tells you the next step.

---

<a id="install"></a>

## ⚙️ Install and set up

1. Install `rustup` (the official toolchain installer):

   ```bash
   curl --proto '=https' --tlsv1.2 -sSf https://sh.rustup.rs | sh
   ```

2. Load the new `PATH` in the current shell:

   ```bash
   . "$HOME/.cargo/env"
   ```

3. Make sure that the tools work:

   ```bash
   rustc --version
   cargo --version
   ```

4. Add the linter, the formatter, and the standard-library source (the editor needs it):

   ```bash
   rustup component add clippy rustfmt rust-src
   ```

5. Install the VS Code extensions. See [VS Code extensions](#vscode-extensions) below.

<details><summary><b>rustup cheatsheet</b></summary>

| Command | What it does |
| :--- | :--- |
| `rustup update` | Update all installed toolchains |
| `rustup show` | Show the active toolchain and installed targets |
| `rustup toolchain install <CHANNEL>` | Install one more toolchain. `<CHANNEL>` is `stable`, `beta`, `nightly`, or a version such as `1.99`. Example: `rustup toolchain install nightly` |
| `rustup override set <CHANNEL>` | Use that toolchain in the current directory only. Example: `rustup override set nightly` |
| `rustup target add <TARGET>` | Add a cross-compile target (see [Cross-compile](#cross-compile)) |
| `rustup target list --installed` | List the installed targets |
| `rustup doc --book` | Open the Book offline |
| `rustup doc --std` | Open the standard-library docs offline |

</details>

💡 The offline docs (`rustup doc`) work on a machine with no internet. This is useful on a lab network.

<a id="vscode-extensions"></a>

### 🧩 VS Code extensions

| | Extension | ID | What it gives you |
| :--- | :--- | :--- | :--- |
| ✅ Must | **rust-analyzer** | `rust-lang.rust-analyzer` | Completion, go to definition, inline types, errors while you type, refactors. The official Rust language server |
| ✅ Must | **CodeLLDB** | `vadimcn.vscode-lldb` | Debugger: breakpoints, variables, step through code |
| 👍 Good | **Even Better TOML** | `tamasfe.even-better-toml` | Syntax and checks for `Cargo.toml` and other `.toml` files |
| 👍 Good | **Dependi** | `fill-labs.dependi` | Shows the latest version of each crate in `Cargo.toml` |
| 👍 Good | **Error Lens** | `usernamehw.errorlens` | Shows the compiler message on the same line as the error |
| 🎨 Slint only | **Slint** | `Slint.slint` | Syntax, completion, and live preview for `.slint` files. See [Slint dashboard](./slint-board-dashboard.md) |

⚠️ Do not install the old **Rust** extension (`rust-lang.rust`) or **crates** (`serayuzgur.crates`). Both are deprecated. The old Rust extension also conflicts with rust-analyzer.

Install all of them from the terminal:

```bash
code --install-extension rust-lang.rust-analyzer
code --install-extension vadimcn.vscode-lldb
code --install-extension tamasfe.even-better-toml
code --install-extension fill-labs.dependi
code --install-extension usernamehw.errorlens
```

📌 **Share the list with your team.** Put this in `.vscode/extensions.json` in the project. VS Code then asks each person to install the missing extensions:

```json
{
  "recommendations": [
    "rust-lang.rust-analyzer",
    "vadimcn.vscode-lldb",
    "tamasfe.even-better-toml",
    "fill-labs.dependi",
    "usernamehw.errorlens"
  ]
}
```

Useful settings for `.vscode/settings.json`:

```json
{
  "[rust]": {
    "editor.defaultFormatter": "rust-lang.rust-analyzer",
    "editor.formatOnSave": true
  },
  "rust-analyzer.check.command": "clippy"
}
```

- `formatOnSave` runs `rustfmt` on each save.
- `check.command: clippy` shows Clippy warnings while you type (see [Field tips](#field-tips)).

💡 **Debug in 3 steps:** put a breakpoint (click left of the line number) → open `main.rs` → click **Debug** above `fn main()`. rust-analyzer adds this button; CodeLLDB runs it. No `launch.json` is necessary.
<!-- UNVERIFIED: needs a check on real hardware -->

---

<a id="cargo"></a>

## 📦 Cargo and the toolset

### 🧰 What is what

Rust has a small set of official tools. Each tool has one job.

| Name | What it is | Similar to (Python / Node.js) |
| :--- | :--- | :--- |
| `rustup` | Installs and updates Rust toolchains and targets | `pyenv` / `nvm` |
| `rustc` | The compiler. Cargo calls it for you | `gcc` for C |
| `cargo` | Build tool + package manager + test runner | `pip` + `venv` + `pytest` / `npm` |
| **crate** | One compile unit: a binary (`main.rs`) or a library (`lib.rs`) | A module / a package |
| **package** | A `Cargo.toml` plus one or more crates | A project with `pyproject.toml` / `package.json` |
| `Cargo.toml` | The manifest: name, version, edition, dependencies | `pyproject.toml` / `package.json` |
| `Cargo.lock` | The exact versions of all dependencies. Cargo writes it | `poetry.lock` / `package-lock.json` |
| [crates.io](https://crates.io/) | The public crate registry | PyPI / npm registry |
| [docs.rs](https://docs.rs/) | Docs for each crate on crates.io, built automatically | Read the Docs |
| `target/` | Build output. Do not commit it | `build/`, `dist/` |
| `~/.cargo/registry/` | Download cache for crates, shared by all projects | pip cache / npm cache |
| `~/.cargo/bin/` | Tools from `cargo install <CRATE>` | `pipx` / `npm install -g` |
| **edition** | A language version (`2021`, `2024`). Set per package. Crates of different editions work together | — |
| **workspace** | Many packages with one `Cargo.lock` and one `target/` | npm workspaces / monorepo |
| **feature** | Optional parts of a crate. Turn on with `features = [...]` | pip extras: `pkg[extra]` |
| **profile** | Build settings: `dev` (debug) and `release` | — |
| `clippy` | The linter | `pylint` / `eslint` |
| `rustfmt` | The formatter (`cargo fmt`) | `black` / `prettier` |
| `rust-analyzer` | The language server for the editor | `pylance` / `tsserver` |

📌 How they connect: `rustup` installs `rustc` + `cargo` → `cargo` reads `Cargo.toml` → downloads crates from crates.io → calls `rustc` → writes to `target/`.

💡 Rust has no virtual environment. Each project already has its own dependency list (`Cargo.toml` + `Cargo.lock`), so projects do not conflict.

### ⌨️ Cargo commands

Use Cargo for all work. Do not call `rustc` directly in a project.

| Command | What it does |
| :--- | :--- |
| `cargo new <NAME>` | Make a new binary project in a new folder `<NAME>`. Example: `cargo new my_app` makes `my_app/` |
| `cargo new --lib <NAME>` | Make a new library project. Example: `cargo new --lib my_lib` |
| `cargo check` | Find compile errors fast. It does not make a binary |
| `cargo build` | Build a debug binary in `target/debug/` |
| `cargo build --release` | Build an optimized binary in `target/release/` |
| `cargo run` | Build, then run |
| `cargo run -- <ARGS>` | Send `<ARGS>` to **your program**, not to Cargo. Everything after `--` goes to the program. Example: `cargo run -- --port 8080` (if your program has a `--port` option) |
| `cargo test` | Run all tests |
| `cargo clippy` | Run the linter. Read its advice — it teaches idiomatic Rust |
| `cargo fmt` | Format all code |
| `cargo add <CRATE>` | Add the crate `<CRATE>` to `[dependencies]` in `Cargo.toml`. Example: to add `serde` with its `derive` feature: `cargo add serde --features derive` |
| `cargo remove <CRATE>` | Remove the crate `<CRATE>` from `Cargo.toml`. Example: you no longer need `serde`, so remove it: `cargo remove serde` |
| `cargo update` | Update `Cargo.lock` within the version ranges |
| `cargo tree` | Show the dependency tree |
| `cargo doc --open` | Build docs for your code and all dependencies, then open them |
| `cargo clean` | Delete `target/` |

✅ Daily loop: `cargo check` → `cargo clippy` → `cargo test` → `cargo fmt`.

A minimal `Cargo.toml`. In this example the project is `my_app`, and it uses one crate, `serde` (JSON and other formats). Change both to your own:

```toml
[package]
name = "my_app"   # your project name
version = "0.1.0"
edition = "2024"

[dependencies]
serde = { version = "1", features = ["derive"] }   # example dependency

[profile.release]
strip = true   # remove symbols: smaller binary
lto = true     # link-time optimization: slower build, faster binary
```

📌 Commit `Cargo.lock` for a binary project. It makes the build repeatable.

---

<a id="syntax"></a>

## 🔤 Basic syntax

### Variables

A variable is immutable by default. Add `mut` to change it.

```rust
fn main() {
    let x = 5; // immutable
    let mut y = 10; // mutable
    y += x;
    let x = x * 2; // shadowing: a new variable with the same name
    const MAX: u32 = 100; // constant: the type is mandatory
    println!("x={x} y={y} max={MAX}");
}
```

### Primitive types

| Type | Examples | Note |
| :--- | :--- | :--- |
| Signed integer | `i8` `i16` `i32` `i64` `i128` `isize` | `i32` is the default |
| Unsigned integer | `u8` `u16` `u32` `u64` `u128` `usize` | Use `usize` for an index or a length |
| Float | `f32` `f64` | `f64` is the default |
| Boolean | `bool` | `true` / `false` |
| Character | `char` | 4 bytes, one Unicode scalar: `'ب'` is valid |
| Tuple | `(i32, &str)` | Access with `t.0`, `t.1` |
| Array | `[u8; 4]` | Fixed length, on the stack |
| Slice | `&[u8]`, `&str` | A view into data that something else owns |

⚠️ Integer overflow panics in a debug build. In a release build it wraps silently. Use `checked_add`, `wrapping_add`, or `saturating_add` when overflow is possible.

### Functions and control flow

The last expression without a semicolon is the return value. `if`, `match`, and `loop` are expressions: they give a value.

```rust
fn add(a: i32, b: i32) -> i32 {
    a + b // no semicolon: this is the return value
}

fn main() {
    let n = add(2, 3);
    let kind = if n % 2 == 0 { "even" } else { "odd" };

    for i in 0..3 {
        println!("i = {i}"); // 0, 1, 2 (the end is excluded)
    }

    let mut count = 0;
    let result = loop {
        count += 1;
        if count == 5 {
            break count * 10; // `loop` can return a value
        }
    };

    while count > 0 {
        count -= 1;
    }
    println!("{n} is {kind}, result = {result}");
}
```

<details><summary><b>Format macro cheatsheet</b></summary>

```rust
fn main() {
    let pi = 3.14159;
    let v = vec![1, 2];
    println!("{pi}"); // 3.14159
    println!("{pi:.2}"); // 3.14
    println!("{:>8}|", "right"); // right-align in 8 columns
    println!("{:<8}|", "left"); // left-align
    println!("{:08b}", 5u8); // 00000101
    println!("{:#x}", 255); // 0xff
    println!("{v:?}"); // [1, 2]  (Debug)
    println!("{v:#?}"); // Debug, pretty, one item per line
    eprintln!("to stderr");
    let s = format!("{}-{}", "a", 1); // to a String, no print
    dbg!(&s); // prints file, line, and value to stderr
}
```

</details>

### Block value or `return`?

These two look the same, but they do different things:

| Code | What it does |
| :--- | :--- |
| `value` (no `;`, last line of a block) | Gives the value of **that block**. The function continues after the block |
| `return value;` | Leaves **the whole function** immediately, also from inside a block |
| `value;` | Discards the value. The block gives `()` ("nothing") |

The body of a function is also a block. Thus the last expression of the body is the return value of the function.

```rust
fn describe(n: i32) -> String {
    let size = {
        if n < 0 {
            return String::from("negative"); // leaves describe()
        }
        if n < 10 { "small" } else { "big" } // value of the block: goes into `size`
    };
    // The block is complete, but the function continues here
    format!("{n} is {size}") // last expression of the body: the return value
}

fn main() {
    println!("{}", describe(-1)); // negative
    println!("{}", describe(5)); // 5 is small
    println!("{}", describe(50)); // 50 is big
}
```

✅ Use `return` only to leave early. `return x;` on the last line also works, but `cargo clippy` gives the warning `needless_return`.

⚠️ A `;` after the last expression is a common mistake. The compiler gives `E0308` (mismatched types) and tells you to remove the semicolon.

---

<a id="ownership"></a>

## 🔑 Ownership and borrowing

This is the core of Rust. Rust has no garbage collector. The compiler checks memory rules before the program runs.

**The three ownership rules**

1. Each value has one owner.
2. There is only one owner at a time.
3. When the owner goes out of scope, Rust drops (frees) the value.

**The two borrow rules**

1. At one time you can have **one** `&mut` reference **or** **many** `&` references. Not both.
2. A reference must always point to valid data.

```rust
fn takes(s: String) {
    println!("{s}"); // takes ownership: `s` is dropped at the end
}

fn borrows(s: &String) -> usize {
    s.len() // shared borrow: read only
}

fn changes(s: &mut String) {
    s.push('!'); // mutable borrow: can change
}

fn main() {
    let s1 = String::from("hello");
    let s2 = s1; // move: `s1` is not valid now
    // println!("{s1}");  // ❌ E0382: borrow of moved value

    let s3 = s2.clone(); // deep copy: both are valid
    let n = borrows(&s3);

    let mut s4 = s3;
    changes(&mut s4);
    takes(s4); // `s4` moves into the function

    let a = 5;
    let b = a; // `i32` is `Copy`: `a` is still valid
    println!("{s2} {n} {a} {b}");
}
```

```rust
fn main() {
    let mut v = vec![1, 2, 3];
    let r1 = &v;
    let r2 = &v; // ✅ many shared borrows
    println!("{r1:?} {r2:?}"); // last use of r1 and r2

    let r3 = &mut v; // ✅ the shared borrows ended above
    r3.push(4);
    // let r4 = &v; r3.push(5);  // ❌ E0502: shared borrow while `r3` is alive
    println!("{v:?}");
}
```

💡 A borrow ends at its **last use**, not at the end of the block. Move the last use up, and many borrow errors go away.

### Move, Copy, or Clone?

| Type | What `let b = a;` does |
| :--- | :--- |
| `i32`, `f64`, `bool`, `char`, `&T`, a tuple of `Copy` types | **Copy** — `a` stays valid |
| `String`, `Vec<T>`, `Box<T>`, most structs | **Move** — `a` is not valid now |
| Any `Clone` type with `a.clone()` | **Clone** — a deep copy, costs memory and time |

### Lifetimes

A lifetime tells the compiler how long a reference is valid. You write it only when the compiler cannot find it.

```rust
// The result lives as long as the shorter of `a` and `b`.
fn longest<'a>(a: &'a str, b: &'a str) -> &'a str {
    if a.len() >= b.len() { a } else { b }
}

fn main() {
    let x = String::from("long text");
    let result;
    {
        let y = String::from("short");
        result = longest(&x, &y);
        println!("{result}"); // ✅ `y` is still alive here
    }
    // println!("{result}");  // ❌ E0597: `y` does not live long enough
}
```

📌 Without `<'a>`, the compiler gives `E0106: missing lifetime specifier`.

✅ For a beginner: if lifetimes block you, return an owned value (`String`, not `&str`). Optimize later.

---

<a id="structs-enums"></a>

## 🧱 Structs, enums, and match

### Struct and `impl`

```rust
#[derive(Debug, Clone, PartialEq)]
struct Point {
    x: f64,
    y: f64,
}

impl Point {
    // Associated function (no `self`). Call: Point::new(..)
    fn new(x: f64, y: f64) -> Self {
        Self { x, y }
    }

    // Method: `&self` reads the struct
    fn dist(&self, other: &Point) -> f64 {
        ((self.x - other.x).powi(2) + (self.y - other.y).powi(2)).sqrt()
    }

    // Method: `&mut self` changes the struct
    fn move_by(&mut self, dx: f64) {
        self.x += dx;
    }
}

fn main() {
    let a = Point::new(0.0, 0.0);
    let mut b = Point { x: 3.0, ..a.clone() }; // struct update syntax
    b.y = 4.0;
    println!("{:?} -> {}", b, a.dist(&b)); // 5
    b.move_by(1.0);
}
```

#### 🏷️ What is `#[derive(Debug, Clone, PartialEq)]`?

`#[...]` is an **attribute**: an instruction to the compiler about the next item.
`derive` tells the compiler: "write the code for these traits for me". With no `derive`, a new struct can do almost nothing — you cannot print it, copy it, or compare it.

```rust
#[derive(Debug, Clone, PartialEq)]
struct Point {
    x: f64,
    y: f64,
}

fn main() {
    let a = Point { x: 1.0, y: 2.0 };
    println!("{a:?}"); // Debug     → Point { x: 1.0, y: 2.0 }
    let b = a.clone(); // Clone     → a new copy; `a` is still valid
    println!("{}", a == b); // PartialEq → true
}
```

| Trait in `derive` | What it lets you do | The error without it |
| :--- | :--- | :--- |
| `Debug` | Print with `{:?}` or `dbg!` | `E0277: Point doesn't implement Debug` |
| `Clone` | Make a copy with `.clone()` | `E0599: no method named clone found` |
| `PartialEq` | Compare with `==` and `!=` | `E0369: binary operation == cannot be applied` |

📌 Rules:

- `derive` works only if **all fields** have the same trait. All `f64` fields are `Clone`, so `Point` can be `Clone`.
- Add only the traits you need. `#[derive(Debug)]` is a good default on almost every type.
- `Copy` is not possible for a struct with a `String` or `Vec` field (`E0204`).
- `Eq` is not possible with an `f64` field, because `NaN != NaN` (`E0277`). This is why `Point` has `PartialEq` but not `Eq`.

The full list of derivable traits is in [Traits you will use every day](#traits).

| Receiver | Meaning |
| :--- | :--- |
| `&self` | Read only. Use this by default |
| `&mut self` | Change the value |
| `self` | Take ownership. The caller cannot use the value after the call |

### Enum and `match`

An enum variant can hold data. `match` must cover all variants — the compiler checks this.

```rust
enum Command {
    Quit,
    Move { x: i32, y: i32 },
    Write(String),
}

fn run(cmd: Command) -> String {
    match cmd {
        Command::Quit => "quit".to_string(),
        Command::Move { x: 0, y: 0 } => "stay".to_string(),
        Command::Move { x, y } if x < 0 => format!("back to {x},{y}"), // match guard
        Command::Move { x, y } => format!("move to {x},{y}"),
        Command::Write(text) => text,
    }
}

fn main() {
    println!("{}", run(Command::Move { x: 2, y: 3 }));
    println!("{}", run(Command::Write("hi".into())));
    println!("{}", run(Command::Quit));
}
```

### `Option<T>`: a value or nothing

Rust has no `null`. Use `Option<T>`: it is `Some(value)` or `None`.

```rust
fn find(v: &[i32], target: i32) -> Option<usize> {
    v.iter().position(|&x| x == target)
}

fn main() {
    let v = [10, 20, 30];

    if let Some(i) = find(&v, 20) {
        println!("found at {i}");
    }

    let i = find(&v, 99).unwrap_or(0); // a default value for None

    let Some(j) = find(&v, 30) else {
        return; // let-else: leave early on None
    };
    println!("{i} {j}");
}
```

---

<a id="errors"></a>

## 🚨 Error handling

Rust has two error types:

- **Recoverable** → `Result<T, E>`: `Ok(value)` or `Err(error)`. The caller decides what to do.
- **Not recoverable** → `panic!`: the thread stops. Use it only for a bug, not for bad input.

The `?` operator returns the error to the caller. On `Ok`, it gives the value.

```rust
use std::error::Error;
use std::fs;
use std::num::ParseIntError;

fn parse_port(s: &str) -> Result<u16, ParseIntError> {
    let port: u16 = s.trim().parse()?; // on error: return Err(..) now
    Ok(port)
}

// `Box<dyn Error>` accepts any error type. Good for small tools.
fn read_config(path: &str) -> Result<String, Box<dyn Error>> {
    let text = fs::read_to_string(path)?;
    Ok(text)
}

fn main() {
    match parse_port("8080") {
        Ok(p) => println!("port {p}"),
        Err(e) => eprintln!("bad port: {e}"),
    }

    if let Err(e) = read_config("/nonexistent/app.conf") {
        eprintln!("config error: {e}");
    }
}
```

| Tool | Use it when |
| :--- | :--- |
| `?` | Send the error up to the caller. The normal choice |
| `match` / `if let Err(e)` | Handle the error here |
| `.unwrap_or(default)` / `.unwrap_or_default()` | A default value is correct |
| `.ok_or(err)` | Change an `Option` into a `Result` |
| `.map_err(\|e\| ...)` | Change the error type |
| `.expect("why this cannot fail")` | A failure is a bug. Write the reason in the message |
| `.unwrap()` | Only in tests and quick experiments |

💡 `main` can return `Result<(), Box<dyn Error>>`. Then you can use `?` in `main`.

### 🛠️ A custom error type

`Box<dyn Error>` is good for a small tool. In a larger program, make your own error type. Then the caller can see **which** error happened and handle each case differently.

A custom error has four parts:

| Part | Why |
| :--- | :--- |
| 1. An `enum` with `#[derive(Debug)]` | One variant per failure. A variant can hold data or wrap another error |
| 2. `impl fmt::Display` | The message for the user (`{e}`) |
| 3. `impl std::error::Error` | Makes it a real error. `source()` gives the cause: the wrapped error |
| 4. `impl From<OtherError>` | Lets `?` change `OtherError` into your error automatically |

```rust
use std::error::Error;
use std::fmt;
use std::io;
use std::num::ParseIntError;

// 1. One enum: one variant per failure.
#[derive(Debug)]
enum ConfigError {
    Io(io::Error),           // wraps a std error
    BadPort(ParseIntError),  // wraps a std error
    Missing(String),         // our own case, with data
}

// 2. Display: the message for the user.
impl fmt::Display for ConfigError {
    fn fmt(&self, f: &mut fmt::Formatter) -> fmt::Result {
        match self {
            ConfigError::Io(_) => write!(f, "cannot read the config file"),
            ConfigError::BadPort(_) => write!(f, "the port is not a number from 0 to 65535"),
            ConfigError::Missing(key) => write!(f, "the key '{key}' is missing"),
        }
    }
}

// 3. Error: makes it a real error type. `source` gives the cause.
impl Error for ConfigError {
    fn source(&self) -> Option<&(dyn Error + 'static)> {
        match self {
            ConfigError::Io(e) => Some(e),
            ConfigError::BadPort(e) => Some(e),
            ConfigError::Missing(_) => None,
        }
    }
}

// 4. From: lets `?` change a std error into ConfigError automatically.
impl From<io::Error> for ConfigError {
    fn from(e: io::Error) -> Self {
        ConfigError::Io(e)
    }
}

impl From<ParseIntError> for ConfigError {
    fn from(e: ParseIntError) -> Self {
        ConfigError::BadPort(e)
    }
}

fn parse_port(text: &str) -> Result<u16, ConfigError> {
    let value = text
        .lines()
        .find_map(|l| l.strip_prefix("port="))
        .ok_or_else(|| ConfigError::Missing("port".into()))?;
    let port = value.trim().parse::<u16>()?; // ParseIntError → ConfigError (From)
    Ok(port)
}

fn load_port(path: &str) -> Result<u16, ConfigError> {
    let text = std::fs::read_to_string(path)?; // io::Error → ConfigError (From)
    parse_port(&text)
}

fn main() {
    for input in ["port=8080", "port=99999", "name=rk01"] {
        match parse_port(input) {
            Ok(p) => println!("✅ port {p}"),
            Err(ConfigError::Missing(key)) => println!("⚠️ no {key}: use 80"), // handle one case
            Err(e) => println!("❌ {e}"),
        }
    }

    if let Err(e) = load_port("/nonexistent/app.conf") {
        println!("❌ {e}");
        if let Some(cause) = e.source() {
            println!("   caused by: {cause}");
        }
    }
}
```

Output:

```text
✅ port 8080
❌ the port is not a number from 0 to 65535
⚠️ no port: use 80
❌ cannot read the config file
   caused by: No such file or directory (os error 2)
```

📌 Look at the `match` in `main`: the caller handles `Missing` (it uses a default value) and only prints the other errors. With `Box<dyn Error>` you cannot do this easily.

### ⚡ The same error with `thiserror`

Parts 2, 3, and 4 are always the same pattern. The [`thiserror`](https://docs.rs/thiserror) crate writes them for you. Add it to the project:

```bash
cargo add thiserror
```

```rust
use thiserror::Error;

#[derive(Debug, Error)]
enum ConfigError {
    #[error("cannot read the config file")] // = Display
    Io(#[from] std::io::Error), // #[from] = From + source()

    #[error("the port is not a number from 0 to 65535")]
    BadPort(#[from] std::num::ParseIntError),

    #[error("the key '{0}' is missing")] // {0} = the first field
    Missing(String),
}
```

This enum works the same as the long version above. `parse_port`, `load_port`, and `main` do not change.
Tested with `thiserror 2.0.21`.

💎 **Field tip: do not print the cause two times.** Write either `#[error("bad port: {0}")]` (the cause is in the message) **or** keep the cause in `source()` — not both. Tools that print the full error chain (for example `anyhow`) show `source()` on a new line. With both, the same text shows two times.

| Crate | Use it in | Why |
| :--- | :--- | :--- |
| [`thiserror`](https://docs.rs/thiserror) | A **library**, or any module with its own error type | The caller can `match` on each variant |
| [`anyhow`](https://docs.rs/anyhow) | An **application** (`main`, CLI tools) | One error type for everything; add context with `.context("reading config")?` |

✅ A common pair: `thiserror` in your library modules, `anyhow` in `main`.

---

<a id="traits"></a>

## 🧩 Traits and generics

A trait is a set of methods that a type must have. It is similar to an interface.

```rust
use std::f64::consts::PI;

trait Shape {
    fn area(&self) -> f64;

    fn name(&self) -> String {
        "shape".to_string() // default method: a type can override it
    }
}

struct Circle {
    r: f64,
}

struct Square {
    side: f64,
}

impl Shape for Circle {
    fn area(&self) -> f64 {
        PI * self.r * self.r
    }
    fn name(&self) -> String {
        "circle".to_string()
    }
}

impl Shape for Square {
    fn area(&self) -> f64 {
        self.side * self.side
    }
}

// Static dispatch: the compiler makes one copy per type. Fast.
fn print_area<T: Shape>(s: &T) {
    println!("{} = {:.2}", s.name(), s.area());
}

// Same thing, short form.
fn print_area_short(s: &impl Shape) {
    println!("{:.2}", s.area());
}

// Dynamic dispatch: different types in one list. A small runtime cost.
fn total(shapes: &[Box<dyn Shape>]) -> f64 {
    shapes.iter().map(|s| s.area()).sum()
}

fn main() {
    let c = Circle { r: 1.0 };
    print_area(&c);
    print_area_short(&Square { side: 2.0 });

    let all: Vec<Box<dyn Shape>> = vec![Box::new(c), Box::new(Square { side: 3.0 })];
    println!("total = {:.2}", total(&all));
}
```

### Traits you will use every day

| Trait | Gives you | How to get it |
| :--- | :--- | :--- |
| `Debug` | `{:?}` print | `#[derive(Debug)]` |
| `Display` | `{}` print, `.to_string()` | Write `impl fmt::Display` |
| `Clone` | `.clone()` | `#[derive(Clone)]` |
| `Copy` | Copy instead of move | `#[derive(Clone, Copy)]` — only for small, simple types |
| `PartialEq` / `Eq` | `==`, `!=` | `#[derive(PartialEq, Eq)]` |
| `PartialOrd` / `Ord` | `<`, `>`, `.sort()` | `#[derive(PartialOrd, Ord)]` |
| `Hash` | Key in a `HashMap` | `#[derive(Hash)]` (also needs `Eq`) |
| `Default` | `T::default()` | `#[derive(Default)]` |
| `From` / `Into` | Type conversion, works with `?` | Write `impl From<A> for B` |

```rust
use std::fmt;

struct Version {
    major: u32,
    minor: u32,
}

impl fmt::Display for Version {
    fn fmt(&self, f: &mut fmt::Formatter) -> fmt::Result {
        write!(f, "v{}.{}", self.major, self.minor)
    }
}

fn main() {
    let v = Version { major: 1, minor: 4 };
    println!("{v}"); // v1.4
    let s: String = v.to_string(); // free with Display
    println!("{s}");
}
```

---

<a id="collections"></a>

## 📚 Collections and strings

```rust
use std::collections::HashMap;

fn main() {
    // Vec<T>: a growable array
    let mut v: Vec<i32> = Vec::new();
    v.push(1);
    v.extend([2, 3]);
    let first = v[0]; // ⚠️ panics if the index is out of range
    let maybe = v.get(10); // Option<&i32>: no panic
    println!("{first} {maybe:?} len={}", v.len());

    // String: owned, growable, UTF-8
    let mut s = String::from("hello");
    s.push_str(" world");
    let word: &str = &s[0..5]; // a byte range, not a char range
    println!("{word}");

    // HashMap<K, V>
    let mut ages: HashMap<&str, u32> = HashMap::new();
    ages.insert("ali", 30);
    *ages.entry("sara").or_insert(0) += 1; // insert or update
    if let Some(age) = ages.get("ali") {
        println!("ali is {age}");
    }
    for (name, age) in &ages {
        println!("{name}: {age}");
    }
}
```

### `String` or `&str`?

| | `String` | `&str` |
| :--- | :--- | :--- |
| Owns the data | Yes | No — it borrows |
| Can grow | Yes | No |
| Use as a function parameter | Rarely | ✅ Yes: `fn f(s: &str)` accepts both |
| Use as a struct field | ✅ Yes | Only with a lifetime |
| Convert | `s.as_str()` or `&s` → `&str` | `.to_string()` or `String::from(..)` → `String` |

⚠️ **The step people miss:** `&s[a..b]` uses **byte** positions. Persian and other non-ASCII text uses 2–4 bytes per character. A range that cuts a character in half panics at runtime. Use `.chars()` for characters:

```rust
fn main() {
    let s = "سلام";
    println!("bytes = {}", s.len()); // 8
    println!("chars = {}", s.chars().count()); // 4
    let first: String = s.chars().take(2).collect(); // "سل"
    println!("{first}");
    // let bad = &s[0..1];  // ❌ panics: byte 1 is not a char boundary
}
```

---

<a id="iterators"></a>

## 🔁 Iterators and closures

A closure is an anonymous function: `|args| body`. It can use variables from its scope.
An iterator is lazy: nothing happens until a consumer (`collect`, `sum`, `for`) asks for values.

```rust
fn main() {
    let nums = vec![1, 2, 3, 4, 5, 6];

    let even_squares: Vec<i32> = nums
        .iter()
        .filter(|&&n| n % 2 == 0)
        .map(|&n| n * n)
        .collect();
    println!("{even_squares:?}"); // [4, 16, 36]

    let sum: i32 = nums.iter().sum();
    let total = nums.iter().fold(0, |acc, n| acc + n);
    let any_big = nums.iter().any(|&n| n > 5);

    let factor = 3;
    let scale = |x: i32| x * factor; // the closure borrows `factor`
    println!("{sum} {total} {any_big} {}", scale(2));

    for (i, n) in nums.iter().enumerate().skip(4) {
        println!("index {i}: {n}");
    }
}
```

| Method | Item type | After the loop |
| :--- | :--- | :--- |
| `v.iter()` | `&T` | `v` is still usable |
| `v.iter_mut()` | `&mut T` | `v` is still usable, items changed |
| `v.into_iter()` | `T` | `v` is moved: not usable |

<details><summary><b>Iterator adapter cheatsheet</b></summary>

| Adapter / consumer | What it does |
| :--- | :--- |
| `map(f)` | Change each item |
| `filter(p)` | Keep items where `p` is true |
| `filter_map(f)` | `map` + drop the `None` results |
| `enumerate()` | Add an index: `(i, item)` |
| `zip(other)` | Pair items from two iterators |
| `take(n)` / `skip(n)` | First `n` items / all but the first `n` |
| `chain(other)` | One iterator after the other |
| `rev()` | Reverse order |
| `collect()` | Into a `Vec`, `String`, `HashMap`, … |
| `sum()` / `count()` / `min()` / `max()` | Reduce to one value |
| `find(p)` / `position(p)` | First match: `Option` |
| `any(p)` / `all(p)` | `bool` |
| `fold(init, f)` | General reduce |

</details>

---

<a id="modules"></a>

## 🗂️ Modules and project layout

```text
my_app/
├── Cargo.toml
├── Cargo.lock
├── src/
│   ├── main.rs        binary crate root
│   ├── lib.rs         library crate root (optional)
│   ├── config.rs      module `config`  → `mod config;` in main.rs
│   ├── net.rs         module `net`     → `mod net;` in main.rs
│   └── net/
│       └── client.rs  module `net::client` → `pub mod client;` in net.rs
└── tests/
    └── integration.rs integration tests
```

📌 A file is not part of the build until a `mod name;` line declares it. This is the step people miss.

```rust
mod net {
    pub mod client {
        pub fn connect(host: &str) -> String {
            super::log(host); // `super` = the parent module
            format!("connected to {host}")
        }
    }

    fn log(msg: &str) {
        // private: only `net` and its children can call it
        println!("[net] {msg}");
    }
}

use net::client::connect;

fn main() {
    println!("{}", connect("example.local"));
}
```

| Visibility | Who can use it |
| :--- | :--- |
| *(nothing)* | The same module and its children |
| `pub(crate)` | All code in this crate |
| `pub` | Everyone, also other crates |

---

<a id="tests"></a>

## 🧪 Tests

Put unit tests in the same file, in a `tests` module.

```rust
pub fn add(a: i32, b: i32) -> i32 {
    a + b
}

pub fn checked_level(v: i32) -> i32 {
    if v < 0 {
        panic!("negative level");
    }
    v
}

#[cfg(test)]
mod tests {
    use super::*;

    #[test]
    fn adds_two_numbers() {
        assert_eq!(add(2, 2), 4);
    }

    #[test]
    #[should_panic(expected = "negative level")]
    fn rejects_negative_level() {
        checked_level(-1);
    }

    #[test]
    fn returns_result() -> Result<(), String> {
        if add(1, 1) == 2 { Ok(()) } else { Err("bad math".into()) }
    }
}
```

| Command | What it does |
| :--- | :--- |
| `cargo test` | Run unit, integration, and doc tests |
| `cargo test <FILTER>` | Run only the tests whose name contains `<FILTER>`. Example: `cargo test adds` runs `adds_two_numbers` from the sample above |
| `cargo test -- --nocapture` | Show `println!` output from passing tests |
| `cargo test --release` | Run tests with optimizations |

💡 A code block in a `///` doc comment is a test too. `cargo test` runs it. The docs cannot go out of date.

---

<a id="concurrency"></a>

## 🧵 Threads and smart pointers

The compiler stops a data race at compile time. To share data between threads, wrap it in `Arc<Mutex<T>>`.

```rust
use std::sync::{mpsc, Arc, Mutex};
use std::thread;

fn main() {
    // Shared state: Arc = shared ownership, Mutex = one writer at a time
    let counter = Arc::new(Mutex::new(0));
    let mut handles = vec![];
    for _ in 0..4 {
        let c = Arc::clone(&counter);
        handles.push(thread::spawn(move || {
            *c.lock().unwrap() += 1;
        }));
    }
    for h in handles {
        h.join().unwrap();
    }
    println!("counter = {}", *counter.lock().unwrap()); // 4

    // Message passing: send values through a channel
    let (tx, rx) = mpsc::channel();
    thread::spawn(move || {
        tx.send("ping").unwrap();
    });
    println!("got {}", rx.recv().unwrap());

    // Scoped threads can borrow local data: no Arc needed
    let data = vec![1, 2, 3];
    thread::scope(|s| {
        s.spawn(|| println!("sum = {}", data.iter().sum::<i32>()));
    });
}
```

| Type | Use it for | Thread-safe |
| :--- | :--- | :--- |
| `Box<T>` | One owner, data on the heap. Recursive types, `dyn Trait` | Yes, if `T` is |
| `Rc<T>` | Many owners, one thread | ❌ No |
| `Arc<T>` | Many owners, many threads | ✅ Yes |
| `RefCell<T>` | Change through a `&` reference, checked at runtime, one thread | ❌ No |
| `Mutex<T>` / `RwLock<T>` | Change shared data between threads | ✅ Yes |

📌 Common pairs: `Rc<RefCell<T>>` in one thread, `Arc<Mutex<T>>` in many threads.

📦 For async I/O (network servers, many connections), the common runtime is [`tokio`](https://docs.rs/tokio). Learn threads first.

### `Arc`: one value, many owners

Usually, a value has one owner. `Arc<T>` (*Atomically Reference Counted*) lets many owners share one value, also between threads.

**`Arc::clone` does not copy the value.** It creates another pointer to the same allocation and adds 1 to the strong reference count:

```text
a ──┐
    ├──►  [ strong count: 2 | value ]
b ──┘
```

```rust
use std::sync::Arc;

fn main() {
    let a = Arc::new(vec![0u8; 100_000_000]); // 100 MB, one time in RAM
    let b = Arc::clone(&a); // a new pointer, not a new 100 MB

    println!("{}", Arc::ptr_eq(&a, &b)); // true: the same allocation
    println!("{}", Arc::strong_count(&a)); // 2

    drop(b);
    println!("{}", Arc::strong_count(&a)); // 1
} // `a` goes away, the count is 0, and the memory becomes free
```

What `clone()` does depends on the type:

| Type | `clone()` copies |
| :--- | :--- |
| `Vec<T>`, `String` | All the data |
| `Arc<T>`, `Rc<T>` | Only the pointer, and adds 1 to the count |

- 🔑 **Strong** = an owner. The value stays in memory while the strong count is more than 0.
- 🪶 **Weak** (`Arc::downgrade(&a)`) = not an owner. Call `upgrade()` to get an `Option<Arc<T>>`: it is `None` if the value is gone.
- 🐍 If you know Python: read `let b = Arc::clone(&a);` as `b = a`.
- ⚡ A clone is cheap (it changes one counter). In a very hot loop, borrow with `&` instead.

💡 `a.clone()` and `Arc::clone(&a)` do the same thing. The second form shows the reader that only the pointer is copied.

### Load one time, then share

`Arc<Mutex<Option<...>>>` code looks difficult the first time. This is a frequent pattern: make an expensive value on the first call, and give the same value to all later callers. It uses the block value, `return`, `Arc`, and `Mutex` together.

```rust
use std::sync::{Arc, Mutex};

struct Model {
    runs: u32,
}

fn load_model() -> Result<Model, String> {
    println!("loading..."); // printed one time only
    Ok(Model { runs: 0 })
}

struct App {
    model: Mutex<Option<Arc<Mutex<Model>>>>, // None = not loaded yet
}

impl App {
    fn model(&self) -> Result<Arc<Mutex<Model>>, String> {
        let model = {
            let mut slot = self.model.lock().unwrap();
            if let Some(model) = slot.as_ref() {
                return Ok(Arc::clone(model)); // loaded before: leave the function
            }
            let model = Arc::new(Mutex::new(load_model()?)); // on error: leave the function
            *slot = Some(Arc::clone(&model)); // one owner stays in the App
            model // value of the block: the other owner
        }; // `slot` goes away here, and the lock opens
        println!("ready"); // slow work here does not hold the lock
        Ok(model)
    }
}

fn main() {
    let app = App { model: Mutex::new(None) };
    let first = app.model().unwrap();
    let second = app.model().unwrap();

    first.lock().unwrap().runs += 1;
    println!("{}", second.lock().unwrap().runs); // 1: the same model
}
```

- `slot` is the lock guard. `*slot` is the value **inside** the `Mutex`, so `*slot = ...` replaces that value.
- Without `Arc::clone`, `Some(model)` moves `model` into the slot, and the next line gives `E0382`: the value has moved, you cannot use it again.
- You create the `Mutex` one time, but you call `lock()` for each use. The lock opens when the guard goes away. There is no `unlock()` call.

⚠️ Do not lock the same `Mutex` again in one thread while you hold its guard. The thread can stop forever (deadlock) or panic, and the compiler does not find this error.

---

<a id="clean-architecture"></a>

## 🏛️ Sample: clean architecture

A small device registry in four layers. It shows how traits keep the business rules away from storage and I/O.
Read [Traits and generics](#traits) and [Modules](#modules) first.

### 🎯 The dependency rule

Dependencies point **inward** only. The domain does not know that a database, a CLI, or a network exists.

```text
  ┌──────────────────────────────────────────────┐
  │ presentation   main.rs: input, output, wiring │
  │  ┌────────────────────────────────────────┐  │
  │  │ infrastructure   adapters (storage…)   │  │
  │  │  ┌──────────────────────────────────┐  │  │
  │  │  │ application   use cases + ports  │  │  │
  │  │  │  ┌────────────────────────────┐  │  │  │
  │  │  │  │ domain   entities + rules  │  │  │  │
  │  │  │  └────────────────────────────┘  │  │  │
  │  │  └──────────────────────────────────┘  │  │
  │  └────────────────────────────────────────┘  │
  └──────────────────────────────────────────────┘
        presentation ─► application ─► domain
      infrastructure ─► application ─► domain
```

| Layer | File | Contains | Can use |
| :--- | :--- | :--- | :--- |
| 🟡 Domain | `src/domain.rs` | Entities, validation rules, domain errors | Only `std` |
| 🟢 Application | `src/application.rs` | Use cases, **ports** (traits for what the use case needs) | Domain |
| 🔵 Infrastructure | `src/infrastructure.rs` | **Adapters**: types that implement the ports | Application, domain |
| 🟣 Presentation | `src/main.rs` | Input/output, the **composition root** (the wiring) | All layers |

📌 The key idea: the application layer **owns** the `DeviceRepository` trait. The infrastructure layer implements it. This is dependency inversion.

### 🗂️ Layout

```text
device_app/
├── Cargo.toml
└── src/
    ├── lib.rs             declares the layers
    ├── domain.rs          🟡
    ├── application.rs     🟢
    ├── infrastructure.rs  🔵
    └── main.rs            🟣
```

1. Make the project:

   ```bash
   cargo new device_app
   ```

2. Make the files below in `device_app/src/`. No external crates are necessary.

**`src/lib.rs`**

```rust
pub mod application;
pub mod domain;
pub mod infrastructure;
```

**`src/domain.rs`** — 🟡 no `use crate::...` lines here. That is the test of a clean domain.

```rust
use std::fmt;
use std::net::Ipv4Addr;

#[derive(Debug, Clone, PartialEq, Eq, Hash)]
pub struct DeviceId(pub String);

#[derive(Debug, Clone, PartialEq)]
pub struct Device {
    pub id: DeviceId,
    pub name: String,
    pub ip: Ipv4Addr,
}

#[derive(Debug, PartialEq)]
pub enum DomainError {
    EmptyName,
    AlreadyExists(DeviceId),
    NotFound(DeviceId),
    Storage(String), // an adapter failed (disk, database, network)
}

impl fmt::Display for DomainError {
    fn fmt(&self, f: &mut fmt::Formatter) -> fmt::Result {
        match self {
            DomainError::EmptyName => write!(f, "device name is empty"),
            DomainError::AlreadyExists(id) => write!(f, "device '{}' already exists", id.0),
            DomainError::NotFound(id) => write!(f, "device '{}' not found", id.0),
            DomainError::Storage(msg) => write!(f, "storage error: {msg}"),
        }
    }
}

impl std::error::Error for DomainError {}

impl Device {
    /// The only way to make a `Device`. The rules live here, in one place.
    pub fn new(id: &str, name: &str, ip: Ipv4Addr) -> Result<Self, DomainError> {
        let name = name.trim();
        if name.is_empty() {
            return Err(DomainError::EmptyName);
        }
        Ok(Self {
            id: DeviceId(id.to_string()),
            name: name.to_string(),
            ip,
        })
    }
}
```

**`src/application.rs`** — 🟢 the port (trait) and the use cases. The test uses a fake repository, so no database is necessary.

```rust
use crate::domain::{Device, DeviceId, DomainError};
use std::net::Ipv4Addr;

/// Port: the use case needs storage. It does not know which storage.
pub trait DeviceRepository {
    fn save(&mut self, device: Device) -> Result<(), DomainError>;
    fn find(&self, id: &DeviceId) -> Option<Device>;
    fn list(&self) -> Vec<Device>;
}

/// Use cases. Generic over the port: static dispatch, no runtime cost.
pub struct DeviceService<R: DeviceRepository> {
    repo: R,
}

impl<R: DeviceRepository> DeviceService<R> {
    pub fn new(repo: R) -> Self {
        Self { repo }
    }

    pub fn register(&mut self, id: &str, name: &str, ip: Ipv4Addr) -> Result<Device, DomainError> {
        let device = Device::new(id, name, ip)?; // domain rules
        if self.repo.find(&device.id).is_some() {
            return Err(DomainError::AlreadyExists(device.id)); // application rule
        }
        self.repo.save(device.clone())?;
        Ok(device)
    }

    pub fn get(&self, id: &str) -> Result<Device, DomainError> {
        let id = DeviceId(id.to_string());
        self.repo.find(&id).ok_or(DomainError::NotFound(id))
    }

    pub fn all(&self) -> Vec<Device> {
        self.repo.list()
    }
}

#[cfg(test)]
mod tests {
    use super::*;

    // A fake adapter, only for tests. It lives here, not in infrastructure.
    #[derive(Default)]
    struct FakeRepo(Vec<Device>);

    impl DeviceRepository for FakeRepo {
        fn save(&mut self, device: Device) -> Result<(), DomainError> {
            self.0.push(device);
            Ok(())
        }
        fn find(&self, id: &DeviceId) -> Option<Device> {
            self.0.iter().find(|d| &d.id == id).cloned()
        }
        fn list(&self) -> Vec<Device> {
            self.0.clone()
        }
    }

    const IP: Ipv4Addr = Ipv4Addr::new(192, 0, 2, 10);

    #[test]
    fn registers_a_device() {
        let mut svc = DeviceService::new(FakeRepo::default());
        assert!(svc.register("rk01", "gateway", IP).is_ok());
        assert_eq!(svc.get("rk01").unwrap().name, "gateway");
    }

    #[test]
    fn rejects_a_duplicate_id() {
        let mut svc = DeviceService::new(FakeRepo::default());
        svc.register("rk01", "gateway", IP).unwrap();
        let err = svc.register("rk01", "other", IP).unwrap_err();
        assert_eq!(err, DomainError::AlreadyExists(DeviceId("rk01".into())));
    }

    #[test]
    fn rejects_an_empty_name() {
        let mut svc = DeviceService::new(FakeRepo::default());
        assert_eq!(svc.register("pi01", "  ", IP), Err(DomainError::EmptyName));
    }
}
```

**`src/infrastructure.rs`** — 🔵 one adapter. It implements the port with a `HashMap`.

```rust
use crate::application::DeviceRepository;
use crate::domain::{Device, DeviceId, DomainError};
use std::collections::HashMap;

#[derive(Default)]
pub struct InMemoryDeviceRepository {
    items: HashMap<DeviceId, Device>,
}

impl DeviceRepository for InMemoryDeviceRepository {
    fn save(&mut self, device: Device) -> Result<(), DomainError> {
        self.items.insert(device.id.clone(), device);
        Ok(())
    }

    fn find(&self, id: &DeviceId) -> Option<Device> {
        self.items.get(id).cloned()
    }

    fn list(&self) -> Vec<Device> {
        let mut all: Vec<Device> = self.items.values().cloned().collect();
        all.sort_by(|a, b| a.id.0.cmp(&b.id.0)); // HashMap order is random
        all
    }
}
```

**`src/main.rs`** — 🟣 the composition root. This is the only place that names the concrete adapter.

```rust
use device_app::application::DeviceService;
use device_app::infrastructure::InMemoryDeviceRepository;
use std::net::Ipv4Addr;

fn main() {
    // Wiring: pick the adapter, give it to the use case.
    let repo = InMemoryDeviceRepository::default();
    let mut service = DeviceService::new(repo);

    let inputs = [
        ("rk01", "RK3568 gateway", "192.0.2.10"),
        ("pi01", "   ", "192.0.2.11"),
        ("rk01", "second gateway", "192.0.2.12"),
        ("pi02", "Pi 4 sensor node", "192.0.2.13"),
    ];

    for (id, name, ip) in inputs {
        let ip: Ipv4Addr = ip.parse().expect("the sample data has valid IPv4 addresses");
        match service.register(id, name, ip) {
            Ok(d) => println!("✅ registered {} ({}) at {}", d.id.0, d.name, d.ip),
            Err(e) => println!("❌ {id}: {e}"),
        }
    }

    println!("📋 devices:");
    for d in service.all() {
        println!("   {:<5} {:<18} {}", d.id.0, d.name, d.ip);
    }
}
```

3. Run the program and the tests:

   ```bash
   cargo run
   cargo test
   ```

   The output of `cargo run`:

   ```text
   ✅ registered rk01 (RK3568 gateway) at 192.0.2.10
   ❌ pi01: device name is empty
   ❌ rk01: device 'rk01' already exists
   ✅ registered pi02 (Pi 4 sensor node) at 192.0.2.13
   📋 devices:
      pi02  Pi 4 sensor node   192.0.2.13
      rk01  RK3568 gateway     192.0.2.10
   ```

### 🔄 Change the storage

To keep the devices in SQLite, a file, or a REST API:

1. Write a new adapter in `src/infrastructure.rs`, for example `struct SqliteDeviceRepository`.
2. Implement `DeviceRepository` for it. Map each storage error to `DomainError::Storage(..)`.
3. Change one line in `main.rs`: `let repo = SqliteDeviceRepository::new(..);`.

`domain.rs` and `application.rs` do not change. Their tests do not change.

💡 **Generic or `dyn`?** `DeviceService<R>` picks the adapter at compile time. To pick it at runtime (for example, from a config file), store `Box<dyn DeviceRepository>` instead.

⚠️ Do not over-engineer a small tool. Four layers are good for a service that will grow. A 100-line script needs one file.

---

<a id="cross-compile"></a>

## 🔧 Cross-compile for ARM boards

Build on the x86_64 host, then copy the binary to the board. Install the matching C cross-linker on the host: Rust uses it for the link step.

| Board CPU | Rust target | Debian linker package | Linker binary |
| :--- | :--- | :--- | :--- |
| 64-bit ARM (RK3568, Pi 3/4/5 with 64-bit OS) | `aarch64-unknown-linux-gnu` | `gcc-aarch64-linux-gnu` | `aarch64-linux-gnu-gcc` |
| 32-bit ARMv7 hard-float (RK3506, Pi with 32-bit OS) | `armv7-unknown-linux-gnueabihf` | `gcc-arm-linux-gnueabihf` | `arm-linux-gnueabihf-gcc` |

1. Add the target:

   ```bash
   rustup target add aarch64-unknown-linux-gnu
   ```

2. Install the cross-linker:

   ```bash
   sudo apt install gcc-aarch64-linux-gnu
   ```
   <!-- UNVERIFIED: needs a check on real hardware -->

3. Tell Cargo which linker to use. Put this in `.cargo/config.toml` in the project root:

   ```toml
   [target.aarch64-unknown-linux-gnu]
   linker = "aarch64-linux-gnu-gcc"
   ```

4. Build:

   ```bash
   cargo build --release --target aarch64-unknown-linux-gnu
   ```
   <!-- UNVERIFIED: needs a check on real hardware -->

5. Find the binary in `target/aarch64-unknown-linux-gnu/release/<NAME>`. `<NAME>` is the `name` in your `Cargo.toml` (example: `my_app`). Copy it to the board with `scp`.

⚠️ **The step people miss: glibc version.** The `-gnu` targets link against the host's glibc. If the board has an older glibc, the binary fails with `version 'GLIBC_2.xx' not found`. Two fixes:

- Use a `musl` target (for example `aarch64-unknown-linux-musl`). It makes a static binary with no glibc dependency.
- Use the board's own sysroot or toolchain (for Buildroot, its `aarch64-none-linux-gnu` toolchain) as the linker.

<!-- UNVERIFIED: needs a check on real hardware -->

💡 The [`cross`](https://github.com/cross-rs/cross) tool (`cargo install cross`) does the build in a Docker container that has the correct linker. Then you call `cross build --target <TARGET>` instead of `cargo build`.

---

<a id="field-tips"></a>

## 💎 Field tips

Small things that the official docs do not say loudly. You usually learn them after a problem.

### ⚙️ Build and tools

**1. Fast debug runs.** A debug build is often 10–100× slower than release, and most of the time goes into dependencies. Optimize the dependencies once; your own code still compiles fast:

```toml
[profile.dev.package."*"]
opt-level = 2
```

⚠️ Do not measure speed on a debug build. Always use `--release` for a benchmark.

**2. `target/` grows to many GB.** A real case: two workspaces had about 20 GB each in `target/`. Cargo uses disk space to make the next build fast, and it never deletes old output. The causes:

| Cause | What you see |
| :--- | :--- |
| Full debug info for every dependency, linked into every binary | Each binary in `target/debug/` is 100–350 MB. In one 110 MB binary, 74% was debug info |
| Incremental cache | `target/debug/incremental/`: 8 GB of 18 GB in the real case |
| Old output stays. A new dependency version, other features, `cargo test`, or `rustup update` adds a new copy | Two `libtokio-*.rlib` files in `target/debug/deps/` |
| Each project has its own `target/` | The same crates compile again in each project |

Fix it in this order:

- **Remove debug info from the dependencies.** Your own crates keep full debug info, so CodeLLDB still steps through your code. In a workspace, put this in the root `Cargo.toml`. Cargo ignores `[profile]` in a member crate.

  ```toml
  [profile.dev.package."*"]
  debug = false
  ```

  ⚠️ If you also use tip 1, put `opt-level = 2` and `debug = false` in one `[profile.dev.package."*"]` table. Two tables with the same name are a TOML error.

  If you do not use a debugger and a backtrace with file and line is enough, also set this:

  ```toml
  [profile.dev]
  debug = "line-tables-only"
  ```

  The first build after a profile change is a full build.

- **Delete only the old output with `cargo-sweep`.** The recent output stays, so the next build is still fast. Install it once:

  ```bash
  cargo install cargo-sweep
  ```

  | Command | What it does |
  | :--- | :--- |
  | `cargo sweep --dry-run --time 14` | Shows what it deletes. It deletes nothing |
  | `cargo sweep --time 14` | Deletes output older than 14 days |
  | `cargo sweep --installed` | Deletes output from toolchains that are not installed now, for example after `rustup update` |
  | `cargo sweep --recursive --time 14 <FOLDER>` | Does the same for all projects under `<FOLDER>` |

- **A project you do not touch for weeks:** run `cargo clean`. It deletes all of `target/`, so the next build is a full build.

- **Incremental cache:** `incremental = false` under `[profile.dev]` removes it. But then each small change rebuilds the full crate. Use it on a CI or build server, not on your work machine.

- **One build directory for all projects:** set `CARGO_TARGET_DIR` in your shell profile. Crates with the same version and features then compile only once. ⚠️ Two builds at the same time then wait for each other, because Cargo locks the build directory.

**3. Pin the compiler version** for the project. Then every machine and CI uses the same Rust. Put this in `rust-toolchain.toml` in the project root:

```toml
[toolchain]
channel = "1.99"
```

**4. Build with no internet** (lab network, slow mirror). Run `cargo vendor` once on a machine with internet. It copies all crates into `vendor/` and prints a config block — put that block in `.cargo/config.toml`. After that:

```bash
cargo build --offline
```

**5. Clippy while you type.** In VS Code settings, set `rust-analyzer.check.command` to `clippy`.

**6. Why is the build so big?**

| Command | What it shows |
| :--- | :--- |
| `cargo tree -d` | Crates that are in the build in more than one version |
| `cargo tree -i <CRATE>` | Which dependency pulls `<CRATE>` in |
| `cargo build --timings` | An HTML report: which crate takes the most build time |

### 🦀 Code

**7. A hidden deadlock in `match`.** The lock guard lives to the end of the `match` block. A second `lock()` inside the block waits forever:

```rust
use std::collections::HashMap;
use std::sync::Mutex;

fn main() {
    let m = Mutex::new(HashMap::from([(1, "a")]));

    match m.lock().unwrap().get(&1) {
        _ => assert!(m.try_lock().is_err()), // ❌ still locked: `m.lock()` here = deadlock
    }

    let v = m.lock().unwrap().get(&1).copied(); // ✅ copy the value out first
    match v {
        _ => assert!(m.try_lock().is_ok()), // the lock is free
    }
}
```

**8. `as` cuts numbers silently.** No error, no panic. Use `try_from` when the value can be out of range:

```rust
fn main() {
    assert_eq!(300_i32 as u8, 44); // ⚠️ silently wrong
    assert!(u8::try_from(300_i32).is_err()); // ✅ you get an error to handle
}
```

**9. `HashMap` order is random.** A test that depends on the order passes sometimes and fails sometimes. Use `BTreeMap` when you need a fixed order.

**10. `dbg!` gives back its value.** Put it around part of an expression, and the expression still works:

```rust
fn main() {
    let a = 5;
    let y = dbg!(a * 2) + 1; // prints `[src/main.rs:3:13] a * 2 = 10` to stderr
    assert_eq!(y, 11);
}
```

**11. Skeleton first.** Write `todo!()` as a function body. The project compiles, and the function panics only if something calls it. Then fill in the functions one by one.

**12. When the borrow checker blocks you:** use `.clone()`, make the program work, then optimize. In a tree or a graph, keep indexes into a `Vec` instead of references between nodes.

### 🔧 Boards

**13. A small release binary:**

```toml
[profile.release]
opt-level = "z"    # optimize for size
lto = true
codegen-units = 1  # slower build, smaller and faster binary
panic = "abort"    # no unwind code; a panic stops the process
strip = true
```

⚠️ With `panic = "abort"`, a panic in a thread stops the whole process, and `catch_unwind` does not work.

**14. A crash on the board.** Run the program with `RUST_BACKTRACE=1` to see the full call stack of a panic. Example for a binary named `my_app`:

```bash
RUST_BACKTRACE=1 ./my_app
```

---

<a id="compiler-errors"></a>

## 🩺 Compiler errors you will see first

Read the full message. The Rust compiler often shows the fix. To read the long explanation, run `rustc --explain E0382`.

| Code | Message (short) | Usual cause | Usual fix |
| :--- | :--- | :--- | :--- |
| `E0382` | borrow of moved value | You used a value after a move | Borrow with `&`, or `.clone()` |
| `E0499` | cannot borrow as mutable more than once | Two `&mut` to the same value are alive | Finish with the first one before the second |
| `E0502` | cannot borrow as immutable because it is also borrowed as mutable | `&` and `&mut` are alive at the same time | Move the last use of one borrow up |
| `E0507` | cannot move out of index | `let s = v[0];` on a non-`Copy` type | `&v[0]`, `.clone()`, or `v.remove(0)` |
| `E0596` | cannot borrow as mutable, as it is not declared as mutable | Missing `mut` | `let mut x` |
| `E0384` | cannot assign twice to immutable variable | Missing `mut` | `let mut x` |
| `E0106` | missing lifetime specifier | A function returns a reference | Add `<'a>`, or return an owned value |
| `E0597` | does not live long enough | A reference lives longer than its data | Keep the owner alive longer |
| `E0308` | mismatched types | Wrong type, often a stray `;` at the end of a function | Remove the `;` or convert the type |
| `E0277` | trait bound not satisfied / doesn't implement | The type has no needed trait | `#[derive(...)]` or write the `impl` |
| `E0599` | no method named … found | Wrong type, or the trait is not in scope | Check the type; add a `use` for the trait |
| `E0425` | cannot find value in this scope | Typo, or the name is in another module | Fix the name or add a `use` |

---

<a id="resources"></a>

## 🔗 Resources

| Resource | Use it for |
| :--- | :--- |
| 📖 [The Rust Programming Language](https://doc.rust-lang.org/book/) | The main book. Offline: `rustup doc --book` |
| 🧪 [Rust by Example](https://doc.rust-lang.org/rust-by-example/) | Short runnable examples per topic |
| 🏋️ [Rustlings](https://github.com/rust-lang/rustlings) | Small exercises. Do them with the Book |
| 📚 [Standard library docs](https://doc.rust-lang.org/std/) | API reference. Offline: `rustup doc --std` |
| 🃏 [cheats.rs](https://cheats.rs/) | A dense one-page cheatsheet |
| 🛝 [Rust Playground](https://play.rust-lang.org/) | Run code in the browser |
| 📦 [crates.io](https://crates.io/) / [docs.rs](https://docs.rs/) | Find crates / read crate docs |
| 🔌 [The Embedded Rust Book](https://docs.rust-embedded.org/book/) | Bare-metal microcontrollers (`no_std`) |
