# Release checks

Run `pwsh -File tests/run.ps1` from the repository root on Windows. Use `-Factorio "D:\Factorio\bin\x64\factorio.exe"` to override the default Steam path.

The script unpacks the release in a fresh temporary directory, compares all ten locale files and their placeholders, and adds test code only to that copy. Factorio creates a disposable map there. The final output gives the path to the map and logs.

Checks include duplicate groups, shared request deletion, replacement, gaps measuring 6×12, 14×2, 2×30 and 1×1 tiles, and the 70% threshold.

For a manual check, confirm a group with E, select two areas and press Q. Drag along poles in line mode, then try an unpowered stretch and approach the target. Switch to coverage mode and verify that changing items restores your usual build range.
