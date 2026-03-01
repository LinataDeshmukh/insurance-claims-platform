import pandas as pd
from sqlalchemy import create_engine
from dotenv import load_dotenv
import os

# Load environment variables from .env
load_dotenv()

DB_HOST = os.getenv("DB_HOST")
DB_PORT = os.getenv("DB_PORT")
DB_USER = os.getenv("DB_USER")
DB_PASSWORD = os.getenv("DB_PASSWORD")
DB_NAME = os.getenv("DB_NAME")

def ingest_data():
    # Read CSV
    print("Reading CSV...")
    df = pd.read_csv("data/insurance_claims.csv")

    # Drop the junk column
    df = df.drop(columns=["_c39"], errors="ignore")

    # Replace ? with None (proper nulls)
    df = df.replace("?", None)

    print(f"Loaded {len(df)} rows and {len(df.columns)} columns")

    # Create MySQL connection
    engine = create_engine(
        f"mysql+pymysql://{DB_USER}:{DB_PASSWORD}@{DB_HOST}:{DB_PORT}/{DB_NAME}"
    )

    # Load into MySQL
    print("Loading into MySQL...")
    df.to_sql(
        name="raw_insurance_claims",
        con=engine,
        if_exists="replace",
        index=False
    )

    print("✅ Data successfully loaded into MySQL!")

if __name__ == "__main__":
    ingest_data()