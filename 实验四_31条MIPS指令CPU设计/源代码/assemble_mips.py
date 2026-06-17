#!/usr/bin/env python3
"""Small two-pass assembler for the 31-instruction CPU experiment."""

from __future__ import annotations

import argparse
import re
from pathlib import Path


R3 = {
    "add": 0x20, "addu": 0x21, "sub": 0x22, "subu": 0x23,
    "and": 0x24, "or": 0x25, "xor": 0x26, "nor": 0x27,
    "slt": 0x2A, "sltu": 0x2B,
}
SHIFT = {"sll": 0x00, "srl": 0x02, "sra": 0x03}
VSHIFT = {"sllv": 0x04, "srlv": 0x06, "srav": 0x07}
I3 = {
    "addi": 0x08, "addiu": 0x09, "slti": 0x0A, "sltiu": 0x0B,
    "andi": 0x0C, "ori": 0x0D, "xori": 0x0E,
}
BRANCH = {"beq": 0x04, "bne": 0x05}
MEM = {"lw": 0x23, "sw": 0x2B}
JUMP = {"j": 0x02, "jal": 0x03}


def reg(token: str) -> int:
    aliases = {"zero": 0, "ra": 31}
    token = token.strip().lower().lstrip("$")
    if token in aliases:
        return aliases[token]
    value = int(token, 0)
    if not 0 <= value < 32:
        raise ValueError(f"invalid register: {token}")
    return value


def number(token: str) -> int:
    return int(token.strip(), 0)


def tokenize(line: str) -> list[str]:
    return [x for x in re.split(r"[\s,]+", line.strip()) if x]


def clean_lines(text: str) -> list[str]:
    result = []
    for raw in text.splitlines():
        line = raw.split("#", 1)[0].strip()
        if line and not line.startswith("."):
            result.append(line)
    return result


def encode_r(rs: int, rt: int, rd: int, shamt: int, funct: int) -> int:
    return (rs << 21) | (rt << 16) | (rd << 11) | (shamt << 6) | funct


def encode_i(op: int, rs: int, rt: int, imm: int) -> int:
    return (op << 26) | (rs << 21) | (rt << 16) | (imm & 0xFFFF)


def assemble(source: Path) -> tuple[list[int], dict[str, int]]:
    lines = clean_lines(source.read_text(encoding="utf-8"))
    labels: dict[str, int] = {}
    instructions: list[tuple[int, str]] = []
    pc = 0

    for line in lines:
        while ":" in line:
            label, line = line.split(":", 1)
            labels[label.strip()] = pc
            line = line.strip()
            if not line:
                break
        if line:
            instructions.append((pc, line))
            pc += 4

    words: list[int] = []
    for pc, line in instructions:
        t = tokenize(line)
        op = t[0].lower()
        if op in R3:
            rd, rs, rt = map(reg, t[1:4])
            word = encode_r(rs, rt, rd, 0, R3[op])
        elif op in SHIFT:
            rd, rt, shamt = reg(t[1]), reg(t[2]), number(t[3])
            word = encode_r(0, rt, rd, shamt & 0x1F, SHIFT[op])
        elif op in VSHIFT:
            rd, rt, rs = reg(t[1]), reg(t[2]), reg(t[3])
            word = encode_r(rs, rt, rd, 0, VSHIFT[op])
        elif op == "jr":
            word = encode_r(reg(t[1]), 0, 0, 0, 0x08)
        elif op in I3:
            rt, rs, imm = reg(t[1]), reg(t[2]), number(t[3])
            word = encode_i(I3[op], rs, rt, imm)
        elif op == "lui":
            word = encode_i(0x0F, 0, reg(t[1]), number(t[2]))
        elif op in MEM:
            match = re.fullmatch(r"(-?(?:0x[0-9a-fA-F]+|\d+))\((\$?[A-Za-z0-9]+)\)", t[2])
            if not match:
                raise ValueError(f"bad memory operand: {t[2]}")
            imm, base = number(match.group(1)), reg(match.group(2))
            word = encode_i(MEM[op], base, reg(t[1]), imm)
        elif op in BRANCH:
            target = labels[t[3]]
            offset = (target - (pc + 4)) // 4
            word = encode_i(BRANCH[op], reg(t[1]), reg(t[2]), offset)
        elif op in JUMP:
            word = (JUMP[op] << 26) | ((labels[t[1]] >> 2) & 0x03FFFFFF)
        else:
            raise ValueError(f"unsupported instruction at 0x{pc:08x}: {line}")
        words.append(word)
    return words, labels


def main() -> None:
    parser = argparse.ArgumentParser()
    parser.add_argument("source", type=Path)
    parser.add_argument("output", type=Path)
    args = parser.parse_args()
    words, labels = assemble(args.source)
    args.output.write_text("".join(f"{word:08x}\n" for word in words), encoding="ascii")
    args.output.with_suffix(".map").write_text(
        "".join(f"{name} 0x{address:08x}\n" for name, address in sorted(labels.items(), key=lambda item: item[1])),
        encoding="ascii",
    )
    print(f"assembled {len(words)} instructions -> {args.output}")


if __name__ == "__main__":
    main()
