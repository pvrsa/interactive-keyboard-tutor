# Interactive Keyboard Tutor

A lightweight, native macOS MIDI piano & keyboard practice app built with **Swift 6**, **SwiftUI**, **CoreMIDI**, and **AVAudioEngine**—with zero third-party dependencies.

Interactive Keyboard Tutor bridges **music theory → tactile keyboard fluency → rhythmic precision → playing songs** for learners using a physical MIDI keyboard (or the built-in QWERTY / clickable keyboard fallback).

## Features

- **Real-Time MIDI Visualizer & Free Play**
  - Plug-and-play CoreMIDI (UMP `._1_0`) input with hot-plugging and `All MIDI Inputs` or single-device selection.
  - Configurable keyboard range (`25 / 32 / 49 / 61 / 88` keys; defaults to `49` keys `C2–C6`).
  - Live note names, velocity, sustain pedal (`CC64`), 2-note interval naming, and bass-weighted chord / 3–7 shell voicing detection.
  - **Lock to Key** dropdown with subtle in-key tinting and live Roman-numeral badges (`I`, `IV`, `V7`, `vi`, `iv`, `bVII`).
  - Built-in **QWERTY mode** (`A–L` white keys, `W–P` black keys, `Z`/`X` octave shift) and clickable piano keys.
- **12-Key Infinite Flashcard Drill**
  - Endless chord and voicing recall trainer for **Triads**, **7th Chords**, **Shell Voicings**, **Inversions**, and **Roman Numerals**.
  - Supports **Random** (no immediate repeats), **Cycle of 4ths**, and **Chromatic** ordering across all 12 keys or a single locked key.
  - Optional strict bass-inversion checks, keyboard hint overlay, optional metronome click, and live reaction latency (ms), streak, accuracy, and median stats.
- **Built-In Electric Piano & Sample-Accurate Metronome**
  - Zero-asset polyphonic electric-piano DSP synth with transparent soft-knee limiting (zero intermodulation distortion on chords) and instant Mute toggle for side-by-side DAW use (e.g., Ableton Live).
  - Sample-accurate metronome (`4/4`, `3/4`, `2/4`, `6/8` with secondary beat-4 accent, `1x`/`2x` subdivision, `0/1/2` bar count-in) locked to a unified `mach_absolute_time()` / `mHostTime` clock domain with a **Timing Calibration Offset (`-150` to `+150 ms`)** slider.
- **7-Module, 40-Lesson Curriculum**
  1. **Scales & Finger Mechanics** *(Entry Track)* — C, G, F, D, A, Bb, Eb Major & Natural Minors (`Am`, `Em`, `Dm`), contrary motion, hands together.
  2. **Triads & Diatonic Harmony** *(Entry Track)* — 12-key tactile shapes, rapid Major/Minor toggle, Major & Minor diatonic triads, `dim`/`sus2`/`sus4`.
  3. **Inversions & Voice Leading** — Root/1st/2nd inversions, closest-position `I–IV–V` & `I–V–vi–IV`, slash-bass walkdowns, borrowed chords (`IV–iv–I`, `III7`).
  4. **7th Chords, Shells & Grooves** — `maj7`/`m7`/`7`/`m7b5`, 3–7 shells, smooth `ii–V–I`, `4/4` & `3/4` arpeggios, ballad `1–5–8–10` rolls, syncopated comping.
  5. **Sight-Reading & Staff Fluency** *(Entry Track)* — Custom vector Grand/Treble/Bass staff renderer with comprehensive visual notation guides inside Theory cards.
  6. **Melody Over Chord Progressions** *(Entry Track)* — Bass anchors + RH melody, chord-tone targeting, passing tones, broken LH arpeggios + lyrical RH lines, motifs over 7th shells.
  7. **Playable Song Studies** — Complete 8-bar Verse/Chorus arrangements across Pop (`C`), Minor Ballad (`Am`), `6/8` Soul (`G`), and Sunset Groove (`F`).
- **Focused Practice Tools**
  - **Warmup** (wait-for-note) and **Exam** (tempo-scored `60% Pitch + 40% Timing`, dynamic tempo-capped windows) modes.
  - **Key-Aware Live Transposition** (`-6` to `+6` semitones) with enharmonic `SpelledPitch` respelling and automatic C2–C6 octave folding preserving LH/RH separation.
  - **Hands-Split Play-Along** (`Both | RH + Auto-LH | LH + Auto-RH`) on two-hand exercises.
  - **A–B Bar Looping** unified with **Speed Ladder** (`+5 BPM` per clean rep up to target BPM, holding BPM on incomplete reps) and Warmup wait-for-note.
  - **Play Example ("Hear It")**, per-note millisecond diagnostics, and one-click **Drill Weak Spots**.
  - 100% offline atomic JSON persistence in `~/Library/Application Support/KeyboardHelper/progress.json` with automatic corrupt-file backup.

## Requirements

- **macOS 14.0+** (Apple Silicon or Intel)
- **Swift 6** via Xcode 16+ or Apple Command Line Tools (`swift --version`)

## Build, Test & Run

```bash
# Build
swift build

# Run all unit & integration tests (Core, Hardware, Integration)
swift test

# Build, package, and ad-hoc sign Interactive Keyboard Tutor.app
./scripts/bundle_app.sh
open "Interactive Keyboard Tutor.app"
```

> **CommandLineTools Note (macOS 27 CLT):** If `swift build` fails due to a missing `SwiftUIMacros` or `TestingMacros` plugin in the default CLT SDK, use:
>
> ```bash
> export SDKROOT=/Library/Developer/CommandLineTools/SDKs/MacOSX26.5.sdk
> swift test -Xswiftc -plugin-path -Xswiftc /Library/Developer/CommandLineTools/usr/lib/swift/host/plugins/testing
> ./scripts/bundle_app.sh
> ```
>
> `scripts/bundle_app.sh` automatically detects this fallback SDK when needed.

## Keyboard Shortcuts

| Shortcut | Action |
| --- | --- |
| `Cmd+Return` | Start / Stop practice (or Free Play metronome / Flashcards) |
| `Space` | Start / Stop (when QWERTY mode & modals/Settings are closed) |
| `Cmd+R` | Retry current drill |
| `Cmd+E` | Play / Stop example preview |
| `Cmd+M` | Toggle metronome click mute |

## Using Alongside Ableton Live

CoreMIDI shares your MIDI keyboard between Interactive Keyboard Tutor and Ableton Live simultaneously. Simply mute the app's **Synth** in the top transport bar if you prefer Ableton's instrument sounds. Note that Exam Mode scores timing against the app's internal clock (audio click or visual beat LEDs); external MIDI Clock / Ableton Link sync is not included in v1.

## Project Architecture

Internal SwiftPM target names remain `KeyboardCore`, `KeyboardHardware`, `KeyboardHelperUI`, and `KeyboardHelper` for stability:

- `Sources/KeyboardCore/` — Pure Swift music theory, `HardwareContracts`, `HostClock`, curriculum catalog, `DrillGenerator`, `FlashcardEngine`, `ScoringEngine`, `PracticeEngine`, `ExamplePlayer`, and `ProgressStore`.
- `Sources/KeyboardHardware/` — CoreMIDI UMP `._1_0` input (`MIDIManager`), `AVAudioEngine` wrapper (`AudioEngine`), and zero-allocation-on-render DSP state (`SynthAudioState`).
- `Sources/KeyboardHelperUI/` — Discrete-event `@Observable` `AppState`, SwiftUI views (including `FlashcardView`), `TimelineView` + `Canvas` beat rail, and custom vector `StaffNotationView`.
- `Sources/KeyboardHelperApp/` — Thin `@main` executable entry point.
- `Tests/` — `KeyboardCoreTests`, `KeyboardHardwareTests`, and `KeyboardHelperIntegrationTests`.

## License

Released under the [MIT License](LICENSE).
