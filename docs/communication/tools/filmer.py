#!/usr/bin/env python3
"""Drive and film the slowed copy of the app (see app_de_tournage.sh), on a simulated iPhone or Android phone.

  filmer.py <phone> ecran [WORD]         texts and icons on screen, with their area
  filmer.py <phone> ouvrir [ROUTE]       open a page by its route (see app_routes.dart), or the home page
  filmer.py <phone> retour               go back one page
  filmer.py <phone> toucher LABEL|X Y    touch, to get to the right screen
  filmer.py <phone> glisser X Y X2 Y2    drag
  filmer.py <phone> ecrire TEXT          type in the focused field
  filmer.py <phone> voix oui|non         offer the reciters, or only Imam Sarr as before
  filmer.py <phone> jeux tous|publics    show every game of the quiz, or only those open to everyone
  filmer.py <phone> photo FILE           screenshot
  filmer.py <phone> prise FOLDER         film the gestures of FOLDER/montage.json

A label is a text or an icon on screen, with #2 for the second of its name; `bonne` and `fausse` are the right answer of the quiz and a wrong one.
<phone> is the identifier of a simulated iPhone, or an adb serial such as emulator-5580 (the app must then be
reachable: adb forward tcp:8786 tcp:8787). `prise` writes prise.mp4 and prise.json, with the moment of each gesture.
"""
import json
import pathlib
import signal
import subprocess
import sys
import time
import urllib.parse
import urllib.request

ADB = str(pathlib.Path.home() / "Library/Android/sdk/platform-tools/adb")
SPEED = {True: 6, False: 3}  # how much the app is slowed while filming: an Android phone records fewer images
START = {True: 0.47, False: 0.16}  # where the recording is when its start is known, in seconds
APP = "com.saliouseck.wolofquran"
port = 8787  # a simulated iPhone shares the ports of the Mac; an Android phone has its own, sent to 8786
PRESS = 0.13  # seconds the finger stays down, once played back


def ask(path, **values):
    with urllib.request.urlopen(f"http://127.0.0.1:{port}/{path}?{urllib.parse.urlencode(values)}", timeout=30) as answer:
        return json.load(answer)


def shown(word=""):
    seen = dict.fromkeys((item[0].replace("\n", " / "), *item[1:]) for item in ask("ui"))
    return [item for item in seen if word.lower() in item[0].lower()]


def find(target, wait=0):
    """The place of a label, or of [label, number] when it is there several times: exact text first."""
    label, number = target if isinstance(target, list) else (target, 1)
    if label[-2:-1] == "#":
        label, number = label[:-2], int(label[-1])
    if label in ("bonne", "fausse"):  # an answer of the quiz, whatever the question; a number counts among the halves of a duel
        right = ask("answer")
        letter = "ABCD"[right if label == "bonne" else (right + 1) % 2]
        label = f"<{letter}. " if shown(f"<{letter}. ") else letter
    until = time.time() + wait
    while True:
        found = shown(label)
        exact = [item for item in found if item[0].strip("()<>").lower() == label.lower()]
        if len(exact or found) >= number:
            return (exact or found)[number - 1]
        if time.time() > until:
            sys.exit(f"Introuvable : {label} ({number})")
        time.sleep(0.3)


def area(item, wait=0):
    """Fields of montage.json given by `cible`, for a button to touch or something to show."""
    found, more = find(item["cible"], wait), item.get("marge", 0)
    left, top, right, bottom = found[1:5] if item.get("texte_seul") else found[5:9]
    # An icon button found by its tooltip has no known shape: it is round.
    corner = found[9] or (min(right - left, bottom - top) // 2 if right - left < 1.3 * (bottom - top) else min((bottom - top) // 2, 40))
    if found[0][2:4] == ". ":  # an answer of the quiz
        corner = 46
    # The app is touched at the center; the finger of the video stays off the name or the icon of the button.
    return {"touche": [(left + right) // 2, (top + bottom) // 2],
            "x": round(left + (right - left) * (0.76 if right - left < 1.6 * (bottom - top) else 0.88)), "y": round(top + (bottom - top) * 0.72), "rayon": corner + more,
            "zone": [max(0, left - more), max(0, top - more), right + more, bottom + more]}


def touch(phone, *where):
    if len(where) == 1:
        place = area({"cible": where[0]}, wait=8)
        where = place["touche"]
    if phone.startswith("emulator"):  # a real touch, which also reaches a button inside a card
        subprocess.run([ADB, "-s", phone, "shell", "input", "tap", *(str(round(value)) for value in where)], check=True)
    else:
        ask("drag", x=where[0], y=where[1], ms=80)


def airplane(phone, on):
    """Cut the network of the Android phone for real, and show it in its status bar."""
    show = "; ".join("am broadcast -a com.android.systemui.demo -e command network -e " + extra
                     for extra in (("wifi hide", "airplane show") if on else ("airplane hide", "wifi show -e level 4 -e fully true")))
    # Shown again afterwards: the real change resets the icons.
    subprocess.run([ADB, "-s", phone, "shell", f"{show}; cmd connectivity airplane-mode {'enable' if on else 'disable'}; sleep 2; {show}"], capture_output=True)


def get_ready(phone, steps):
    """The commands of `depart`: the state of the app when the film starts."""
    for step in steps:
        command, _, rest = step.partition(" ")
        if command == "attendre":
            time.sleep(float(rest))
        elif command == "reseau":  # after a video that cut it
            airplane(phone, False)
            time.sleep(6)
        elif command == "wifi":  # `non`: the phone only has its mobile data (Android)
            off = rest == "non"
            show = "am broadcast -a com.android.systemui.demo -e command network "
            subprocess.run([ADB, "-s", phone, "shell", f"svc wifi {'disable' if off else 'enable'}; svc data enable; sleep 4; {show} -e wifi {'hide' if off else 'show -e level 4 -e fully true'};"
                            f"{show} -e mobile {'show -e datatype lte -e level 4 -e fully true' if off else 'hide'}"], capture_output=True)
        elif command == "jour":  # another day, as 2027-02-08, for what comes back the next day (Android)
            year, month, day = rest.split("-")
            subprocess.run([ADB, "-s", phone, "shell", f"settings put global auto_time 0; date {month}{day}2030{year}"], capture_output=True)
        elif command == "relancer":  # the app as when it is opened: nothing played, only the games open to everyone
            if phone.startswith("emulator"):
                subprocess.run([ADB, "-s", phone, "shell", f"am force-stop {APP}; am force-stop com.android.intentresolver; am start -W -f 0x10008000 -n {APP}/.MainActivity"], capture_output=True)
            else:
                subprocess.run(["xcrun", "simctl", "terminate", phone, APP], capture_output=True)
                subprocess.run(["xcrun", "simctl", "launch", phone, APP], capture_output=True)
            time.sleep(2)
            for _ in range(30):
                try:
                    if shown("Coran Wolof"):
                        break
                except OSError:
                    pass
                time.sleep(0.5)
            time.sleep(1.5)
        elif command == "arreter":  # the surah being played, from its small green pill or its panel
            main(phone, "ouvrir")
            time.sleep(2)
            pill = [item for item in shown("Verset ") + shown("Introduction") if item[0].startswith("<") and " sur " in item[0] or "Introduction>" in item[0]]
            if pill and not shown("(Fermer)"):
                touch(phone, pill[0][3] - 40, (pill[0][2] + pill[0][4]) / 2)
                time.sleep(2)
            if shown("(Fermer)"):
                touch(phone, "(Fermer)")
                time.sleep(1.5)
        elif command in ("jouer", "rater"):  # so many questions of a quiz, all right or all wrong
            for _ in range(int(rest)):
                for _ in range(20):
                    if shown("<A. ") or [item for item in shown("A") if item[0] == "A"]:
                        break
                    time.sleep(0.4)
                else:
                    break
                time.sleep(0.6)
                touch(phone, "bonne" if command == "jouer" else "fausse")
                for _ in range(20):
                    further = [name for name in ("Continuer", "Question suivante") if shown(name)]
                    if further:
                        time.sleep(0.8)
                        touch(phone, further[0])
                        break
                    time.sleep(0.4)
                time.sleep(1)
        elif command == "si":  # only when it is there: a first-use tip, for example
            if shown(rest):
                touch(phone, rest)
                time.sleep(2)
        else:
            main(phone, command, *(rest.split() if command == "glisser" or rest[:1].isdigit() and command == "toucher" else [rest] if rest else []))
            time.sleep(1 if command == "ecrire" else 1.3)  # a touch waits for its button


def perform(phone, gestures, usual, logged, places):
    speed = usual
    for gesture in gestures:
        # `cible` names the button: its place and its shape on this phone go into prise.json.
        place = area(gesture) if "cible" in gesture else {}
        gesture = {**place, **gesture}
        places.append(place)
        if gesture.get("vitesse", usual) != speed:
            speed = gesture.get("vitesse", usual)
            ask("speed", x=speed)
        logged.append(ask("now"))
        if "frappe" in gesture:
            text, step = gesture["frappe"], gesture.get("rythme", 0.16) * speed
            for length in range(1, len(text) + 1):
                ask("type", text=text[:length])
                time.sleep(step)
        elif "ouvre" in gesture:  # the next page, without a finger
            ask("open", page=gesture["ouvre"], above=1)
        elif "avion" in gesture:
            airplane(phone, gesture["avion"])
        else:
            x, y = gesture.get("touche", (gesture["x"], gesture["y"]))
            x2, y2 = gesture.get("glisse", (x, y))
            # Without `appui`, short enough for the app never to take it for a long press.
            held = gesture["appui"] * speed if "appui" in gesture else min(PRESS * speed, 0.38)
            ask("drag", x=x, y=y, x2=x2, y2=y2, ms=round(held * 1000))
        # `puis` is how long the app needs after this gesture, in seconds of the finished video.
        time.sleep(gesture.get("puis", 1.2) * speed)
        if phone.startswith("emulator"):
            # screenrecord may skip the last image of a movement: a change in the status bar brings it back.
            subprocess.run([ADB, "-s", phone, "shell", "; ".join(
                f"am broadcast -a com.android.systemui.demo -e command battery -e level {level} -e plugged false" for level in (97, 100))],
                capture_output=True)
            time.sleep(0.4)


def film(phone, folder):
    folder = pathlib.Path(folder)
    plan = json.loads((folder / "montage.json").read_text("utf-8"))
    gestures = plan["gestes"]
    android, target = phone.startswith("emulator"), folder / "prise.mp4"
    get_ready(phone, plan.get("depart", []))
    usual = SPEED[android]
    ask("speed", x=usual)
    if android:
        recorder = subprocess.Popen([ADB, "-s", phone, "shell", "screenrecord --bit-rate 24000000 --time-limit 170 /sdcard/prise.mp4"])
        time.sleep(0.4)
    else:
        recorder = subprocess.Popen(["xcrun", "simctl", "io", phone, "recordVideo", "--codec=h264", "--force", str(target)],
                                    stderr=subprocess.PIPE, text=True)
        said = ""
        while "started" not in said:
            line = recorder.stderr.readline()
            if not line:  # it stopped by itself
                sys.exit(f"L'enregistrement n'a pas démarré : {said.strip()}")
            said += line
    began = ask("now")
    time.sleep(2.5)
    logged = []
    places = []
    try:
        perform(phone, gestures, usual, logged, places)
        ask("speed", x=3)
        # What the video brings closer at the end is on the last screen.
        shows = [area(item) if "cible" in item else {} for item in plan.get("montre", [])]
    except BaseException:
        if android:
            subprocess.run([ADB, "-s", phone, "shell", "pkill -2 screenrecord"])
            recorder.terminate()
        else:  # closed properly, or the next recording does not start
            recorder.send_signal(signal.SIGINT)
        recorder.wait()
        raise
    if android:
        subprocess.run([ADB, "-s", phone, "shell", "pkill -2 screenrecord"])
    else:
        recorder.send_signal(signal.SIGINT)
    recorder.wait()
    time.sleep(1)
    if android:
        subprocess.run([ADB, "-s", phone, "pull", "/sdcard/prise.mp4", str(target)], check=True, capture_output=True)
    frames = subprocess.run(["ffprobe", "-v", "error", "-select_streams", "v", "-show_entries", "frame=pts_time:stream=width,height",
                             "-of", "json", str(target)], check=True, capture_output=True, text=True).stdout
    frames = json.loads(frames)
    size = [frames["streams"][0][side] for side in ("width", "height")]
    times = [float(frame["pts_time"]) for frame in frames["frames"]]
    # Gestures and images are dated by the same clock, from two different origins. The recording only has an
    # image when the screen changes: the right offset is the one for which most gestures start a movement.
    moves = [after for before, after in zip(times, times[1:]) if after - before > 0.3]
    def error(offset):
        gaps = [min((abs(at + offset - move) for move in moves), default=1) for at in logged]
        return sum(min(gap, 0.25) for gap in gaps)
    # The recording started about when it said so; while a surah plays the screen never rests, and that is all we know.
    about = START[android] - began
    offset = min((move - at for move in moves for at in logged if abs(move - at - about) < 0.6), key=error, default=about)
    seen = sum(min((abs(at + offset - move) for move in moves), default=1) < 0.12 for at in logged)
    take = {"telephone": "android" if android else "iphone", "taille": size, "montre": shows,
            "gestes": [{**place, "source": round(at + offset, 3), "vitesse": gesture.get("vitesse", usual)} for at, gesture, place in zip(logged, gestures, places)]}
    (folder / "prise.json").write_text(json.dumps(take) + "\n")
    print(f"{take['telephone']} {size[0]} x {size[1]}, {len(times)} images, {times[-1]:.1f} s, {seen} gestes sur {len(logged)} retrouvés dans l'image, départ à {offset + began:.2f} s")


def main(phone, command, *rest):
    global port
    port = 8786 if phone.startswith("emulator") else 8787
    if command == "ecran":
        for label, *area in shown(*rest):
            print(area[:4], area[4:8] if area[4:8] != area[:4] else "", area[8] or "", label[:100])
    elif command == "toucher":
        touch(phone, *(rest if len(rest) == 1 else map(float, rest)))
    elif command == "glisser":
        ask("drag", **dict(zip(("x", "y", "x2", "y2"), rest)), ms=900)
    elif command == "ouvrir":
        ask("open", page=rest[0] if rest else "")
    elif command == "retour":
        ask("back")
    elif command == "voix":  # the reciters, `oui` or `non`
        ask("voices", on=1 if rest[0] == "oui" else 0)
    elif command == "jeux":  # `tous`, or `publics`
        ask("games", all=1 if rest[0] == "tous" else 0)
    elif command == "ecrire":
        ask("type", text=rest[0])
    elif command == "photo":
        if phone.startswith("emulator"):
            pathlib.Path(rest[0]).write_bytes(subprocess.run([ADB, "-s", phone, "exec-out", "screencap", "-p"], check=True, capture_output=True).stdout)
        else:
            subprocess.run(["xcrun", "simctl", "io", phone, "screenshot", rest[0]], check=True, capture_output=True)
    elif command == "prise":
        film(phone, *rest)
    else:
        sys.exit(__doc__)


if __name__ == "__main__":
    if len(sys.argv) < 3:
        sys.exit(__doc__)
    main(*sys.argv[1:])
