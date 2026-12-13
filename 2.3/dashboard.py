"""Локальна навчальна панель ІАЗ. Запуск через python -m streamlit run."""
from pathlib import Path
import re
import sqlite3

import pandas as pd
import streamlit as st
from app import search

st.set_page_config(page_title="ІАЗ · Кіберінциденти", layout="wide")
st.set_option("client.toolbarMode", "minimal")
st.markdown("""
<style>
[data-testid="stHeader"] {display:none}
[data-testid="stAppViewContainer"],.stApp {background:#f2f7fc;color:#102f4c}
.block-container {max-width:1220px;padding:1.2rem 2rem 3rem}
.hero {background:linear-gradient(112deg,#092950,#11548c 65%,#00796e);
 padding:21px 28px;border-radius:18px;color:white;margin-bottom:2px}
.hero small {letter-spacing:2px;font-weight:700;color:#ace9eb;font-size:12px}
.hero h1 {font-size:clamp(23px,3vw,34px);padding:6px 0;color:white;letter-spacing:-.6px}
.hero div {font-size:15px;color:#e4f6ff;line-height:1.5}
[data-testid="stMetric"] {background:white;border:1px solid #dbe7f0;
 border-top:4px solid #238be6;border-radius:13px;padding:12px 20px}
[data-testid="stColumn"]:nth-child(2) [data-testid="stMetric"] {border-top-color:#e39732}
[data-testid="stColumn"]:nth-child(3) [data-testid="stMetric"] {border-top-color:#12a18a}
[data-testid="stMetricValue"] {font-weight:750;color:#103e69}
[data-testid="stMetricLabel"] p,[data-testid="stWidgetLabel"] p {color:#244465;font-weight:600}
[data-testid="stVerticalBlockBorderWrapper"] {border-radius:14px}
.stButton button {background:#1167ac;color:white;border:0;border-radius:9px}
.stButton button:hover {background:#095087;color:white}
h3 {color:#103e69!important;font-size:20px!important;padding-top:.4rem!important}
@media(max-width:650px){.block-container{padding:1rem}.hero{padding:16px}}
</style>""", unsafe_allow_html=True)


def banner(number, title, note):
    st.markdown(f'<section class="hero"><small>ІАЗ &nbsp; / &nbsp; ПРАКТИЧНА {number}</small>'
                f'<h1>{title}</h1><div>{note}</div></section>', unsafe_allow_html=True)


def protocol():
    banner("2.5", "Перевірка PostgreSQL",
           "Збережений протокол навчального запуску. Перегляд не змінює базу даних.")
    path = Path(__file__).resolve().parents[1] / "2.5" / "results.txt"
    if not path.is_file():
        st.info("Для перегляду протоколу потрібна сусідня папка 2.5 з файлом results.txt.")
        return
    log = path.read_text(encoding="utf-8-sig")
    hashes = dict(re.findall(r"^(docs_admin_\w+) ([a-f0-9]{64})\s*$", log, re.M))
    tests = [("restore", "Архів", "Відновлення з копії у форматі PostgreSQL."),
             ("plain", "SQL-файл", "Відтворення таблиць і записів за SQL-командами."),
             ("migrated", "Міграція", "Перенесення до іншої бази з повторним призначенням прав.")]
    for col, (suffix, title, detail) in zip(st.columns(3), tests):
        name = "docs_admin_" + suffix
        ok = (name in hashes and hashes[name] == hashes.get("docs_admin_lab")
              and "PASS " + name in log.splitlines())
        col.metric(title, "Пройдено" if ok else "Не підтверджено")
        col.write(detail)
    st.subheader("Хто що може робити")
    st.dataframe(pd.DataFrame([
        ("Аналітик", "Читати всі таблиці", "Створювати таблиці, змінювати записи"),
        ("Оператор", "Читати, додавати й змінювати документи", "Видаляти документи, змінювати підрозділи"),
        ("Аудитор", "Читати документи та їх типи", "Читати мітки, змінювати документи")],
        columns=["Роль", "Дозволено", "Заборонено"]), hide_index=True, width="stretch")
    st.info("Кожну копію порівнюємо з оригіналом за SHA-256 рядків п’яти таблиць. Права доступу перевіряємо окремо.")
    login_path = path.with_name("login_results.txt")
    if login_path.is_file():
        checks = login_path.read_text(encoding="utf-8-sig")
        entries = set(checks.splitlines())
        verified = sum(
            f"PASS LOGIN docs_admin_{db} lab25_{role} ALLOW OK DENY 42501" in entries
            for db in ("lab", "restore", "plain", "migrated")
            for role in ("analyst", "operator", "auditor")
        )
        with st.expander(f"Вхід і права доступу · підтверджено {verified} із 12 перевірок"):
            st.write("Три користувачі входять у кожну з чотирьох баз. Код 42501 означає, що сервер відхилив заборонену дію.")
            st.code(checks, language="text", height=285)
    with st.expander("Переглянути контрольні суми та протокол"):
        st.code(log, language="text", height=330)


def reset():
    st.session_state.query = ""
    st.session_state.level = "Усі"
    st.session_state.region = "Усі регіони"


def incidents():
    banner("2.3", "Облік кіберінцидентів",
           "Введіть «Фішинг» і натисніть Enter або виберіть статус «Потребують перевірки». Дані навчальні.")
    try:
        data = pd.DataFrame(search(), columns=["№", "Подія", "Підрозділ", "Регіон", "Ризик", "Статус"])
    except sqlite3.Error as exc:
        st.error(f"Не вдалося прочитати database.db. {exc}")
        return
    a, b, c, d = st.columns([3, 2.5, 2, 1.5], vertical_alignment="bottom")
    query = a.text_input("Пошук", placeholder="Подія, група або регіон", key="query").strip()
    level = b.selectbox("Статус", ["Усі", "Потребують перевірки", "У межах порога"], key="level")
    region = c.selectbox("Регіон", ["Усі регіони", *sorted(data["Регіон"].unique())], key="region")
    d.button("Скинути", on_click=reset, width="stretch")
    rows = data
    if query and not data.empty:
        mask = data[["Подія", "Підрозділ", "Регіон"]].agg(" ".join, axis=1).str.casefold()
        rows = data[mask.str.contains(query.casefold(), regex=False)]
    if level != "Усі":
        rows = rows[rows["Статус"] == ("WARNING" if level == "Потребують перевірки" else "OK")]
    if region != "Усі регіони":
        rows = rows[rows["Регіон"] == region]
    n = int((rows["Статус"] == "WARNING").sum())
    m = st.columns(3)
    m[0].metric("Знайдено подій", f"{len(rows)} із {len(data)}")
    m[1].metric("Потребують перевірки", n)
    m[2].metric("У межах порога", len(rows) - n)
    if rows.empty:
        st.info("Збігів немає. Змініть умови або натисніть «Скинути», щоб повернути всі події.")
        return
    top = rows.iloc[0]  # search() orders by descending risk, then event ID.
    st.markdown(f"**Найвищий ризик у вибірці — {top['Ризик']}/100**　·　"
                f"№{top['№']}　·　{top['Подія']}　·　{top['Підрозділ']}　·　{top['Регіон']}")
    left, right = st.columns([2.1, 1])
    with left:
        st.subheader("Журнал подій")
        view = rows.copy()
        view["Статус"] = view["Статус"].map({"WARNING": "🟠 Перевірити", "OK": "🟢 У межах"})
        st.dataframe(view, hide_index=True, width="stretch", height="content",
                     column_config={"Ризик": st.column_config.ProgressColumn(
                         "Ризик", min_value=0, max_value=100, format="%d")})
    with right:
        st.subheader("Події за типом")
        counts = rows["Подія"].value_counts().rename_axis("Тип").reset_index(name="Кількість")
        for kind, count in counts.itertuples(index=False, name=None):
            st.progress(int(count) / len(rows), text=f"{kind} · {count} з {len(rows)}")
        st.caption("Понад 70 балів — перевірити. Рівно 70 ще в межах порога. Оцінки виставив аналітик.")
    st.download_button("Завантажити вибірку CSV", rows.to_csv(index=False, sep=";").encode("utf-8-sig"),
                       "incidents.csv", "text/csv")


section = st.radio("Практична робота", ["2.3 · Інциденти", "2.5 · Результати перевірки"],
                   horizontal=True, label_visibility="collapsed")
if section.startswith("2.3"):
    incidents()
else:
    protocol()
