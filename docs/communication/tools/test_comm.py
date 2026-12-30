"""Tests of comm.py on a temporary memory: python3 docs/communication/tools/test_comm.py"""
import json
import os
import pathlib
import shutil
import subprocess
import sys
import tempfile
import unittest

HERE = pathlib.Path(__file__).resolve().parent
STATE = {"android_version": "1.4.1", "ios_version": "1.4.1", "quiz_enabled": False,
         "seasonal_theme": {"enabled": True, "start": "2027-02-08", "eid_end": "2027-03-12"}}


def item(**changes):
    return {"date": "2027-01-10", "reseaux": ["facebook"], "pilier": "comprendre",
            "sujet": "Al-Fatiha dans les prières du jour", "angle": "chiffre",
            "accroche": "Savez-vous ce que dit Al-Fatiha ?", "demande": "Répondre",
            "format": "texte", **changes}


class CommTest(unittest.TestCase):
    def setUp(self):
        self.home = pathlib.Path(tempfile.mkdtemp())
        self.addCleanup(shutil.rmtree, self.home)
        (self.home / "memoire").mkdir()
        for name in ("regles.json", "fonctionnalites.json", "evenements.json"):
            shutil.copy(HERE.parent / "memoire" / name, self.home / "memoire" / name)
        (self.home / "memoire" / "etat.json").write_text(json.dumps(STATE))

    def run_comm(self, *arguments, data=None):
        done = subprocess.run([sys.executable, str(HERE / "comm.py"), *arguments], text=True,
                              input=json.dumps(data) if data is not None else None, capture_output=True,
                              env={**os.environ, "COMM_HOME": str(self.home), "COMM_TODAY": "2027-01-05"})
        return done.returncode, done.stdout + done.stderr

    def memory(self):
        path = self.home / "memoire" / "publications.json"
        return json.loads(path.read_text()) if path.exists() else []

    def add(self, **changes):
        return self.run_comm("ajouter", "-", data=[item(**changes)])

    def test_same_hook_is_refused(self):
        self.assertEqual(self.add(id="a")[0], 0)
        code, text = self.add(id="b", date="2027-03-01", sujet="Une prière expliquée",
                              accroche="Savez-vous ce que dit Al-Fatiha, vraiment ?")
        self.assertEqual(code, 1, text)
        self.assertIn("accroche déjà utilisée", text)
        self.assertEqual(len(self.memory()), 1)

    def test_an_expected_feature_may_be_prepared_but_not_at_the_last_moment(self):
        path = self.home / "memoire" / "fonctionnalites.json"
        features = json.loads(path.read_text())
        next(feature for feature in features if feature["id"] == "lecteur")["prevue_le"] = "2027-02-01"
        path.write_text(json.dumps(features))
        late = dict(sujet="Le nouveau lecteur", accroche="Votre sourate vous suit partout", fonctions=["lecteur"])
        code, output = self.add(id="apres", date="2027-02-06", **late)
        self.assertEqual(code, 0, output)
        self.assertIn("attend", output)
        self.assertEqual(self.add(id="avant", date="2027-01-31", **late)[0], 1)
        next(feature for feature in features if feature["id"] == "lecteur")["prevue_le"] = "2027-01-01"
        path.write_text(json.dumps(features))  # announced for the 1st, still missing on the 5th
        self.assertEqual(self.add(id="demain", date="2027-01-07", **late)[0], 1)

    def test_the_programme_moves_as_one_and_some_posts_follow_an_event(self):
        for name, extra in (("lancement", {"jour": 1}), ("fin", {"jour": 35}),
                            ("veille", {"jour": 3, "evenement": ["Ramadan 1448", -1], "saison": "Ramadan 1448"})):
            self.assertEqual(self.add(id=name, heure="20:30", sujet=name, accroche=name * 3, **extra)[0], 0)
        self.assertEqual(self.run_comm("programme", "2027-02-04")[0], 1)  # a Thursday
        self.assertEqual(self.run_comm("programme", "2027-02-12")[0], 0)
        posts = {post["id"]: (post["date"], post["heure"]) for post in self.memory()}
        self.assertEqual(posts, {"lancement": ("2027-02-12", "17:30"), "fin": ("2027-03-18", "20:30"),
                                 "veille": ("2027-02-07", "20:30")})

    def test_an_idea_needs_a_date(self):
        code, output = self.add(statut="idee", date="")
        self.assertEqual(code, 1)
        self.assertIn("Date manquante", output)
        self.assertNotIn("Traceback", output)
        self.assertEqual(self.memory(), [])

    def test_a_provisional_plan_is_not_late(self):
        self.add(date="2027-01-02")
        points = self.home / "memoire" / "a-regler.json"
        points.write_text(json.dumps([{"id": "plan", "quoi": "Attend la version", "provisoire": True}]))
        self.run_comm("verifier")
        self.run_comm("modifier", self.memory()[0]["id"], "format=image")
        calendar = (self.home / "CALENDRIER.md").read_text()
        self.assertIn("PLAN PROVISOIRE.** Attend la version", calendar)
        self.assertNotIn("## En retard", calendar)
        self.run_comm("regler", "plan", "Accord")
        self.run_comm("modifier", self.memory()[0]["id"], "format=texte")
        calendar = (self.home / "CALENDRIER.md").read_text()
        self.assertNotIn("PROVISOIRE", calendar)
        self.assertIn("## En retard", calendar)

    def test_near_subject_only_warns(self):
        self.add(id="a")
        code, text = self.add(id="b", date="2027-01-20", accroche="Sept versets, deux minutes",
                              sujet="Al-Fatiha dans nos prières", angle="question")
        self.assertEqual(code, 0, text)
        self.assertIn("sujet proche", text)

    def test_refused_idea_does_not_come_back(self):
        self.add(id="a")
        self.run_comm("statut", "a", "abandonne", "--refuse", "--raison", "trop scolaire")
        code, text = self.add(id="b", date="2027-12-01")
        self.assertEqual(code, 1)
        self.assertIn("trop scolaire", text)

    def test_feature_not_released_is_refused(self):
        self.assertIn("Pas en ligne", self.add(fonctions=["quiz"])[1])
        self.assertIn("pas en ligne", self.add(accroche="Notre nouveau quiz est là")[1])
        self.assertEqual(self.memory(), [])

    def test_ramadan_look_depends_on_the_day(self):
        self.assertEqual(self.add(id="a", fonctions=["theme-ramadan"])[0], 1)
        self.assertEqual(self.add(id="b", date="2027-02-08", fonctions=["theme-ramadan"])[0], 0)

    def test_charter_words(self):
        for hook in ("La seule application en wolof", "Un hadith dit que", "Partagez si vous aimez Allah",
                     "Le Ramadan commence le 8 février"):
            self.assertEqual(self.add(accroche=hook)[0], 1, hook)

    def test_a_verse_is_quoted_word_for_word(self):
        if "Introuvable" in self.run_comm("verset", "1:2")[1]:
            self.skipTest("needs `fvm flutter pub get`")
        path = self.home / "a.md"
        for quote, expected in (("Louange à Allah, Seigneur de l'univers.", 0), ("Louange à Allah [...]", 0),
                                ("Gloire à Allah, Seigneur des mondes.", 1)):
            path.write_text(f"## 1. Un\n\n```text\n« {quote} »\n(Al-Fatiha, 1:2, traduction)\n```\n")
            (self.home / "memoire" / "publications.json").unlink(missing_ok=True)
            self.assertEqual(self.add(texte="a.md#1")[0], expected, quote)

    def test_only_the_owner_validates(self):
        self.assertEqual(self.add(statut="valide")[0], 1)

    def test_series_moves_except_what_is_published(self):
        self.run_comm("ajouter", "-", data=[
            item(id="s1", serie="s"), item(id="s2", serie="s", date="2027-01-11", accroche="Jour 2")])
        self.run_comm("statut", "s1", "publie", "--date", "2027-01-04")
        self.run_comm("decaler", "s", "7")
        self.assertEqual({one["id"]: one["date"] for one in self.memory()},
                         {"s1": "2027-01-04", "s2": "2027-01-18"})

    def test_moving_a_series_says_what_breaks(self):
        (self.home / "contenus").mkdir()
        (self.home / "contenus" / "a.md").write_text("On commence le 1er février.\n")
        (self.home / "STRATEGIE.md").write_text("Rien\n")
        self.run_comm("ajouter", "-", data=[
            item(id="s1", serie="s", date="2027-02-01"), item(id="b", campagne="s", date="2027-01-30",
                 sujet="Annonce", accroche="Bientôt, un rendez-vous", angle="merci")])
        text = self.run_comm("decaler", "s", "7")[1]
        for expected in ("passe maintenant sur Ramadan", "Liée, non décalée : b", "a.md:1"):
            self.assertIn(expected, text)

    def test_an_edit_needs_a_new_validation(self):
        self.add(id="a")
        self.run_comm("statut", "a", "valide")
        self.assertEqual(self.run_comm("modifier", "a", "accroche=Notre nouveau quiz")[0], 1)
        self.assertEqual(self.memory()[0]["statut"], "valide")
        self.assertEqual(self.run_comm("modifier", "a", "accroche=Sept versets")[0], 0)
        self.assertEqual((self.memory()[0]["accroche"], self.memory()[0]["statut"]), ("Sept versets", "propose"))

    def test_a_sourced_hadith_is_accepted(self):
        source = {"recueil": "x", "numero": "1", "degre": "x", "relu_par": "x"}
        self.assertEqual(self.add(accroche="Un hadith", hadith={"recueil": "x"})[0], 1)
        self.assertEqual(self.add(accroche="Un hadith", hadith=source)[0], 0)

    def test_one_idea_on_two_networks(self):
        self.add(id="a", groupe="g", reperes=["1"])
        text = self.add(id="b", groupe="g", reperes=["1"], reseaux=["whatsapp"], accroche="Sept versets")[1]
        self.assertNotIn("attention", text)

    def test_publication_keeps_its_real_day(self):
        self.add(id="a")
        self.run_comm("statut", "a", "publie", "--date", "2027-01-03")
        self.assertEqual((self.memory()[0]["date"], self.memory()[0]["publie_le"]), ("2027-01-03",) * 2)

    def test_results_need_a_publication(self):
        self.add(id="a")
        self.assertEqual(self.run_comm("resultats", "a", "vues=10")[0], 1)
        self.run_comm("statut", "a", "publie")
        self.assertEqual(self.run_comm("resultats", "a", "vues=10", "--lecon", "Bien")[0], 0)
        self.assertEqual(self.memory()[0]["resultats"], {"vues": 10})


if __name__ == "__main__":
    unittest.main()
