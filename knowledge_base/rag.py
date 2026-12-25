"""RAG: пошук правил у базі знань і генерація поради мовною моделлю."""
import json
import os
import re
import urllib.request
from pathlib import Path

from sklearn.feature_extraction.text import TfidfVectorizer

LLM_URL = os.getenv("LLM_URL", "http://localhost:12434/engines/v1")
LLM_MODEL = os.getenv("LLM_MODEL", "ai/gemma3:4B-Q4_K_M")
PROMPT = (
    "Ти помічник медіабаєра. Дай відповідь українською, одне або два короткі речення. "
    "Бери тільки цифри з фактів і текст правил. Не пояснюй терміни, не додавай нових причин, термінів і порад. "
    "Правила стоять від найближчого до найдальшого, спирайся на перше. Після речення став номер правила, з якого воно взяте. "
    "Зразок: Клік коштує 1.20, це вдвічі дорожче за інші адсети кампанії, тому пауза [R4]."
)


def load_rules():
    text = (Path(__file__).parent / "rules.md").read_text(encoding="utf8")
    return [{"id": i, "title": t.strip(), "text": " ".join(b.split())}
            for i, t, b in re.findall(r"## (R\d+)\. (.+)\n([^#]+)", text)]


class Rag:
    def __init__(self):
        self.rules = load_rules()
        self.vec = TfidfVectorizer(analyzer="char_wb", ngram_range=(3, 5), sublinear_tf=True)
        self.index = self.vec.fit_transform(r["title"] + ". " + r["title"] + ". " + r["text"] for r in self.rules)

    def search(self, query, k=3):
        sim = (self.index @ self.vec.transform([query]).T).toarray().ravel()
        return [{**self.rules[i], "score": round(float(sim[i]), 3)} for i in sim.argsort()[::-1][:k]]

    def generate(self, facts, rules):
        """Повертає (текст, чи відповіла модель). Без моделі показуємо самі правила."""
        context = "\n".join(f"[{r['id']}] {r['title']}. {r['text']}" for r in rules)
        body = {"model": LLM_MODEL, "temperature": 0, "max_tokens": 200,
                "messages": [{"role": "user", "content": f"{PROMPT}\n\nПравила:\n{context}\n\n{facts}"}]}
        req = urllib.request.Request(LLM_URL + "/chat/completions", json.dumps(body).encode(),
                                     {"Content-Type": "application/json"})
        try:
            with urllib.request.urlopen(req, timeout=120) as r:
                return json.load(r)["choices"][0]["message"]["content"].strip(), True
        except OSError:
            return " ".join(f"{r['text']} [{r['id']}]" for r in rules[:1]), False
