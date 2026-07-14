from pathlib import Path
import argparse, joblib, pandas as pd
ROOT=Path(__file__).resolve().parents[1]
parser=argparse.ArgumentParser(); parser.add_argument('features_csv'); parser.add_argument('--output',default='delivery_risk_scores.csv'); args=parser.parse_args()
model=joblib.load(ROOT/'models/best_delivery_risk_pipeline.joblib'); df=pd.read_csv(args.features_csv); df['predicted_late_risk']=model.predict_proba(df)[:,1]; df.to_csv(args.output,index=False); print(args.output)
