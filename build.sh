#!/bin/sh
set -euo pipefail

EXPECTED_HASH="d4157c2509cfaabe50c38aacf6824a670de9454aa16bab4e47f8b298eb4ed213"
SRC_FILE="Unity"
TGT_FILE="Unity_fixed"

echo "Checking for Unity 2022.3.22f1 editor..."
if [ -f "$SRC_FILE" ]; then
    echo "Verifying checksum..."
    if echo "$EXPECTED_HASH  $SRC_FILE" | sha256sum --check --quiet -; then
        echo "Checksum matches."
    else
        echo "Error: Checksum mismatch! $SRC_FILE is corrupted or altered." >&2
        exit 1
    fi
else
    echo "Error: Unity 2022.3.22f1 editor not found at $SRC_FILE" >&2
    exit 1
fi

echo "Assembling patch data..."
as --64 -o patch.o patch.S
ld -o patch.elf patch.o -T link.ld --no-dynamic-linker -z noexecstack
rm patch.o

echo "Extracting patch data..."
objcopy -O binary --only-section=.text.patch1 patch.elf patch1.bin
objcopy -O binary --only-section=.text.patch2 patch.elf patch2.bin
objcopy -O binary --only-section=.text.patch3 patch.elf patch3.bin
rm patch.elf
printf 'P\x7fq\x03\x00\x00\x00\x00P\x7fq\x03\x00\x00\x00\x00' > patch4.bin

echo "Patching Unity editor..."
cp "$SRC_FILE" "$TGT_FILE"
dd if=patch1.bin of="$TGT_FILE" bs=1 seek=$((0x253b830)) conv=notrunc status=none
dd if=patch2.bin of="$TGT_FILE" bs=1 seek=$((0x2510380)) conv=notrunc status=none
dd if=patch3.bin of="$TGT_FILE" bs=1 seek=$((0x4cb4be0)) conv=notrunc status=none
dd if=patch4.bin of="$TGT_FILE" bs=1 seek=$((0x108)) conv=notrunc status=none
rm patch1.bin patch2.bin patch3.bin patch4.bin
echo Patch completed!
