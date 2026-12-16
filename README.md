# Assignment 1 — Numeric Data Inspector

x86-64 assembly (NASM syntax) · SASM IDE

---

## A. Project Overview

This assignment covers the basics of x86-64 assembly programming: how numbers are stored in
memory, how they move between memory and registers, and how the processor does arithmetic.

The **Numeric Data Inspector** (`src/numeric_inspector.asm`) is a small program with no
input or output. All of its behaviour can be seen in the SASM debugger by looking at registers
and memory. It:

- declares variables of four different sizes (`db`, `dw`, `dd`, `dq`) and one constant (`equ`);
- loads them into 64-bit registers using `MOV` and `MOVZX`;
- copies every loaded value into reserved `.bss` memory and compares each copy with its
  register (`copies_ok = 1` when all match);
- performs addition, subtraction, multiplication and unsigned division on `first_number` and
  `second_number`, and stores the quotient and the remainder;
- performs one signed operation (`-37 + 8 = -29`) to show two's complement arithmetic;
- uses the `MULTIPLIER` constant as an immediate operand (`125 * 3 = 375`).

## B. Environment and Program Structure

| Item         | Value                                   |
|--------------|-----------------------------------------|
| IDE          | SASM (Simple ASM)                       |
| Assembler    | NASM                                    |
| Architecture | x86-64                                  |
| Syntax       | Intel (NASM)                            |
| Linker       | gcc (SASM's default for x64 mode)       |
| OS tested    | Linux (Arch), NASM 2.16, GCC, GDB       |

### Program sections

| Section | Purpose in this program |
|---------|-------------------------|
| `.data` | **Initialized** data. The seven variables from Part A. Their values are stored inside the executable file. |
| `.bss`  | **Uninitialized** data. Space is reserved with `resq` for the copies and the results. It does not take space in the file; the OS fills it with zeros when the program starts. |
| `.text` | **Code**: the machine instructions. This section is read-only and executable. |

`default rel` at the top makes NASM use RIP-relative addressing (`[rip + offset]`) for
variables. Modern Linux gcc builds position-independent executables (PIE) by default, and
32-bit absolute addresses cannot be used in them.

`%include "io64.inc"` is SASM's standard macro file. It defines `CMAIN` and the I/O macros.
This program does not print anything, but the include keeps the file in SASM's usual format.

### Entry point

```nasm
global main
main:
```

SASM links the program with gcc, so execution starts in the C runtime startup code and then
calls `main`, just like in a C program. `global` exports the `main` label so the linker can
find it. The first instruction, `mov rbp, rsp`, comes from SASM's template and is needed
for its debugger. At the end, `xor eax, eax` puts 0 in `RAX` (the exit code) and `ret`
returns to the C runtime.

### Registers and memory

- **Registers** are 16 small 64-bit storage cells inside the CPU (`RAX`, `RBX`, `RCX`, `RDX`,
  `RSI`, `RDI`, `RBP`, `RSP`, `R8`–`R15`), plus `RIP` and `RFLAGS`. They are very fast to
  access, and most instructions work on them.
- **Memory** (RAM) is much larger but slower. It is addressed by byte, and a variable name is
  just a label for an address.
- x86 does not allow an instruction to have **two memory operands**. To copy a value from one
  variable to another, it must go through a register: memory → register → memory.

## C. Data Representation

### Declared data and sizes

| Variable        | Directive | Size (bytes) | Hex                  | Decimal               |
|-----------------|-----------|--------------|----------------------|-----------------------|
| `byte_value`    | `db`      | 1            | `0x2A`               | 42                    |
| `word_value`    | `dw`      | 2            | `0x1234`             | 4660                  |
| `dword_value`   | `dd`      | 4            | `0x12345678`         | 305 419 896           |
| `qword_value`   | `dq`      | 8            | `0x1122334455667788` | 1 234 605 616 436 508 552 |
| `first_number`  | `dq`      | 8            | `0x7D`               | 125                   |
| `second_number` | `dq`      | 8            | `0x08`               | 8                     |
| `signed_number` | `dq`      | 8            | `0xFFFFFFFFFFFFFFDB` | −37                   |
| `MULTIPLIER`    | `equ`     | 0 (no memory)| `0x3`                | 3                     |

**db / dw / dd / dq** mean *define byte / word / doubleword / quadword*. They reserve 1, 2, 4
and 8 bytes of memory and set the initial value. The directive sets the size of the storage.
Because of this, each variable must be read with a matching operand size, for example
`byte [byte_value]` or `word [word_value]`.

**Variable vs constant.** A variable (`db`, `dq`, …) is a named location in memory. It has an
address, takes space, and can be changed while the program runs. A constant made with `equ` is
only a name for a number during assembly. NASM replaces `MULTIPLIER` with `3` inside the
instruction itself (an *immediate operand*). It has no address, uses no memory, and cannot be
changed at run time.

### Binary and hexadecimal representation

| Value | Binary | Hex |
|-------|--------|-----|
| 42 (`byte_value`) | `0010 1010` | `0x2A` |
| 4660 (`word_value`) | `0001 0010 0011 0100` | `0x1234` |
| 125 (`first_number`) | `0111 1101` | `0x7D` |
| 8 (`second_number`) | `0000 1000` | `0x08` |
| 133 (sum) | `1000 0101` | `0x85` |
| 117 (difference) | `0111 0101` | `0x75` |
| 1000 (product) | `0011 1110 1000` | `0x3E8` |

Each hex digit is exactly 4 bits. That is why `0x1234` splits cleanly into
`0001 | 0010 | 0011 | 0100`.

### Signed integers (two's complement)

To get −37 in two's complement:

```
 37        = 0000 ... 0010 0101
 invert    = 1111 ... 1101 1010
 + 1       = 1111 ... 1101 1011   = 0xFFFFFFFFFFFFFFDB
```

The most significant bit is the **sign bit**: 1 means negative. The result of the signed
operation is −29 = `0xFFFFFFFFFFFFFFE3`:

```
  0xFFFFFFFFFFFFFFDB   (-37)
+ 0x0000000000000008   (  8)
= 0xFFFFFFFFFFFFFFE3   (-29)
```

This is the same `ADD` instruction that is used for unsigned numbers. In two's complement,
signed and unsigned addition produce the same bit pattern. Only the meaning of the result and
of the flags (SF/OF for signed, CF for unsigned) is different.

### Little-endian layout of `qword_value`

`qword_value = 0x1122334455667788` is stored in memory with the **least significant byte first**:

| Address           | +0   | +1   | +2   | +3   | +4   | +5   | +6   | +7   |
|-------------------|------|------|------|------|------|------|------|------|
| `qword_value`     | `88` | `77` | `66` | `55` | `44` | `33` | `22` | `11` |

The debugger confirms it (`x/8xb &qword_value`):

```
<qword_value>:  0x88  0x77  0x66  0x55  0x44  0x33  0x22  0x11
```

## D. Implementation and Results

### Data transfer instructions

| Instruction | What it does here |
|-------------|-------------------|
| `movzx rax, byte [byte_value]` | Reads 1 byte and **zero-extends** it to 64 bits (the upper 56 bits become 0). |
| `movzx rcx, word [word_value]` | Reads 2 bytes and zero-extends them to 64 bits. |
| `mov edx, [dword_value]` | Reads 4 bytes into `EDX`. On x86-64, writing a 32-bit register **automatically clears** the upper 32 bits of the 64-bit register. That is why there is no `movzx r64, r/m32` form. |
| `mov rsi, [qword_value]` | Plain 8-byte load. |
| `mov r8, [first_number]` / `mov r9, [second_number]` | 8-byte loads. `R8 = 125` and `R9 = 8` are kept for all the arithmetic. |
| `mov [copy_*], reg` | Register → memory store into `.bss`. |

**Register vs memory operand.** In `add rax, r9` both operands are registers: the values are
already inside the CPU. In `cmp rax, [copy_byte]` the second operand is in memory: the CPU
first has to calculate the address and read 8 bytes from RAM. The square brackets mean "the
contents at this address". Without brackets, `copy_byte` would be the address itself.

After storing, each register is compared with its copy (`cmp` + `jne`). If none of them
differ, `copies_ok` is set to 1. The debugger shows `copies_ok = 1`.

### Arithmetic instructions

Before each operation `RAX` gets 125 from `R8`, because the previous result overwrote it.

| Operation | Code | Notes |
|-----------|------|-------|
| Addition | `mov rax, r8` → `add rax, r9` | `RAX = 125 + 8` |
| Subtraction | `mov rax, r8` → `sub rax, r9` | `RAX = 125 − 8` |
| Multiplication | `mov rax, r8` → `imul rax, r9` | Two-operand form, 64-bit result in `RAX` |
| Unsigned division | `mov rax, r8` → `xor edx, edx` → `div r9` | `DIV` divides the **128-bit** number `RDX:RAX`. Here `RDX` still holds `0x12345678` from Task 1, so it must be zeroed first. Otherwise the dividend would be a huge number and the quotient would not fit in `RAX` (divide error). After the instruction, `RAX` = quotient and `RDX` = remainder. |
| Signed addition | `mov r11, [signed_number]` → `add r11, r9` | −37 + 8 = −29 |
| Constant | `imul rax, r8, MULTIPLIER` | Three-operand `IMUL`. `MULTIPLIER` is placed in the instruction as an immediate. |

### Expected vs actual results

| Result variable     | Operation        | Expected | Actual (debugger)            | ✓ |
|---------------------|------------------|----------|------------------------------|---|
| `sum_result`        | 125 + 8          | 133      | 133                          | ✓ |
| `diff_result`       | 125 − 8          | 117      | 117                          | ✓ |
| `product_result`    | 125 × 8          | 1000     | 1000                         | ✓ |
| `quotient_result`   | 125 ÷ 8          | 15       | 15                           | ✓ |
| `remainder_result`  | 125 mod 8        | 5        | 5                            | ✓ |
| `signed_result`     | −37 + 8          | −29      | −29 (`0xFFFFFFFFFFFFFFE3`)   | ✓ |
| `scaled_result`     | 125 × MULTIPLIER | 375      | 375                          | ✓ |
| `copies_ok`         | copies == registers | 1     | 1                            | ✓ |

Registers after Part B / Task 1:

| Register | Value                | Source |
|----------|----------------------|--------|
| `RAX`    | `0x000000000000002A` | `byte_value` (movzx) |
| `RCX`    | `0x0000000000001234` | `word_value` (movzx) |
| `RDX`    | `0x0000000012345678` | `dword_value` (mov 32-bit) |
| `RSI`    | `0x1122334455667788` | `qword_value` |
| `R8`     | `0x000000000000007D` | `first_number` = 125 |
| `R9`     | `0x0000000000000008` | `second_number` = 8 |

After `div r9`: `RAX = 15` (quotient), `RDX = 5` (remainder).
After the signed add: `R11 = 0xFFFFFFFFFFFFFFE3` = −29.

The full debugger log is in [`docs/gdb_verification.txt`](docs/gdb_verification.txt).

### Screenshots (SASM)

| What | Screenshot |
|------|------------|
| Registers after loading values (breakpoint at line 56) | ![registers](docs/screenshots/01_registers_loaded.png) |
| Quotient / remainder in RAX / RDX after `DIV` (line 101) | ![div](docs/screenshots/02_division.png) |
| Negative result −29 in R11 (line 107) | ![signed](docs/screenshots/03_signed_result.png) |
| All results in memory: 133, 117, 1000, 15, 5, −29, 375; `R10 = 1` means every copy check passed (line 113) | ![memory](docs/screenshots/04_memory_results.png) |

## E. Instructions to Assemble and Run

**Source file:** `src/numeric_inspector.asm`

### In SASM

1. *Settings → Settings → Build*:
   - Mode: **x64**
   - Assembler: **NASM**
   - Assembly options: `-g -f elf64 $SOURCE$ -l $LSTOUTPUT$ -o $PROGRAM.OBJ$`
     (on Windows: `-g -f win64 ...`)
   - Linker: **gcc**, options: `$PROGRAM.OBJ$ $MACRO.OBJ$ -g -o $PROGRAM$ -m64` (SASM's defaults)
2. *File → Open* → `src/numeric_inspector.asm`.
3. *Build → Build* (Ctrl+F9). There should be no errors.
4. Place breakpoints (click a line number) on lines **56, 101, 107, 113**, then *Debug → Debug*
   (F5). A breakpoint stops the program **before** that line runs, so each one shows the
   result of the instruction above it.
5. Open *Debug → Show Registers* and *Debug → Show Memory*. In the memory window, add
   variables by name (e.g. `sum_result`, `quotient_result`, `signed_result`, `copies_ok`) with type
   *d* (signed decimal) / *h* (hex) and size 8 bytes.
6. Step with F10/F11 and watch the registers change.

### From the terminal (Linux, alternative)

```bash
nasm -f elf64 -g -F dwarf -I/usr/share/sasm/include/ src/numeric_inspector.asm -o numeric_inspector.o   # io64.inc comes with SASM
gcc -g -m64 numeric_inspector.o -o numeric_inspector
./numeric_inspector; echo "exit code: $?"     # prints 0, no other output
gdb ./numeric_inspector                       # break numeric_inspector.asm:113 / run / info registers
```

## F. Reflection

This assignment showed me that assembly has no real "types". Memory is just a long row of
bytes, and the same eight bytes can be −37 or a huge positive number. Only the instruction
decides what they mean. Because of this, I had to think about size all the time: `byte`,
`word` or `qword`, and whether to use `MOV` or `MOVZX`. I also saw how closely registers,
memory and instructions are connected. Almost everything has to pass through a register first,
because x86 cannot copy from one memory location to another directly. Even a simple
`125 + 8` became three steps: load, add, store. Each step was easy to follow in the debugger,
because I could watch one register change after each line.

The hardest part was `DIV`. At first I did not understand why the result could be wrong, until
I saw that the dividend is the pair `RDX:RAX`. `RDX` still held `0x12345678` from an earlier
load, so it had to be cleared with `xor edx, edx` first. I also got a linker error about PIE,
which I fixed with `default rel`. Compared with a high-level language like C or Python, assembly
is much slower to write, but nothing is hidden. In C, `a / b` and `a % b` look like two
separate operations, but the CPU actually gets both from one `DIV`. Seeing negative numbers
stored as `0xFF...DB` made two's complement much clearer for me than reading about it in
theory.

## Data Representation Analysis (Questions 1–10)

**1. Binary vs decimal vs hexadecimal.** These are positional number systems with base 2, 10
and 16. Decimal uses digits 0–9, binary uses 0–1 (this is how hardware stores data), and hex
uses 0–9 and A–F. One hex digit equals exactly 4 bits, so hex is a short way to write binary.

**2. 42 in binary and hex.**
42 = 32 + 8 + 2 = **`0b101010`** (`0010 1010` as a byte).
Grouping into nibbles: `0010` = 2, `1010` = A, so the result is **`0x2A`** (the value of
`byte_value`).

**3. Bits per size.** byte = **8**, word = **16**, doubleword = **32**, quadword = **64**.

**4. Signed vs unsigned.** Unsigned integers use all bits for magnitude (64-bit range:
0 … 2⁶⁴−1). Signed integers use the top bit as the sign (64-bit range: −2⁶³ … 2⁶³−1).
The bits are the same; only the meaning changes. For example, `0xFF...DB` is −37 as signed
and 18 446 744 073 709 551 579 as unsigned. Instructions choose the meaning: `DIV`/`MUL` and
`JA`/`JB` treat values as unsigned, while `IDIV`/`IMUL` and `JG`/`JL` treat them as signed.

**5. Two's complement.** To negate a number, invert all its bits and add 1. For example,
−37 = `NOT(37) + 1` = `0xFF…DB`. Zero has only one representation, and the same adder circuit
works for both positive and negative numbers.

**6. Little-endian.** x86 stores the **least significant byte at the lowest address**.
`qword_value = 0x1122334455667788` appears in memory as `88 77 66 55 44 33 22 11`. Historical
and practical reasons: it continues the design of the 8080/8086. Also, the low part of a value
is at the same address no matter the size, so reading `byte [qword_value]` gives `0x88`, the
low byte. Multi-byte addition with carry also starts naturally from the lowest address.

**7. Register vs memory location.** A register is inside the CPU. There are only a few of them,
they are accessed by name, and access takes about one cycle. A memory location is in RAM.
There are billions of them, they are accessed by address, and access is slower (it goes through
caches). Most instructions allow at most one memory operand.

**8. Loading with MOVZX into a 64-bit register.** The smaller source (8 or 16 bits) is copied
into the low bits, and **all upper bits are filled with zeros**. For example,
`movzx rax, byte [byte_value]` gives `RAX = 0x000000000000002A`, whatever `RAX` held before.

**9. MOV vs MOVZX.** `MOV` copies data and both operands must be the **same size**. A
`mov al, [byte_value]` changes only `AL`, and the other 56 bits of `RAX` keep old data.
`MOVZX` allows a **smaller source and a larger destination** and zero-fills the extra bits.
(`MOVSX` does the same but copies the sign bit into the upper bits; it is used for signed
values.)

**10. Instruction pointer and general-purpose registers.** `RIP` holds the address of the
**next instruction**. The CPU repeats *fetch* (from `[RIP]`) → *decode* → *execute*, and `RIP`
moves forward automatically, or is changed by `jmp`, `call` and `ret`. General-purpose
registers (`RAX` … `R15`) hold the **data and addresses** the instructions work on. Some have
special roles: `RAX`/`RDX` in `DIV` and `MUL`, `RSP` as the stack pointer, and `RAX` for the
return value.
