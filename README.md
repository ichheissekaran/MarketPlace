# Advanced SQL + Marketplace Delivery-risk ML

A combined database engineering and machine-learning case study built around point-in-time correct delivery-risk prediction.

## Advanced SQL demonstrated
- Normalized seven-table SQLite schema with keys, constraints, indexes and view
- CTEs, recursive date spine, window frames, `LAG`, `NTILE`, `FIRST_VALUE`
- Cohort retention, RFM, market-basket pairs and gaps-and-islands streaks
- Historical feature extraction with strict earlier-timestamp filters
- Query-plan demonstration and 18 validated output files

## Advanced ML demonstrated
- Time-based holdout rather than random split
- Logistic, random forest, histogram gradient boosting and TensorFlow MLP
- PR-AUC for imbalanced prediction, calibration, permutation importance
- Capacity-aware intervention analysis and PSI drift checks

## Result
Best model `logistic_regression`: ROC-AUC **0.770**, PR-AUC **0.715**. Foreign-key violations: **0**.
