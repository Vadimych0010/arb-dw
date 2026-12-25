"""Прогноз ціни FTD адсета на дні 4-6 за статистикою і динамікою перших 3 днів."""
import json
import os
from pathlib import Path

import joblib
import numpy as np
import pandas as pd
import psycopg2
from sklearn.dummy import DummyRegressor
from sklearn.ensemble import HistGradientBoostingRegressor, RandomForestRegressor
from sklearn.linear_model import PoissonRegressor
from sklearn.metrics import mean_absolute_error, mean_poisson_deviance
from sklearn.model_selection import TimeSeriesSplit
from sklearn.pipeline import make_pipeline
from sklearn.preprocessing import StandardScaler

HERE = Path(__file__).parent
DSN = os.getenv("DW_DSN", "host=127.0.0.1 port=5440 dbname=arb_dw user=postgres")
FEATURES = ["ctr", "uv_cost", "reg_cost", "ftd", "ctr_change", "uv_cost_change"]
UV_MAX, REG_MAX = 15, 30


def load(min_days=6):
    with psycopg2.connect(DSN) as con, con.cursor() as cur:
        cur.execute((HERE / "features.sql").read_text(encoding="utf8"), {"min_days": min_days})
        df = pd.DataFrame(cur.fetchall(), columns=[c.name for c in cur.description])
    num = df.columns.difference(["adset_name", "campaign_id", "launch_date"])
    df[num] = df[num].astype(float)
    return add_metrics(df)


def add_metrics(df):
    """Метрики за 3 дні і зміна від першого дня до третього, %. Якщо уніків чи рег нема, ціна = весь спенд."""
    def cost(spend, n):
        return spend / n.clip(lower=1)

    def change(new, old):
        return (100 * (new / old - 1)).clip(-100, 200)

    df = df.copy()
    df["ctr"] = 100 * df.clicks / df.impressions
    df["uv_cost"] = cost(df.spend, df.uv)
    df["reg_cost"] = cost(df.spend, df.regs)
    df["ctr_change"] = change(df.clicks_3 / df.impressions_3, df.clicks_1 / df.impressions_1)
    df["uv_cost_change"] = change(cost(df.spend_3, df.uv_3), cost(df.spend_1, df.uv_1))
    return df


def fit(model, df):
    """Модель вчить, скільки FTD дає 1 долар спенду. Ціна FTD - обернене число."""
    pipe = make_pipeline(StandardScaler(), model)
    step = pipe.steps[-1][0]
    return pipe.fit(df[FEATURES], df.ftd_next / df.spend_next, **{f"{step}__sample_weight": df.spend_next})


def predict_price(pipe, df):
    return 1 / np.clip(pipe.predict(df[FEATURES]), 1e-4, None)


def real_price(df):
    return round(df.spend_next.sum() / max(df.ftd_next.sum(), 1), 1)


def main():
    df = load().reset_index(drop=True)
    models = {
        "Середня ціна": DummyRegressor(),
        "Регресія Пуассона": PoissonRegressor(alpha=1e-4, max_iter=500),
        "Random Forest": RandomForestRegressor(n_estimators=200, min_samples_leaf=15, random_state=42, n_jobs=-1),
        "Gradient Boosting": HistGradientBoostingRegressor(loss="poisson", max_iter=60, max_depth=2, learning_rate=0.05, random_state=42),
    }
    res, groups = {}, {}
    for name, model in models.items():
        # вчимо на минулому, перевіряємо на наступних адсетах, 5 разів
        parts = []
        for past, future in TimeSeriesSplit(5).split(df):
            part = df.iloc[future].copy()
            part["price"] = predict_price(fit(model, df.iloc[past]), part)
            parts.append(part)
        test = pd.concat(parts)
        ok = (test.regs > 0) & (test.uv_cost <= UV_MAX) & (test.reg_cost <= REG_MAX)
        paid = (test.ftd > 0) & (test.spend <= test.cpa_rate * test.ftd)  # FTD вже є і вкладається у ставку
        good = test.price <= test.cpa_rate
        forecast = test.spend_next / test.price
        res[name] = {"deviance": round(mean_poisson_deviance(test.ftd_next, forecast), 3),
                     "mae_ftd": round(mean_absolute_error(test.ftd_next, forecast), 3)}
        groups[name] = {g: {"adsets": int(m.sum()), "ftd": int(test[m].ftd_next.sum()), "ftd_price": real_price(test[m])}
                        for g, m in [("Лишити", ok & good), ("Ще день", (ok & ~good) | (~ok & paid)), ("Пауза", ~ok & ~paid), ("Усі", ok | ~ok)]}
    best = min(res, key=lambda n: res[n]["deviance"])
    joblib.dump(fit(models[best], df), HERE / "model.joblib")
    out = {"adsets": len(df), "tested": len(test), "best": best, "models": res, "decisions": groups[best]}
    if best == "Регресія Пуассона":
        out["weights"] = dict(zip(FEATURES, fit(models[best], df)[-1].coef_.round(2).tolist()))
    (HERE / "metrics.json").write_text(json.dumps(out, ensure_ascii=False, indent=2), encoding="utf8")
    print(json.dumps(out, ensure_ascii=False, indent=2))


if __name__ == "__main__":
    main()
