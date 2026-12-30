#!/bin/bash
# ecoute.sh <iPhone id> : Al-Kawthar has just been listened to, its questions wait. Before opening the app.
# Needs one surah really listened to before, so that the row exists.
app=com.saliouseck.wolofquran
xcrun simctl terminate "$1" $app 2>/dev/null; sleep 1
sqlite3 "$(xcrun simctl get_app_container "$1" $app data)/Documents/quran_downloads.db" "
delete from quiz_sessions where ref in (select id from quiz_listening_passages);
update quiz_listening_passages set id='ecoute:imamsarr:108:1:'||created_at, surah=108, start_ayah=1, end_ayah=3, next_ayah=null,
  status='pending', completed_at=null, question_ids_json='[\"s108-v1-A\",\"s108-v2-A\"]';"
