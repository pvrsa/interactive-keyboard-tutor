# KeyboardHelper — Next Batch Roadmap

> Specification for the **genuinely new** features prioritized after comparing KeyboardHelper against open-source piano trainers (`Orfeo`, `OpenKeys`, `PianoBooster`, `kort`, `piano-chord-tools`, `nootka`, etc.) and auditing the existing codebase.

---

## Context: Already Built vs. New Scope

The following items from earlier comparisons are **already implemented** in this repo and should be extended rather than duplicated:

- **Warmup (wait-for-note) mode & Speed Ladder** (`PracticeEngine.swift`, `AppState.swift`)
- **Hands-split play-along (`HandPracticeMode`)** (`PracticeEngine.applyHandMode(_:to:)`, `PracticeArenaView.swift`)
- **A–B bar looping (`loopEnabled`)** (`PracticeEngine.swift`, `AppState.swift`)
- **Free Play Key Lock & Roman numerals (`freePlayKeyRoot`)** (`FreePlayView.swift`, `Chord.swift`)

---

## 1. Immediate Batch (v1.0 Polish)

### 1.1 Unify Speed Ladder + Warmup Mode with A–B Bar Looping
- **Current gap:** In `Sources/KeyboardCore/Engine/PracticeEngine.swift` (lines 436–461), A–B looping (`if loopEnabled && !speedLadderEnabled`) and Speed Ladder (`if speedLadderEnabled`) are mutually exclusive branches. Turning both on prevents the loop from repeating cleanly when a pass scores below `passThreshold`, and `autoContinueSpeedLadder` defaults to `false` in `AppState.swift`.
- **Target behavior:**
  - When `loopEnabled && speedLadderEnabled`:
    - On a **clean pass** (`sessionResult.overallScore >= passThreshold` and `currentBpm < sequence.targetBpm`): bump `currentBpm = min(currentBpm + 5, sequence.targetBpm)`, update the metronome via `audioEngine?.updateMetronome(...)`, and immediately loop the A–B range at the new tempo.
    - On an **incomplete/below-threshold pass**: keep `currentBpm` unchanged and loop the A–B range again for another rep.
    - When `currentBpm >= sequence.targetBpm`: continue looping at `targetBpm` until stopped (or stop cleanly if `loopEnabled == false`).
  - Ensure **Warmup (wait-for-note) mode** stays active inside A–B loops without advancing past a missed measure/step until the player lands the expected notes.
- **Files touched:**
  - `Sources/KeyboardCore/Engine/PracticeEngine.swift`
  - `Sources/KeyboardHelperUI/App/AppState.swift`
  - `Tests/KeyboardCoreTests/PracticeEngineTests.swift`

### 1.2 Key-Aware Live Transposition (`SpelledPitch` + C2–C6 Folding)
- **Goal:** Multiply the value of every progression, drill, and song study by 12× without authoring duplicate curriculum entries.
- **Design rules:**
  - Add a `transposeSemitones: Int` (`-6...6`, default `0`) parameter or `DrillSequence.transposed(by: Int, targetKey: PitchClass?, preferFlats: Bool?) -> DrillSequence` helper.
  - **Do not** shift raw MIDI integers alone—respell `expectedSpelledPitches` (and chord/display labels) through `SpelledPitch` using the target key's flat/sharp convention so `StaffNotationView` renders valid notation (e.g., `F#` vs `Gb`, `Bb` instead of `A#`).
  - **49-key range guard:** Fold out-of-range notes by octave (`±12`) to stay strictly within **C2–C6 (MIDI 36–84)**, preserving bass/treble separation where possible (avoid collapsing LH and RH onto the exact same octave if room allows).
  - Keep `leftHandNotes`, `rightHandNotes`, `expectedNotes`, and `expectedSpelledPitches` in sync on every `DrillStep`.
- **UI:**
  - Compact `Key / Transpose` stepper or menu in `PracticeArenaView` (hidden or subtle until adjusted; resets or persists per lesson choice).
- **Files touched:**
  - `Sources/KeyboardCore/Models/Note.swift` (if adding helper for key-aware respelling / octave folding)
  - `Sources/KeyboardCore/Models/Curriculum.swift` (`DrillSequence.transposed(...)`)
  - `Sources/KeyboardHelperUI/App/AppState.swift` (apply transpose before caching `previewSequence` and starting `PracticeEngine`)
  - `Sources/KeyboardHelperUI/Views/PracticeArenaView.swift`
  - `Tests/KeyboardCoreTests/DrillGeneratorTests.swift`

### 1.3 12-Key Infinite Flashcard Drill
- **Goal:** Provide a zero-friction daily chord/voicing speed trainer inspired by `piano-chord-tools`, without lesson-wrapper overhead.
- **Design:**
  - Standalone lightweight mode/destination (or quick-launch card from the sidebar / Free Play) that generates an endless stream of prompts.
  - Filterable prompt pool:
    - **Categories:** Triads, 7th chords, Shell voicings, Inversions, or Roman numerals in a chosen key (or cycling all 12 keys).
    - **Order:** Random (no immediate repeats) or Cycle of Fourths / Chromatic.
  - Reuses `ChordDetector` to validate the played MIDI chord (accepting octave equivalents or strict inversions depending on filter) and `MetronomeClock` for optional click pacing.
  - Records per-prompt **reaction latency (ms)** (time from prompt reveal to correct chord match) and accuracy—feeding directly into the v1.1 Heatmap.
- **Files touched:**
  - `Sources/KeyboardCore/Engine/DrillGenerator.swift` (or new `FlashcardEngine.swift`)
  - `Sources/KeyboardCore/Models/Chord.swift`
  - `Sources/KeyboardHelperUI/Views/` (minimal flashcard view reusing `PianoKeyboardView`)

---

## 2. v1.1 — High-Value Practice Multipliers

### 2.1 12-Key Fluency Heatmap & "5-Minute Daily Warmup"
- **Data model (`ProgressStore`):**
  - Store a compact mastery map keyed by `(PitchClass, category/quality)` with rolling accuracy (`0...1`), rolling median **reaction latency (ms)**, attempt count, and last-practiced timestamp.
  - Negligible JSON footprint (fixed small set of keys × qualities).
- **UI & workflow:**
  - Visual 12-key grid highlighting fast/accurate keys vs. hesitant/rusty ones (e.g., `C` 350 ms vs. `F#m` 900 ms).
  - One-click **"5-Minute Daily Warmup"** button that builds a timed session weighted toward the user's lowest-mastery or slowest items.
- **Why beyond Weak-Spot drills:** Weak-Spot drills react only to the single run you just finished; the mastery matrix tracks long-term fluency across weeks.

### 2.2 Custom Chord Progression Looper (Sandbox)
- **Goal:** Bridge structured lessons to real songs and Jam/Ableton Live workflows.
- **Features:**
  - Lightweight bar-chord parser inside Free Play / Practice (e.g., `| Dm7 | G7 | Cmaj7 | A7 |`) plus built-in presets (12-bar blues, `ii–V–I`, gospel, neo-soul).
  - Loops with the metronome, voice-leading hints on `PianoKeyboardView`, Roman numeral display (reusing `ChordDetector.romanNumeral(...)`), and live transposition from §1.2.

### 2.3 MIDI-Mapped Hands-Free Transport Controls
- **Goal:** Keep hands on the keyboard without reaching for the MacBook trackpad.
- **Initial mappings:**
  - Double-tap sustain pedal (`CC64`) while stopped to **Start / Retry**.
  - Optional learnable MIDI CC binding in `SettingsView` for **Start/Stop**, **Retry**, and **Toggle Loop**.

---

## 3. Deferred (v1.2+) & Explicitly Skipped

| Item | Status | Rationale |
| --- | --- | --- |
| **Standard MIDI File (`.mid`) Import** | Defer to v1.2 | `AVFoundation` / `MusicSequence` parses `.mid`, but real files need a track filter (drop drums/strings), quantizer, proper LH/RH splitter, enharmonic spelling, and C2–C6 range folding before they feel good in KeyboardHelper. |
| **Ear-to-Keyboard Drill** | Backlog (v1.2+) | Plays a reference cadence + mystery interval/triad via `ExamplePlayer`, hides the prompt, and grades MIDI input. Low engine cost, nice theory complement. |
| **SoundFont (`.sf2`) / `AVAudioUnitSampler`** | Low Priority / Optional | Quality `.sf2` pianos use 50–300 MB RAM (exceeding the lightweight RAM budget). If ever added, keep `SynthAudioState` as default and load macOS's built-in GM bank (`/System/Library/Components/CoreAudio.component/Contents/Resources/gs_instruments.dls`) or a user `.sf2` strictly on demand. |
| **Falling-Note Waterfall Toggle** | Skip | High UI complexity and works against building theory-to-hand fluency instead of visual Synthesia reflexes. The lookahead beat rail + `StaffNotationView` already provide cleaner forward visibility. |

---

## 4. Suggested Verification Plan
- **Unit tests (`swift test`):**
  - `PracticeEngineTests`: Combined `loopEnabled + speedLadderEnabled` (clean pass bumps +5 BPM and loops; failed pass holds BPM and loops; cap at `targetBpm`); Warmup mode inside A–B loop.
  - `DrillGeneratorTests`: `DrillSequence.transposed(...)` preserves `leftHandNotes`/`rightHandNotes` parity, respells `SpelledPitch` correctly for flat/sharp keys, and keeps all MIDI notes within `36...84` (C2–C6).
  - `Flashcard` tests: Non-repeating random ordering, Cycle of Fourths ordering, and inversion/octave validation rules.
- **Build check:** `./scripts/bundle_app.sh`
