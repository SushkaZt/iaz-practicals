"""Перевірка вебпанелі на початкових навчальних даних."""
from pathlib import Path
import os

os.chdir(Path(__file__).resolve().parent)
from streamlit.testing.v1 import AppTest
a=AppTest.from_file('dashboard.py',default_timeout=30).run()
def check(v):
    assert not a.exception, a.exception
    got=[x.value for x in a.metric]
    print(got)
    assert got==v
check(['10 із 10','4','6'])
assert "94/100" in a.markdown[-1].value
a.selectbox[0].select('У межах порога').run()
check(['6 із 10','0','6'])
assert "70/100" in a.markdown[-1].value
a.button[0].click().run()
a.text_input[0].set_value('фІшинг').run()
check(['3 із 10','2','1'])
a.selectbox[0].select('Потребують перевірки').run()
check(['2 із 10','2','0'])
a.selectbox[1].select('Регіон Д').run()
check(['0 із 10','0','0'])
a.button[0].click().run()
check(['10 із 10','4','6'])
a.radio[0].set_value('2.5 · Результати перевірки').run()
check(['Пройдено']*3)
if Path('../2.5/login_results.txt').exists():
    assert "12 із 12" in a.expander[0].label
