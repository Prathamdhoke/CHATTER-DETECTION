# Machine Tool Chatter Detection Pipeline

A MATLAB-based signal processing pipeline for detecting **machining chatter** (regenerative vibration instability) from three-axis cutting force data. The system combines FFT-based spectral analysis, spectrogram power thresholding, and sliding-window time-interval scanning into a hybrid dual-flag detection framework, and produces both a consolidated results table and per-file diagnostic plots.

---

## Overview

Chatter is a self-excited vibration phenomenon in machining that degrades surface finish, accelerates tool wear, and can damage equipment. This project analyzes cutting force signals (`Fx`, `Fy`, `Fz`) recorded across a range of **depth of cut (DOC)** and **spindle speed** combinations, and automatically classifies each test as **stable** or **chatter-affected** using two independent, complementary detection methods:

1. **FFT-based detection** — flags high-frequency spectral energy concentration and sharp spectral peaks characteristic of chatter.
2. **Spectrogram-based detection** — flags sustained high-power time-frequency content indicative of unstable cutting.

A third module performs **sliding-window scanning** to localize *when* chatter begins and ends within a single test, rather than only classifying the file as a whole.

---

## Key Features

- **Batch processing** of an entire dataset folder with automatic parameter extraction from filenames
- **Dual-flag hybrid decision logic** (FFT flag + Spectrogram flag) for robust, cross-validated classification
- **Time-localized chatter detection** via a 0.5 s sliding window with 0.1 s step size, reporting exact chatter onset/offset intervals
- **Automated visualization** — time-domain, frequency-domain, and spectrogram plots generated and saved for every file, with chatter intervals highlighted
- **Modular architecture** — signal processing, feature extraction, and plotting are separated into reusable functions
- **Structured CSV output** for downstream statistical analysis (e.g., in Excel, Python, or MATLAB)
- **Interactive single-file mode** for deep-dive analysis of one test case at a time

---

## Repository Structure

```
├── main_chatter_pipeline.m         % Batch pipeline: processes all files, builds results table
├── individual_chatter_analyzer.m   % Interactive single-file analysis with full visualization
├── process_vibration_data.m        % Core signal loading + FFT computation (shared module)
├── save_analysis_plots.m           % Generates and saves 3-panel diagnostic plots per file
├── Dataset/                        % Input CSV files (time, Fx, Fy, Fz)
├── Plots/                          % Auto-generated output plots (created on first run)
└── chatter_results.csv             % Final consolidated results table
```

---

## Methodology

### 1. Data Ingestion & Preprocessing (`process_vibration_data.m`)
- Reads time-series force data (`t`, `Fx`, `Fy`, `Fz`) from each CSV file
- Computes the **resultant cutting force**: `F = sqrt(Fx² + Fy² + Fz²)`
- Removes DC offset/trend via `detrend`
- Derives the sampling frequency `fs` from the mean time step
- Computes single-sided FFT magnitude spectrum

### 2. Global Feature Extraction & Dual-Flag Classification
For each file, two independent features are computed from the FFT spectrum:

| Feature | Definition | Chatter Threshold |
|---|---|---|
| **Energy Ratio** | Fraction of spectral energy above 30% of max frequency | `> 0.50` |
| **Peak Ratio** | Max FFT magnitude ÷ mean FFT magnitude | `> 35` |

A file is flagged **`Chatter_FFT = 1`** only if *both* conditions are satisfied.

In parallel, a spectrogram (`256`-sample window, `250`-sample overlap) is computed, and the file is flagged **`Chatter_Spec = 1`** if the maximum power exceeds **−25 dB**.

### 3. Local Chatter Interval Detection (`individual_chatter_analyzer.m`)
A sliding window (0.5 s length, 0.1 s step) scans the signal, computing local energy ratio and peak ratio at each step. Consecutive windows exceeding relaxed local thresholds (`energy ratio > 0.45`, `peak ratio > 25`) are merged into continuous **chatter time intervals**, which are reported in seconds and overlaid on the time-domain plot.

### 4. Visualization (`save_analysis_plots.m`)
For every processed file, a 3-panel figure is generated and saved as PNG:
1. Time-domain force signal
2. FFT magnitude spectrum
3. Time-frequency spectrogram

### 5. Metadata Extraction
Test parameters are parsed automatically from filenames using the pattern `(\d+)mm(\d+)` (e.g., `4mm325.csv` → `DOC = 4 mm`, `Speed = 325 RPM`), removing the need for manual data entry.

---

## Input Data Format

Each CSV in `Dataset/` should contain 4 columns with no header assumptions beyond column order:

| Column | Description |
|---|---|
| 1 | Time (s) |
| 2 | Force in X (Fx) |
| 3 | Force in Y (Fy) |
| 4 | Force in Z (Fz) |

Filenames must follow the convention `<DOC>mm<Speed>...csv` (e.g., `5mm550_test1.csv`) so that depth of cut and spindle speed can be extracted automatically.

---

## Output

### `chatter_results.csv`
A consolidated table with one row per test file:

| Column | Description |
|---|---|
| `DOC_mm` | Depth of cut (mm) |
| `Speed_RPM` | Spindle speed (RPM) |
| `RMS` | RMS of the resultant force signal |
| `EnergyRatio` | High-frequency spectral energy fraction |
| `PeakRatio` | Spectral peak-to-mean ratio |
| `Chatter_FFT` | FFT-based chatter flag (0/1) |
| `Chatter_Spec` | Spectrogram-based chatter flag (0/1) |

**Sample results:**

| DOC (mm) | Speed (RPM) | RMS | Energy Ratio | Peak Ratio | FFT Flag | Spec Flag |
|---|---|---|---|---|---|---|
| 4 | 325 | 1.438 | 0.625 | 128.4 | 1 | 1 |
| 4 | 550 | 0.085 | 0.606 | 5.8 | 0 | 0 |
| 5 | 715 | 0.886 | 0.749 | 41.9 | 1 | 1 |
| 6 | 325 | 1.701 | 0.647 | 172.2 | 1 | 1 |

### `Plots/`
One `<filename>_summary.png` per input file, containing the time-domain, FFT, and spectrogram views.

---

## How to Run

**Prerequisites:** MATLAB with the Signal Processing Toolbox (required for `spectrogram`).

**Batch mode (recommended) — process the full dataset:**
```matlab
main_chatter_pipeline
```
This scans `Dataset/`, processes every valid file, saves plots to `Plots/`, and writes `chatter_results.csv`.

**Single-file interactive mode — deep dive on one test:**
```matlab
individual_chatter_analyzer
```
This lists all files in `Dataset/`, prompts for a file number, and displays a full report including detected chatter intervals and an on-screen 3-panel plot.

---

## Detection Logic Summary

```
FINAL DECISION = Chatter_FFT  OR  Chatter_Spec   (hybrid, either flag triggers a chatter call)
```

Using an **OR** condition between the two independent flags favors sensitivity (catching more true chatter events) at the cost of some false positives — an appropriate trade-off for early-warning chatter detection in a machining context.

---

## Possible Extensions

- Replace fixed empirical thresholds with a trained classifier (e.g., SVM, logistic regression) using the extracted features
- Add stability-lobe diagram correlation to validate detections against theoretical chatter frequencies
- Real-time streaming implementation for in-process chatter monitoring
- Sensor fusion with acoustic emission or spindle current data

---

## Author

*Add your name, course/institution (e.g., ME623), and date here.*

## License

*Add a license (e.g., MIT) if this project will be shared publicly.*