import re, pathlib
p = pathlib.Path('android/app/src/main/AndroidManifest.xml')
s = p.read_text()
perms = ''.join(f'<uses-permission android:name="android.permission.{n}"/>\n' for n in
    ['WAKE_LOCK', 'FOREGROUND_SERVICE', 'FOREGROUND_SERVICE_MEDIA_PLAYBACK'])
s = s.replace('<application', perms + '<application', 1)
s = s.replace('android:name=".MainActivity"', 'android:name="com.ryanheise.audioservice.AudioServiceActivity"')
s = s.replace('android:label="shom_music"', 'android:label="SHOM MUSIC"')
s = s.replace('</application>', '''<service android:name="com.ryanheise.audioservice.AudioService"
  android:foregroundServiceType="mediaPlayback" android:exported="true">
  <intent-filter><action android:name="android.media.browse.MediaBrowserService"/></intent-filter>
</service>
<receiver android:name="com.ryanheise.audioservice.MediaButtonReceiver" android:exported="true">
  <intent-filter><action android:name="android.intent.action.MEDIA_BUTTON"/></intent-filter>
</receiver>
</application>''')
p.write_text(s)
