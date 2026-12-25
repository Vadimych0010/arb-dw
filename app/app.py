"""Помічник баєра. Запуск: streamlit run app/app.py"""
import sys
from pathlib import Path

import joblib
import streamlit as st

ROOT = Path(__file__).parent.parent
sys.path += [str(ROOT / "ml_models"), str(ROOT / "knowledge_base"), str(ROOT / "app")]
from advisor import decide, facts  # noqa: E402
from rag import Rag  # noqa: E402
from train import load, predict_price  # noqa: E402

st.set_page_config(page_title="Помічник баєра", layout="wide")


@st.cache_data
def adsets():
    return load(min_days=3)


@st.cache_resource
def tools():
    return joblib.load(ROOT / "ml_models" / "model.joblib"), Rag()


def show_answer(text, by_model, rules):
    st.write(text)
    if not by_model:
        st.caption("Мовна модель недоступна, показано текст правила.")
    st.table([{"Правило": f"{r['id']}. {r['title']}", "Текст": r["text"], "Схожість": r["score"]} for r in rules])


df = adsets()
model, rag = tools()
st.title("Помічник баєра")
tab_adset, tab_ask = st.tabs(["Адсет", "Питання до бази знань"])

with tab_adset:
    c1, c2 = st.columns([1, 3])
    camp = c1.selectbox("Кампанія", sorted(df.campaign_id.unique(), reverse=True))
    part = df[df.campaign_id == camp]
    name = c2.selectbox("Адсет", part.adset_name)
    row = part[part.adset_name == name].iloc[0]
    price = predict_price(model, row.to_frame().T.infer_objects())[0]
    verdict, reason, query = decide(row, price)

    st.caption("Статистика за перші 3 дні. Під CTR і ціною уніка - зміна від першого дня до третього")
    cells = st.columns(6)
    cells[0].metric("Спенд", f"{row.spend:.2f}")
    cells[1].metric("CTR, %", f"{row.ctr:.2f}", f"{row.ctr_change:+.0f}%")
    cells[2].metric("Ціна уніка", f"{row.uv_cost:.2f}", f"{row.uv_cost_change:+.0f}%", delta_color="inverse")
    cells[3].metric("Реги", int(row.regs))
    cells[4].metric("Ціна реги", f"{row.reg_cost:.2f}" if row.regs else "-")
    cells[5].metric("FTD", int(row.ftd))

    a, b, c = st.columns(3)
    a.metric("Прогноз ціни FTD на дні 4-6", f"{price:.0f}")
    b.metric("Ставка офера", f"{row.cpa_rate:.0f}")
    c.metric("Порада", verdict, reason, delta_color="off", delta_arrow="off")
    if st.button("Пояснити пораду"):
        with st.spinner("Шукаю правила..."):
            rules = rag.search(query)
            show_answer(*rag.generate(facts(row, price, verdict, reason), rules[:1]), rules)

with tab_ask:
    q = st.text_input("Питання", "Чи вимикати адсет, якщо FTD ще немає?")
    if st.button("Запитати"):
        with st.spinner("Шукаю правила..."):
            rules = rag.search(q)
            show_answer(*rag.generate(f"Питання баєра: {q}", rules), rules)
