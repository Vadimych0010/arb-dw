"""Рішення по адсету: спершу пороги баєра, потім прогноз ціни FTD. Пояснення дає RAG."""
UV_MAX, REG_MAX = 15, 30


def decide(row, price):
    """Повертає (рішення, причина, запит до бази знань)."""
    if row["regs"] == 0:
        return "Пауза", "без рег", "без рег, реєстрацій за 3 дні немає"
    over = row["uv_cost"] > UV_MAX or row["reg_cost"] > REG_MAX
    if over and row["ftd"] > 0 and row["spend"] / row["ftd"] <= row["cpa_rate"]:
        return "Ще день", "пороги перейдено, але FTD у межах ставки", "унік чи рега дорогі, вищі за поріг, але FTD уже є і його ціна вкладається у ставку офера"
    if row["uv_cost"] > UV_MAX:
        return "Пауза", "дорогий унік", "дорогий унік, ціна уніка вища за 15"
    if row["reg_cost"] > REG_MAX:
        return "Пауза", "дорога рега", "дорога рега, ціна реги вища за 30"
    if price <= row["cpa_rate"]:
        return "Лишити", "прогноз ціни FTD у межах ставки", "унік і рега в нормі, прогноз ціни FTD не вищий за ставку офера, лишаємо активним"
    return "Ще день", "прогноз ціни FTD вищий за ставку", "унік і рега в нормі, прогноз ціни FTD вищий за ставку офера, ще один день"


def facts(row, price, verdict, reason):
    if row["regs"] == 0:
        numbers = f"спенд за 3 дні {row['spend']:.2f}, уніків {int(row['uv'])}, реєстрацій немає"
    elif verdict == "Пауза":
        numbers = f"ціна уніка {row['uv_cost']:.2f} (поріг {UV_MAX}), ціна реги {row['reg_cost']:.2f} (поріг {REG_MAX})"
    elif reason.startswith("пороги перейдено"):
        numbers = (f"ціна уніка {row['uv_cost']:.2f} (поріг {UV_MAX}), ціна реги {row['reg_cost']:.2f} (поріг {REG_MAX}), "
                   f"ціна FTD зараз {row['spend'] / row['ftd']:.0f} (ставка офера {row['cpa_rate']:.0f})")
    else:
        numbers = (f"прогноз ціни FTD {price:.0f} (ставка офера {row['cpa_rate']:.0f}), "
                   f"ціна уніка {row['uv_cost']:.2f} (поріг {UV_MAX}), ціна реги {row['reg_cost']:.2f} (поріг {REG_MAX})")
    return f"Факти про адсет: {numbers}.\nРішення вже прийняте: {verdict} ({reason}). Поясни його цифрами з фактів."
