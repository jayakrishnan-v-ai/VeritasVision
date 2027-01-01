VERITASVISION - MATLAB R2024a PROJECT
A Revision-Aware Framework for Human Activity Recognition and
Evidence-Grounded Video Reasoning

HOW TO RUN
1. Extract the RAR file. Keep the folder structure.
2. Open MATLAB R2024a and set the VeritasVision folder as the current folder.
3. Type:  quick_test             checks everything on one video, no GUI
4. Type:  VeritasVision_GUI      opens the project window
   Click the buttons 1 to 9 in order, or click "Run all steps".
   A good first video is dataset/long_videos/eli_02.avi
5. Optional:  run_evaluation     makes all tables and graphs again
   Optional:  train_models       trains all models again
Only base MATLAB is used. No toolbox is needed. Trained models are included.

FOLDERS
VeritasVision_GUI.m     main window
src/                    all module code (vv_config.m holds every setting)
tools/                  make_long_videos.m builds the long test videos
dataset/clips/          90 real videos: 10 activities, 9 persons
dataset/long_videos/    27 long videos, annotations.csv, questions.csv, degraded.csv
models/                 trained models
results/                tables (CSV), graphs (PNG), saved report (report_eli_02)

MODULES OF THE PPT AND THEIR FILES
1 Video input and pre-processing   vv_read_video, vv_detect_track
2 Activity recognition             vv_window_features, vv_train_net, vv_recognise
3 Uncertainty detection            vv_calibrate, vv_uncertainty
4 Adaptive evidence repair         vv_repair, vv_select_repair
5 Versioned event memory           vv_memory_init, vv_memory_revise
6 Agentic RAG                      vv_parse_question, vv_agentic_rag
7 Claim revalidation               vv_verify_claim, vv_revalidate
8 Evaluation                       vv_evaluate, vv_metrics, vv_result_figures

WHERE THIS DIFFERS FROM THE TECH STACK SLIDE
The slide lists Python tools. This version is fully in MATLAB, so:
PPT                       This project
YOLO + ByteTrack          motion-based person detection and tracking (fixed camera)
VideoMAE (fine-tuned)     motion shape + optical flow features, 5-network ensemble
SQLite + FAISS            versioned MATLAB records + TF-IDF retrieval
LangGraph + LLM           rule-based planner, retriever and answer templates (no LLM)
Streamlit                 MATLAB GUI
Breakfast, 50 Salads,     Weizmann human action dataset, long videos made from it,
NExT-GQA                  and 297 questions with ground-truth answers
Update the slide, or tell the guide that this is the MATLAB version.

DATASET
Clips: Weizmann "Actions as Space-Time Shapes" (Gorelick, Blank, Shechtman, Irani,
Basri). Real RGB videos, 180 x 144, 25 fps. Cite the paper in your report:
L. Gorelick et al., IEEE TPAMI, vol. 29, no. 12, pp. 2247-2253, 2007.
The clips were converted to Motion JPEG so that MATLAB can read them on any system.
Long videos: six real clips of the same person joined together. One part of each has
a grey panel blocking the person and one part has low light with noise. The joins,
the panel and the low light were added by make_long_videos.m; they are not in the
original dataset. The joins are sudden, which makes activity changes easier to
notice than in a natural continuous video. The questions and their true answers
were generated from the annotations.

TEST METHOD
Leave-one-person-out. For each test person, six other persons train the model and two
calibrate it (temperature, doubt model, repair settings). The test person is never used.

RESULTS (27 long videos, average)
Method                Accuracy   Edit   F1@0.5   Cost (% of full re-check)
First pass only         82.9     59.9    64.9      0
Random intervals        83.5     61.5    67.5     29.7
Confidence only         85.0     65.7    73.6     29.4
Proposed repair         85.3     66.5    73.2     29.5
Full re-check           86.0     69.1    76.3     99.6

Claims: 132 stale claims without revalidation, 0 with it. Interval-aware checking
verified 412 of 678 claims (39% fewer) and gave the same result as checking all.
Fully correct answers: 55.2% before, 62.6% after repair and revalidation.
Blocked view parts: 41.2% before repair, 59.2% after.

LIMITS TO KNOW BEFORE THE REVIEW
- Using confidence alone is almost as good as using all four doubt cues.
- Low light parts do not improve overall (67.3% before, 66.0% after).
- Repair makes a few videos worse, such as daria_01 and daria_03.
- Skipping is the weakest activity; it is confused with running and waving.
- The green box follows the moving body part, so it is small when only an arm moves.
- Your own video must have a fixed camera, one person, and one of the 10 activities.
