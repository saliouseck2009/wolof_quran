# English quiz: what the reader should look at first

Written on 24/12/2026 with the translations. **English stays closed until a person has read them** (decision L3 of `PROPOSITION-TRADUCTIONS.md`). To open it afterwards: `"langues": ["fr", "en"]` in `config/regles.json`, then rebuild and publish the content.

Files: `textes/traductions/textes_en.json` (screens), `variantes/traductions/recits_en.json` (stories), `verification/traductions/sourates_en.json` (surahs), `devine/traductions/devine_en.json` (notes of « Devine la sourate »), `rappels/traductions/*_en.json` (reminders). Names and terms: `GLOSSAIRE-EN.md`.

## Choices to confirm

| Where | Choice made |
| --- | --- |
| Verses | Saheeh International, already in the app. It writes Joseph, Moses, Mary, Jesus, while the questions say Yusuf, Musa, Maryam, Isa (the French quiz does the same with Joseph and Moïse) |
| `yunus-U07` | The French explanation names Hamidullah as the translator; the English one names Saheeh International, which is on screen |
| `yunus-U07`, `maryam-M05`, `maryam-M08`, `dhoul-qarnayn-DQ02`, `youssouf-Y12`, `adam-AD01`, `salih-SH05` | Words of Saheeh kept instead of a literal translation of the French: “ill”, “vowed abstention”, “zakah”, “sheets of iron”, “judgment and knowledge”, “successive authority”, “earthquake” |
| `yunus-U01`, `yunus-U04` | “within the darknesses”, as in Saheeh; “in the darkness” would be simpler |
| `youssouf-Y21`, `Y45`, `Y47`, `luqman-L08`, `salih-SH05` | The French meaning kept where Saheeh differs: “thinks”, “famine”, “asks”, “deed”, “kill” |
| Story of Nuh | “ship” (Saheeh), not “ark” |
| `isa-IS03` | “it was made to appear so to them”; Saheeh, on the same screen, says “[another] was made to resemble him to them” |
| Notes of « Devine »: `dv-9-facile`, `dv-50-difficile`, `dv-77-facile`, `dv-78-difficile`, `dv-98-facile`, `dv-104-moyen`, `dv-105-moyen` | Words of Saheeh kept: “zakah” (« aumônes »), “cover” (« voile »), “Day of Judgment” (« Jour de la Décision »), “People of the Scripture”, “the Crusher” (« la Hutamah »), “eaten straw” (« feuilles mâchées ») |
| Notes of « Devine »: `dv-30-facile`, `dv-45-difficile`, `dv-67-moyen`, `dv-84-moyen`, `dv-104-facile` | The French meaning kept where Saheeh differs: “Romans” (Byzantines), “wisdom” (judgement), “lamps” (stars), “his meeting with his Lord” (will meet his exertion), “slander” (scorner and mocker) |
| Names of the surahs | “The table spread”, “The row”, “The criterion”, “The private rooms”, “The defrauders”, “Mankind”: the usual titles vary from one translation to another |

## Weak points of the French, found while translating

Translated as they are. To be fixed in French first, then in English:

- `ibrahim-I01-v2`: the question says *why* they worship statues; verse 21:52 and the explanation say *what* these statues are.
- `ibrahim-I04-v2`: the choices start with « Vers… », which does not fit « Qui désigne-t-il ? ».
- `luqman-L07-v1`: « ses parents » refers to nobody named.
- `sulayman-SL02-v1`: only the right choice starts with « De ».
- `dhoul-qarnayn-DQ02-v2`: asks for metals, but two choices are wood and stone.
- `musa-MS08`: the explanation does not say that the staff swallows what the magicians made.
- `zakariya-ZK02`: the explanation does not give the two reasons asked about.
- `maryam-M04-v2`: the wrong choice « une source jaillit au pied du tronc » is close to 19:24.
- `isa-IS04-v1`, `yunus-U01-v1`, `musa-et-al-khidr-KH03-v1`, `shuayb-SB02-v1`: the right choice is clearly the longest.
- `dv-60-moyen` (« Devine »): the note says « Le verset suivant », but it describes the verse on the screen, 60:9.

## Left out in English

21 questions « Quelle est sa traduction ? » (`epreuve`) whose verses read exactly the same in Saheeh: the app leaves them out in English only, otherwise two answers would be right.
