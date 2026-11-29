# Dr. Driving Lite

Dr. Driving Lite is a 2D driving game written in 16-bit x86 assembly. It runs as a DOS .COM program and draws its graphics directly in VGA Mode 13h. The game includes a highway challenge and a parking challenge.

## Project Information

- **Project:** Dr. Driving Lite
- **Developers:** Aaliyan Aziz (L25-0718) and Ashhal Maqsood (L25-0600)
- **Language:** 16-bit x86 Assembly
- **Assembler:** NASM
- **Program format:** DOS .COM

## Game Overview

Choose a level from the main menu:

1. **Highway — Level 1:** Drive through traffic and reach 1,000 metres before time or fuel runs out.
2. **Parking — Level 2:** Avoid parked cars and cones, enter the marked parking bay, and bring the car to a complete stop.

Both levels use the same driving controls. The screen displays the car's speed, remaining time, and fuel. The parking level also shows the distance to the bay and a proximity sensor for nearby obstacles.

## Controls

| Key | Action |
| --- | --- |
| 1 | Start Highway — Level 1 from the main menu |
| 2 | Start Parking — Level 2 from the main menu |
| Up Arrow | Accelerate |
| Space | Brake |
| Down Arrow | Reverse |
| Left Arrow | Move toward the left lane |
| Right Arrow | Move toward the right lane |
| Esc | Leave the current level; on the main menu, exit the game |
| Any key | Continue after a level ends |

Lane changes are available while the car is moving. In the parking level, use the arrows to line up with the marked bay.

## Level Objectives and Scoring

### Highway

Reach **1,000 metres** to complete the level. The level ends if time or fuel runs out. Traffic collisions stop the car and deduct **50 points**; the score cannot fall below zero. The score increases as you reach new distance milestones.

### Parking

Park in the marked bay and stop completely. The car must be in the center lane, with its position inside the target stopping area (approximately **16–19 metres** from the start). The parking level has a lower speed limit of **15 km/h**. Avoid the parked cars and cones; collisions stop the car and deduct **50 points**. The level also ends if time or fuel runs out.

## Requirements

- NASM, to assemble the source file.
- A DOS-compatible environment with 16-bit x86 real-mode support.
- VGA Mode 13h support (320 × 200 pixels, 256 colours) and compatible BIOS/DOS services.
- DOSBox, DOSBox-X, or another compatible DOS environment is recommended.

This program uses DOS and BIOS interrupts, changes the video mode and palette, and installs a keyboard interrupt handler while it is running. It is intended to run inside a compatible DOS environment rather than as a native modern Windows, macOS, or Linux application.

## Build

From a terminal with NASM installed, navigate to the folder containing the assembly source and assemble it:

    nasm -f bin project.asm -o DRDRIVE.COM

Replace your_source_file.asm with the actual name of the .asm file in your repository. The command creates DRDRIVE.COM.

## Run

1. Build DRDRIVE.COM using the command above.
2. Start DOSBox or another compatible DOS environment.
3. Mount the folder containing DRDRIVE.COM as a DOS drive. For example, at the DOSBox prompt:

       mount c C:\path\to\your\project
       c:

4. Start the game:

       DRDRIVE

The game returns to text mode when you exit.

## Implementation Notes

- The program is assembled as a DOS .COM binary with its origin set to 0x100.
- Graphics are drawn in VGA Mode 13h with a custom palette.
- The game renders to an off-screen buffer and copies each frame to video memory.
- A custom keyboard interrupt handler tracks key presses for driving and menu input. The handler is restored when the program exits.
- The game loop uses the BIOS clock for timing.
- Highway traffic and parking obstacles are drawn and updated by the game itself; no external game assets are required by the pasted source.

## Repository Contents

Update this list to match the files you submit:

- README.md — project overview, controls, requirements, and build/run instructions.
- project.asm — replace this entry with the actual assembly source filename.


## Submission Details to Complete

Before submitting, add any information required by your course or repository:

- **Course / subject:** Computer Organization and Assembly Language
- **Instructor:** Sana Fatima
- **Section / semester:** BCS-3H
- **Institution:** Fast NUCES Lahore. 
- **Repository URL:** https://github.com/AshhalMaqsood/Dr-Driving-Lite




