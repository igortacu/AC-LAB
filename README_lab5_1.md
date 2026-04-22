# Lab 5.1 — NASM x86_64 (macOS)

Implementation file: `lab5_1.asm`

## Variant mapping for number 25

According to the lab rule used here:
1. `25 > 15` → `25 / 2 = 12.5` → rounded to `13`
2. `13` is odd → `+3` → `16`, adjust (`>15`) → `8`
3. `8` is even → `+2` → `10`

Chosen variants: **13, 8, 10**.

## Implemented expressions

1. `A = (A + B) - (C + D)`
2. Variant 13: `z = ((-a + b)/c + 2*d)/e`
3. Variant 8: `z = (-a + b + c + 1)^3 / (a - b*c + d)^2`
4. Variant 10: `z = (-a*a + b*b) / (a*a - b*b - 5)`

## Build and run (macOS)

```bash
nasm -f macho64 lab5_1.asm -o lab5_1.o
ld -macos_version_min 10.7 -syslibroot "$(xcrun --sdk macosx --show-sdk-path)" -lSystem -e _start lab5_1.o -o lab5_1
./lab5_1
```

## Notes

- Integer arithmetic is used (`idiv` for signed division), so division results are integer quotients.
- Code contains comments for registers/instructions, as requested in the lab.
