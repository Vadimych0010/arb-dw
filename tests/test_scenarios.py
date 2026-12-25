"""Сценарії: рішення по адсету, пошук у базі знань, прогноз на даних сховища."""
import sys
from pathlib import Path

import joblib
import pytest

ROOT = Path(__file__).parent.parent
sys.path += [str(ROOT / "ml_models"), str(ROOT / "knowledge_base"), str(ROOT / "app")]
from advisor import decide, facts  # noqa: E402
from rag import Rag  # noqa: E402
from train import load, predict_price  # noqa: E402

rag = Rag()


@pytest.mark.parametrize("uv_cost, regs, reg_cost, ftd, price, verdict, rule", [
    (18.0, 4, 27.0, 0, 150, "Пауза", "R1"),
    (9.0, 2, 41.0, 0, 150, "Пауза", "R2"),
    (12.0, 0, 96.0, 0, 200, "Пауза", "R3"),
    (8.0, 7, 15.0, 1, 140, "Лишити", "R9"),
    (11.0, 5, 24.0, 0, 290, "Ще день", "R10"),
    (14.0, 4, 35.0, 1, 240, "Ще день", "R13"),
])
def test_decision(uv_cost, regs, reg_cost, ftd, price, verdict, rule):
    row = {"spend": 140, "uv_cost": uv_cost, "regs": regs, "reg_cost": reg_cost, "ftd": ftd, "cpa_rate": 220}
    got, _, query = decide(row, price)
    assert got == verdict
    assert rag.search(query)[0]["id"] == rule


@pytest.mark.parametrize("question, rule", [
    ("Чи вимикати адсет, якщо FTD ще немає?", "R8"),
    ("унік по 20, що робити?", "R1"),
    ("реєстрацій нема взагалі", "R3"),
    ("гравці мало депають", "R7"),
    ("акаунт забанили", "R11"),
    ("клік подорожчав", "R4"),
    ("FTD дорожчий за ставку", "R6"),
    ("рега коштує 40", "R2"),
    ("вчора і сьогодні все погано, а раніше йшло", "R5"),
    ("прогноз дорожчий за ставку, а унік і рега нормальні", "R10"),
    ("CTR падає вже третій день", "R12"),
    ("рега дорога, але FTD вкладається у ставку", "R13"),
])
def test_search_top3(question, rule):
    assert rule in [r["id"] for r in rag.search(question)]


def test_forecast_on_warehouse():
    df = load(min_days=3)
    price = predict_price(joblib.load(ROOT / "ml_models" / "model.joblib"), df)
    assert len(df) > 300 and (price > 0).all()


def test_forecast_worse_when_burning_out():
    row = load(min_days=3).iloc[[0]]
    model = joblib.load(ROOT / "ml_models" / "model.joblib")
    stable, burning = row.assign(ctr_change=0, uv_cost_change=0), row.assign(ctr_change=-40, uv_cost_change=50)
    assert predict_price(model, burning)[0] > predict_price(model, stable)[0]


def test_answer_without_llm(monkeypatch):
    monkeypatch.setattr("rag.LLM_URL", "http://127.0.0.1:9")
    text, by_model = rag.generate("Питання баєра: рега коштує 40", rag.search("рега коштує 40"))
    assert not by_model and "[R2]" in text


@pytest.mark.parametrize("uv, regs, ftd, price, rule, number", [
    (5, 4, 0, 150, "R1", "18.00"),
    (10, 2, 0, 150, "R2", "45.00"),
    (9, 0, 0, 200, "R3", "90"),
    (10, 6, 0, 140, "R9", "140"),
    (8, 4, 0, 290, "R10", "290"),
    (10, 2, 1, 240, "R13", "90"),
])
def test_answer_cites_rule(uv, regs, ftd, price, rule, number):
    row = {"spend": 90, "uv": uv, "uv_cost": 90 / uv, "regs": regs, "reg_cost": 90 / max(regs, 1), "ftd": ftd, "cpa_rate": 220}
    verdict, reason, query = decide(row, price)
    text, by_model = rag.generate(facts(row, price, verdict, reason), rag.search(query)[:1])
    if not by_model:
        pytest.skip("мовна модель не запущена")
    print(text)
    assert f"[{rule}]" in text and number in text


def test_answer_to_question():
    question = "Чи вимикати адсет, якщо FTD ще немає?"
    text, by_model = rag.generate(f"Питання баєра: {question}", rag.search(question))
    if not by_model:
        pytest.skip("мовна модель не запущена")
    print(text)
    assert "[R8]" in text and "не вимикаємо" in text
