# arb-dw - сховище даних арбітражної команди

Лабораторна робота 5, МРІКС. Левенець В., УІ-1-2М.

Предметна область - процес "Залучення трафіку на офери" (ЛР1-ЛР4).
Схема - зірка: два факти (fact_campaign_daily, fact_player_event) зі спільними вимірами.
СКБД - PostgreSQL 16.

## Структура

- migrations/ - DDL, міграції по версіях (V1, V2, V3)
- seed/test_data.sql - згенеровані тестові дані
- queries/ - запити під 3 звіти: звіт баєра (Q1, Q1b), звіт по чеках (Q2), звіт по оферах (Q3)
- docs/dw_star_schema.puml - схема сховища (PlantUML)
- docs/sprint_backlog.md - задачі спринту для трекера
- docs/review_checklist.md - чекліст рецензії

## Запуск

```
createdb arb_dw
psql -d arb_dw -f migrations/V1__create_dimensions.sql
psql -d arb_dw -f migrations/V2__create_facts.sql
psql -d arb_dw -f migrations/V3__indexes_views_roles.sql
psql -d arb_dw -f seed/test_data.sql
psql -d arb_dw -f queries/Q1_zvit_baiera.sql
```
