from pathlib import Path
import sqlite3, pandas as pd
ROOT=Path(__file__).resolve().parents[1]
query=(ROOT/'sql/ml_feature_query.sql').read_text()
with sqlite3.connect(ROOT/'data/raw/marketplace.db') as conn:
    df=pd.read_sql_query(query,conn)
df.to_parquet(ROOT/'data/processed/sql_engineered_order_features_rebuilt.parquet',index=False)
print(df.shape)
