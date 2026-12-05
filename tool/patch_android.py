# يعدّل مجلد android الذي يولّده "flutter create" في GitHub Actions:
# اسم التطبيق، صلاحيات Health Connect والإشعارات، النشاط FlutterFragmentActivity،
# minSdk 26، و desugaring. (التوقيع الثابت: مفتاح التصحيح العام في android-signing يُنسخ قبل البناء.)
import os, re, sys

root = sys.argv[1] if len(sys.argv) > 1 else '.'
man_p = os.path.join(root, 'android/app/src/main/AndroidManifest.xml')
gr_p = os.path.join(root, 'android/app/build.gradle.kts')

m = open(man_p, encoding='utf-8').read()
m = m.replace('android:label="gym_app"', 'android:label="تمريني"')
perms = '''
    <uses-permission android:name="android.permission.health.READ_STEPS"/>
    <uses-permission android:name="android.permission.ACTIVITY_RECOGNITION"/>
    <uses-permission android:name="android.permission.POST_NOTIFICATIONS"/>
    <uses-permission android:name="android.permission.RECEIVE_BOOT_COMPLETED"/>
    <uses-permission android:name="android.permission.VIBRATE"/>
    <application'''
if 'READ_STEPS' not in m:
    m = m.replace('\n    <application', perms, 1)
# فلتر نية لشاشة صلاحيات Health Connect
if 'ACTION_SHOW_PERMISSIONS_RATIONALE' not in m:
    m = m.replace('''            <intent-filter>
                <action android:name="android.intent.action.MAIN"/>''', '''            <intent-filter>
                <action android:name="androidx.health.ACTION_SHOW_PERMISSIONS_RATIONALE" />
            </intent-filter>
            <intent-filter>
                <action android:name="android.intent.action.MAIN"/>''', 1)
    alias = '''        <activity-alias
            android:name="ViewPermissionUsageActivity"
            android:exported="true"
            android:targetActivity=".MainActivity"
            android:permission="android.permission.START_VIEW_PERMISSION_USAGE">
            <intent-filter>
                <action android:name="android.intent.action.VIEW_PERMISSION_USAGE" />
                <category android:name="android.intent.category.HEALTH_PERMISSIONS" />
            </intent-filter>
        </activity-alias>
        <receiver android:exported="false" android:name="com.dexterous.flutterlocalnotifications.ScheduledNotificationReceiver" />
        <receiver android:exported="false" android:name="com.dexterous.flutterlocalnotifications.ScheduledNotificationBootReceiver">
            <intent-filter>
                <action android:name="android.intent.action.BOOT_COMPLETED"/>
                <action android:name="android.intent.action.MY_PACKAGE_REPLACED"/>
                <action android:name="android.intent.action.QUICKBOOT_POWERON" />
                <action android:name="com.htc.intent.action.QUICKBOOT_POWERON"/>
            </intent-filter>
        </receiver>
        <!-- Don't delete the meta-data below.'''
    m = m.replace('        <!-- Don\'t delete the meta-data below.', alias, 1)
    m = m.replace('''    <queries>''', '''    <queries>
        <package android:name="com.google.android.apps.healthdata" />
        <intent>
            <action android:name="androidx.health.ACTION_SHOW_PERMISSIONS_RATIONALE" />
        </intent>''', 1)
# الإنترنت: ملف AndroidManifest الرئيسي من flutter create لا يضيفها لنسخة الإصدار،
# وبدونها لا تشتغل مقاطع يوتيوب ولا تصوير الأكل ولا صور المقاطع.
if 'android.permission.INTERNET' not in m:
    m = m.replace('\n    <application', '''
    <uses-permission android:name="android.permission.INTERNET"/>
    <uses-permission android:name="android.permission.ACCESS_NETWORK_STATE"/>
    <uses-permission android:name="android.permission.ACCESS_WIFI_STATE"/>
    <application''', 1)
# الربط المحلي بين الجوال والكمبيوتر يستخدم http على الشبكة المنزلية
if 'usesCleartextTraffic' not in m:
    m = m.replace('<application', '<application android:usesCleartextTraffic="true"', 1)
open(man_p, 'w', encoding='utf-8').write(m)

# MainActivity -> FlutterFragmentActivity
for dp, _, fs in os.walk(os.path.join(root, 'android/app/src/main')):
    for f in fs:
        if f == 'MainActivity.kt':
            p = os.path.join(dp, f)
            s = open(p).read()
            s = s.replace('io.flutter.embedding.android.FlutterActivity', 'io.flutter.embedding.android.FlutterFragmentActivity')
            s = re.sub(r'MainActivity\s*:\s*FlutterActivity\(\)', 'MainActivity : FlutterFragmentActivity()', s)
            open(p, 'w').write(s)

g = open(gr_p).read()
g = g.replace('minSdk = flutter.minSdkVersion', 'minSdk = 26')
if 'isCoreLibraryDesugaringEnabled' not in g:
    g = g.replace('    compileOptions {', '    compileOptions {\n        isCoreLibraryDesugaringEnabled = true', 1)
    g += '\ndependencies {\n    coreLibraryDesugaring("com.android.tools:desugar_jdk_libs:2.1.4")\n}\n'
open(gr_p, 'w').write(g)
print('android patched')
