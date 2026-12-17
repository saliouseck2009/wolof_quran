# Adds QuizTextKeys constants for keys already present in textes-quiz.json.
# Usage: python3 docs/quiz/tools/add_text_keys.py "$PWD" section.key [section.key ...]
import json,re,sys
root=sys.argv[1]
texts=json.load(open(root+'/docs/quiz/textes/textes-quiz.json'))
p=root+'/lib/domain/entities/quiz/quiz_text_keys.dart'; s=open(p).read()
def camel(a,b):
    parts=(a+'_'+b).split('_'); return parts[0]+''.join(x[:1].upper()+x[1:] for x in parts[1:])
for arg in sys.argv[2:]:
    sec,key=arg.split('.',1)
    n=camel(sec,key)
    t=texts[sec][key]
    vs=sorted(set(re.findall(r'\{(\w+)\}',t)))
    decl=f"  static const {n} = QuizTextKey('{sec}', '{key}'"+(", {"+", ".join(f"'{x}'" for x in vs)+"}" if vs else "")+");"
    if f"static const {n} =" in s:
        s=re.sub(rf"  static const {n} = QuizTextKey\([^;]*\);", decl, s, flags=re.S)
        continue
    s=s.replace("abstract final class QuizTextKeys {\n","abstract final class QuizTextKeys {\n"+decl+"\n",1)
    s=s.replace("  static const List<QuizTextKey> all = [\n",f"  static const List<QuizTextKey> all = [\n    {n},\n",1)
open(p,'w').write(s)
