import pandas as pd
import matplotlib.pyplot as plt
import seaborn as sns
from sqlalchemy import create_engine
from dotenv import load_dotenv
from sklearn.model_selection import train_test_split
from sklearn.ensemble import RandomForestClassifier
from sklearn.metrics import (
    classification_report,
    confusion_matrix,
    roc_auc_score
)
from sklearn.preprocessing import LabelEncoder
import joblib
import os

load_dotenv()

DB_HOST     = os.getenv("DB_HOST")
DB_PORT     = os.getenv("DB_PORT")
DB_USER     = os.getenv("DB_USER")
DB_PASSWORD = os.getenv("DB_PASSWORD")
DB_NAME     = os.getenv("DB_NAME")

def load_data():
    engine = create_engine(
        f"mysql+pymysql://{DB_USER}:{DB_PASSWORD}@{DB_HOST}:{DB_PORT}/{DB_NAME}"
    )
    query = """
        SELECT
            f.total_claim_amount,
            f.injury_claim,
            f.property_claim,
            f.vehicle_claim,
            f.bodily_injuries,
            f.witnesses,
            f.claim_to_premium_ratio,
            f.injury_claim_pct,
            f.vehicle_claim_pct,
            f.fraud_reported,
            i.incident_type,
            i.incident_severity,
            i.authorities_contacted,
            i.time_of_day,
            i.number_of_vehicles_involved,
            ins.insured_education_level,
            ins.insured_occupation,
            ins.insured_hobbies,
            v.vehicle_age_group,
            p.policy_deductable,
            p.policy_csl
        FROM fact_claims f
        LEFT JOIN dim_incident  i   ON f.incident_id  = i.incident_id
        LEFT JOIN dim_insured   ins ON f.insured_id   = ins.insured_id
        LEFT JOIN dim_vehicle   v   ON f.vehicle_id   = v.vehicle_id
        LEFT JOIN dim_policy    p   ON f.policy_id    = p.policy_id
    """
    df = pd.read_sql(query, engine)
    print(f"✅ Loaded {len(df)} rows from MySQL")
    return df

def preprocess(df):
    # Encode categorical columns
    cat_cols = [
        'incident_type', 'incident_severity', 'authorities_contacted',
        'time_of_day', 'insured_education_level', 'insured_occupation',
        'insured_hobbies', 'vehicle_age_group', 'policy_csl'
    ]
    le = LabelEncoder()
    for col in cat_cols:
        df[col] = df[col].fillna('Unknown')
        df[col] = le.fit_transform(df[col].astype(str))

    # Fill remaining nulls
    df = df.fillna(0)

    X = df.drop(columns=['fraud_reported'])
    y = df['fraud_reported']
    return X, y

def train_model(X, y):
    X_train, X_test, y_train, y_test = train_test_split(
        X, y, test_size=0.2, random_state=42, stratify=y
    )

    model = RandomForestClassifier(
        n_estimators=100,
        max_depth=10,
        random_state=42,
        class_weight='balanced'
    )
    model.fit(X_train, y_train)

    # Evaluate
    y_pred = model.predict(X_test)
    y_prob = model.predict_proba(X_test)[:, 1]

    print("\n📊 Classification Report:")
    print(classification_report(y_test, y_pred))
    print(f"🎯 ROC AUC Score: {roc_auc_score(y_test, y_prob):.4f}")

    return model, X_test, y_test, y_pred

def save_artifacts(model, X, y_test, y_pred):
    os.makedirs("ml/artifacts", exist_ok=True)

    # Save model
    joblib.dump(model, "ml/artifacts/fraud_model.pkl")
    print("💾 Model saved to ml/artifacts/fraud_model.pkl")

    # Feature importance plot
    feat_imp = pd.Series(
        model.feature_importances_,
        index=X.columns
    ).sort_values(ascending=False).head(10)

    plt.figure(figsize=(10, 6))
    sns.barplot(x=feat_imp.values, y=feat_imp.index)
    plt.title("Top 10 Feature Importances - Fraud Detection")
    plt.tight_layout()
    plt.savefig("ml/artifacts/feature_importance.png")
    print("📈 Feature importance plot saved!")

    # Confusion matrix
    cm = confusion_matrix(y_test, y_pred)
    plt.figure(figsize=(6, 5))
    sns.heatmap(cm, annot=True, fmt='d', cmap='Blues',
                xticklabels=['Not Fraud', 'Fraud'],
                yticklabels=['Not Fraud', 'Fraud'])
    plt.title("Confusion Matrix - Fraud Detection")
    plt.tight_layout()
    plt.savefig("ml/artifacts/confusion_matrix.png")
    print("📊 Confusion matrix saved!")

if __name__ == "__main__":
    print("🚀 Starting Fraud Detection Model Training...")
    df       = load_data()
    X, y     = preprocess(df)
    model, X_test, y_test, y_pred = train_model(X, y)
    save_artifacts(model, X, y_test, y_pred)
    print("\n✅ All done!")