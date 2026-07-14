# Model card — Marketplace Delivery Risk

## Objective
Predict late delivery at order creation so operations teams can prioritise intervention capacity.

## SQL feature engineering
Historical customer and seller features use only records with timestamps earlier than the scored order. This avoids target leakage. The database includes normalized entities, constraints, indexes, a KPI view, recursive CTEs, cohort queries, window frames, gaps-and-islands analysis and query plans.

## Validation
The newest 22% of orders form a strict time holdout. Best scikit-learn model: `logistic_regression` with ROC-AUC **0.770** and PR-AUC **0.715**.

## Decision layer
`operations_capacity_curve.csv` translates model ranking into the percentage of late orders captured at fixed review capacities.

## TensorFlow
A regularized MLP is trained on the SQL-engineered feature matrix. Executed metrics are in `tensorflow_metrics.json`.

## Limitations
Synthetic operations data cannot represent all geography, seller, and logistics failure modes. Real deployment requires point-in-time feature stores, service-level monitoring, retraining triggers and intervention-effect measurement.
