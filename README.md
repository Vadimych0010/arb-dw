# arb-dw - сховище даних і помічник баєра

Лабораторні роботи 5 і 6, МРІКС. Левенець В., УІ-1-2М.

Предметна область - процес "Залучення трафіку на офери" (ЛР1-ЛР4).
Схема - зірка: два факти (fact_campaign_daily, fact_player_event) зі спільними вимірами.
СКБД - PostgreSQL 16.

## Структура

- migrations/ - DDL, міграції по версіях (V1, V2, V3)
- seed/test_data.sql - згенеровані тестові дані
- queries/ - запити під 3 звіти: звіт баєра (Q1, Q1b), звіт по чеках (Q2), звіт по оферах (Q3)
- ml_models/ - прогноз ціни FTD по адсету: features.sql (ознаки зі сховища), train.py, metrics.json, model.joblib
- knowledge_base/ - rules.md (правила баєра), rag.py (пошук правил і генерація поради)
- app/ - advisor.py (рішення по адсету), app.py (інтерфейс на Streamlit)
- tests/ - тести сценаріїв
- docs/ - схема сховища, задачі спринтів, чекліст рецензії

## Запуск сховища

```
createdb arb_dw
psql -d arb_dw -f migrations/V1__create_dimensions.sql
psql -d arb_dw -f migrations/V2__create_facts.sql
psql -d arb_dw -f migrations/V3__indexes_views_roles.sql
psql -d arb_dw -f seed/test_data.sql
psql -d arb_dw -f queries/Q1_zvit_baiera.sql
```

## Запуск помічника

Доступ до бази - змінна DW_DSN, мовна модель - LLM_URL і LLM_MODEL (будь-який сервер з OpenAI-сумісним API).
Без мовної моделі сторінка показує текст знайденого правила.

```
pip install -r requirements.txt
python ml_models/train.py
docker model pull ai/gemma3:4B-Q4_K_M
streamlit run app/app.py
pytest tests
```
