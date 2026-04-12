import pathlib
p=pathlib.Path(r'C:\Users\Hasan Amin\Desktop\Disease Prediction Using XAI\health_ai_app\pubspec.yaml')
for i,l in enumerate(p.read_text().splitlines(),1):
    print(i,repr(l))
