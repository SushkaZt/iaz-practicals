import streamlit as st
import pandas as pd
from app import search

st.set_page_config(page_title="Кіберінциденти", layout="wide")
st.title("Облік кіберінцидентів")
st.caption("Навчальні дані • WARNING за ризику понад 70 зі 100")
q = st.text_input("Тип події, група або регіон")
st.button("Оновити дані")
df = pd.DataFrame(search(q), columns=["№", "Подія", "Підрозділ", "Регіон", "Ризик", "Статус"])
a, b = st.columns(2)
a.metric("Знайдено", len(df))
b.metric("Потребують перевірки", int((df["Статус"] == "WARNING").sum()))
if df.empty:
    st.info("Змініть умови пошуку.")
else:
    st.dataframe(df, hide_index=True)
    st.subheader("Кількість подій за типом")
    st.bar_chart(df["Подія"].value_counts().rename("Кількість"))
