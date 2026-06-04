# 🎮 Simon Says — Timed Memory Sequence Game

A console-based Simon Says memory game built in 32-bit MASM x86 Assembly 
using the Irvine32 library. Developed as a semester project for Computer 
Organization and Assembly Language at NUST.

## What it does
The game generates random LED color sequences, flashes them on screen with 
decreasing timing as difficulty increases, and challenges the player to repeat 
them from memory. Scores are saved to a persistent leaderboard.

## Features
- 4-color LED simulation using `SetConsoleTextAttribute`
- 3 difficulty levels — Easy (5 lives), Medium (3 lives), Hard (2 lives)
- 3 game modes — Normal, Reverse, Practice
- Non-blocking timed input via `PeekConsoleInput` and `GetTickCount`
- Streak & bonus scoring system
- Persistent top-5 leaderboard saved to `leaderboard.csv`
- Audio feedback with distinct beep tones per button

## Tech Stack
| Component | Details |
|-----------|---------|
| Language | x86 32-bit Assembly (MASM 6.15) |
| Library | Irvine32 |
| Windows API | SetConsoleTextAttribute, GetTickCount, PeekConsoleInput, Beep, CreateFile, ReadFile, WriteFile |
| Platform | Windows (cmd.exe) |

## How to Build & Run
1. Ensure you have MASM 6.15 and Irvine32 installed (`C:\Masm615\`)
2. Copy `ML.EXE`, `LINK32.EXE`, `make32.bat`, `Irvine32.lib` into the project folder
3. Build: `make32 main`
4. Run: `main.exe` (use cmd.exe, not PowerShell)

## Controls
| Key | Button |
|-----|--------|
| 1 | 🔴 Red |
| 2 | 🔵 Blue |
| 3 | 🟢 Green |
| 4 | 🟡 Yellow |

## Team
| Member | Responsibility |
|--------|---------------|
| Aiman | Game logic — sequence generation, difficulty scaling, scoring, file I/O |
| Rudaina | Display — LED rendering, color output, menus, screens |
| Maryam | Input & validation — keyboard handling, timeout, leaderboard |

---
*Built with 🔴🔵🟢🟡 and way too many push/pop pairs.*