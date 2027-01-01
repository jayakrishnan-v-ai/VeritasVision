# VeritasVision

**A Revision-Aware Framework for Human Activity Recognition and Evidence-Grounded Video Reasoning** (MATLAB R2024a)

VeritasVision detects and tracks human activities across long videos, identifies uncertain or degraded segments (occlusion / low light), selectively repairs only the doubtful intervals, revises versioned event memory, answers grounded video questions, and revalidates previously generated claims without re-running the entire video.

![VeritasVision GUI](results/gui_screenshot.png)

---

## Quick Start

1. Open **MATLAB R2024a** and set `VeritasVision` as the current folder.
2. Run a quick non-GUI check on one video:
   ```matlab
   quick_test
   ```
3. Launch the interactive interface:
   ```matlab
   VeritasVision_GUI
   ```
   Click steps **1 to 9** in order, or click **"Run all steps"**. A good first video is `dataset/long_videos/eli_02.avi`.
4. *(Optional)* Regenerate all evaluation tables and figures, or retrain all models:
   ```matlab
   run_evaluation
   train_models
   ```

> **Dependencies:** Base **MATLAB R2024a** only — no extra toolboxes required. Pretrained models are included in `models/vv_models.mat`.

---

## Project Structure

```text
VeritasVision/
├── VeritasVision_GUI.m     # Main interactive GUI
├── quick_test.m            # Single-video smoke test (no GUI)
├── run_evaluation.m        # Reproduces all CSV tables and PNG figures
├── train_models.m          # Retrains the recognition & calibration models
├── vv_setup.m              # Path setup helper
├── README.txt              # Original plain-text notes
├── src/                    # Core pipeline modules (settings in vv_config.m)
├── tools/
│   └── make_long_videos.m  # Builds degraded long test videos from clips
├── dataset/
│   ├── clips/              # 90 real RGB clips (10 activities, 9 persons)
│   └── long_videos/        # 27 long videos + annotations.csv, questions.csv, degraded.csv
├── models/
│   └── vv_models.mat       # Pretrained models
└── results/                # Evaluation CSVs, PNG figures, results.mat, report_eli_03/
```

---

## Pipeline Modules

| # | Module | Files (`src/`) |
|---|--------|----------------|
| 1 | Video input & pre-processing | `vv_read_video.m`, `vv_detect_track.m` |
| 2 | Activity recognition | `vv_window_features.m`, `vv_train_net.m`, `vv_recognise.m` |
| 3 | Uncertainty detection | `vv_calibrate.m`, `vv_uncertainty.m` |
| 4 | Adaptive evidence repair | `vv_repair.m`, `vv_select_repair.m` |
| 5 | Versioned event memory | `vv_memory_init.m`, `vv_memory_revise.m` |
| 6 | Agentic RAG | `vv_parse_question.m`, `vv_agentic_rag.m` |
| 7 | Claim revalidation | `vv_verify_claim.m`, `vv_revalidate.m` |
| 8 | Evaluation & figures | `vv_evaluate.m`, `vv_metrics.m`, `vv_result_figures.m` |

### MATLAB Implementation Notes

| Conceptual Component | MATLAB Implementation in This Repo |
|----------------------|------------------------------------|
| YOLO + ByteTrack | Motion-based person detection and tracking (fixed camera) |
| VideoMAE (fine-tuned) | Motion shape + optical flow features, 5-network ensemble |
| SQLite + FAISS | Versioned MATLAB records + TF-IDF retrieval |
| LangGraph + LLM | Rule-based planner, retriever, and answer templates (no LLM) |
| Streamlit | MATLAB GUI (`VeritasVision_GUI.m`) |
| Breakfast / 50 Salads / NExT-GQA | Weizmann dataset + constructed long videos & 297 grounded QA pairs |

---

## Dataset & Evaluation Protocol

- **Clips:** [Weizmann *"Actions as Space-Time Shapes"*](https://www.wisdom.weizmann.ac.il/~vision/SpaceTimeActions.html) — 90 real RGB videos (180 × 144, 25 fps, 10 activities, 9 persons), converted to Motion JPEG for cross-platform MATLAB compatibility.
- **Long videos:** 27 videos constructed by `tools/make_long_videos.m`, each joining 6 clips of the same person with one **blocked view** (grey occlusion panel) and one **low light with noise** segment. Questions and ground-truth answers (`questions.csv`) are generated from `annotations.csv`.
- **Validation:** Leave-one-person-out — for each test person, 6 persons train the model and 2 persons calibrate temperature scaling, the doubt model, and repair settings. The test person is strictly held out.

### Citation

If you use this dataset, please cite:

> L. Gorelick, M. Blank, E. Shechtman, M. Irani, and R. Basri, *"Actions as Space-Time Shapes,"* IEEE Transactions on Pattern Analysis and Machine Intelligence (TPAMI), vol. 29, no. 12, pp. 2247–2253, 2007.

---

## Results (27 Long Videos, Average)

### Repair Method Comparison

| Method | Frame Accuracy (%) | Edit Score (%) | F1@IoU 0.5 (%) | Re-check Cost (% of full) |
|--------|-------------------:|---------------:|---------------:|--------------------------:|
| First pass only | 82.9 | 59.9 | 64.9 | 0.0 |
| Random intervals | 83.5 | 61.5 | 67.5 | 29.7 |
| Confidence only | 85.0 | 65.7 | 73.6 | 29.4 |
| **Proposed repair** | **85.3** | **66.5** | **73.2** | **29.5** |
| Full re-check | 86.0 | 69.1 | 76.3 | 99.6 |

![Repair comparison](results/fig1_repair_comparison.png)

### Claim Revalidation

| Claim Checking | Claims After Checking | Claims Checked | Stale Claims Left | Correct vs Ground Truth (%) |
|----------------|----------------------:|---------------:|------------------:|----------------------------:|
| No revalidation | 678 | 0 | 132 | 54.3 |
| Re-verify every claim | 641 | 678 | 0 | 62.2 |
| **Interval-aware (proposed)** | **641** | **412** *(−39%)* | **0** | **62.2** |

### Key Metrics

- **Calibration error:** `5.35%` → `3.75%` after temperature scaling
- **Doubt score AUC (wrong-frame detection):** `0.877`
- **Blocked-view frame accuracy:** `41.2%` → `59.2%` after repair
- **Low-light frame accuracy:** `67.3%` → `66.0%` after repair
- **Clean segments frame accuracy:** `88.8%` → `90.1%` after repair
- **Fully correct QA answers (297 questions):** `55.2%` → `62.6%` after repair & revalidation

Full ablation results are available in [`results/2_ablation.csv`](results/2_ablation.csv), along with additional plots (`fig2_budget_curve.png` – `fig7_degraded_parts.png`) and a sample HTML report in [`results/report_eli_03/report.html`](results/report_eli_03/report.html).

---

## Known Limitations

- Using confidence alone performs nearly as well as combining all four doubt cues.
- Low-light segments do not improve overall (`67.3%` before vs. `66.0%` after repair).
- Repair slightly reduces accuracy on a small number of videos (e.g., `daria_01`, `daria_03`).
- `skip` is the weakest activity class and is most often confused with running and waving.
- The tracking bounding box follows the moving body region, so it shrinks when only an arm moves.
- Custom test videos require a fixed camera, a single person, and activities within the 10 trained classes.
