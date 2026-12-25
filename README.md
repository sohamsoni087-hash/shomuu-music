# SHOM MUSIC (Phase 1: local player)
**Build online:** push this folder (including `.github`) to a GitHub repo, open Actions, wait for the build, then download the APK and Windows artifacts.
**Build locally:** Flutter 3.24.5, then `flutter create . --org com.shom --platforms=android,windows`, `python tool/android_setup.py`, `flutter run`.
**Test:** import songs, play, seek, skip, shuffle, repeat, favorite, restart the app, lock the phone. Long-press removes a song.
**Storage:** the library is saved with shared_preferences; audio is copied into app storage. No online API yet.
The APK is signed with a debug key: fine for your own testing, not for publishing.
