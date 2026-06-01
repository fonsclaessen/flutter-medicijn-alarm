# Handoff & Rebuild Guide: Medicijn Alarm App

Gebruik de content in de folder [specs/001-medicijn-alarm/](specs/001-medicijn-alarm/) om deze feature opnieuw te genereren of te onderhouden.

## Project Structure
- Specificatie: [specs/001-medicijn-alarm/spec.md](specs/001-medicijn-alarm/spec.md)
- Flutter Entrypoint: [lib/main.dart](lib/main.dart)
- Model: [lib/medication_reminder.dart](lib/medication_reminder.dart)
- Storage: [lib/reminder_repository.dart](lib/reminder_repository.dart)
- Notification Service: [lib/notification_service.dart](lib/notification_service.dart)
- Android Manifest: [android/app/src/main/AndroidManifest.xml](android/app/src/main/AndroidManifest.xml)
- Gradle Config: [android/app/build.gradle.kts](android/app/build.gradle.kts)
- Tests: [test/widget_test.dart](test/widget_test.dart)

---

## Rebuild Stappen (In één keer goed)

Indien je deze app opnieuw bouwt of herstelt, volg exact deze stappen:

### 1. Dependencies Toevoegen
Voeg deze specifieke packages toe om api-mismatches te voorkomen:
```bash
fvm flutter pub add flutter_local_notifications timezone shared_preferences flutter_timezone
```

### 2. Java 8+ Desugaring Configureren (Cruciaal voor Notifications)
Omdat `flutter_local_notifications` zoned scheduling gebruikt op oudere Android SDKs, is **Java library desugaring** verplicht. 
Zonder deze instelling crasht de Android build of de app bij het plannen van een alarm.

Pas [android/app/build.gradle.kts](android/app/build.gradle.kts) aan:
1. Zet `isCoreLibraryDesugaringEnabled = true` in `compileOptions`:
   ```kotlin
   compileOptions {
       isCoreLibraryDesugaringEnabled = true
       sourceCompatibility = JavaVersion.VERSION_17
       targetCompatibility = JavaVersion.VERSION_17
   }
   ```
2. Voeg de desugar dependency toe onderaan in `dependencies`:
   ```kotlin
   dependencies {
       coreLibraryDesugaring("com.android.tools:desugar_jdk_libs:2.1.4")
   }
   ```
3. Zorg dat `multiDexEnabled = true` herkenbaar is in `defaultConfig`:
   ```kotlin
   defaultConfig {
       minSdk = flutter.minSdkVersion
       targetSdk = flutter.targetSdkVersion
       multiDexEnabled = true
   }
   ```

### 3. Android Permissions & Receivers (Achtergrond-alarm)
Voor betrouwbare achtergrond alarmen en behoud na een herstart van de telefoon moeten de juiste policies in [android/app/src/main/AndroidManifest.xml](android/app/src/main/AndroidManifest.xml) staan.

1. Voeg deze permissies toe boven `<application>`:
   ```xml
   <uses-permission android:name="android.permission.POST_NOTIFICATIONS" />
   <uses-permission android:name="android.permission.RECEIVE_BOOT_COMPLETED" />
   <uses-permission android:name="android.permission.SCHEDULE_EXACT_ALARM" />
   <uses-permission android:name="android.permission.WAKE_LOCK" />
   ```
2. Voeg de receivers toe binnen `<application>` (vlak voor `</application>`):
   ```xml
   <receiver android:exported="false" android:name="com.dexterous.flutterlocalnotifications.ScheduledNotificationReceiver" />
   <receiver android:exported="false" android:name="com.dexterous.flutterlocalnotifications.ScheduledNotificationBootReceiver">
       <intent-filter>
           <action android:name="android.intent.action.BOOT_COMPLETED"/>
           <action android:name="android.intent.action.MY_PACKAGE_REPLACED"/>
           <action android:name="android.intent.action.QUICKBOOT_POWERON" />
           <action android:name="com.htc.intent.action.QUICKBOOT_POWERON"/>
       </intent-filter>
   </receiver>
   ```

### 4. API Aandachtspunten (`flutter_local_notifications` v21)
Onderstaande API-handtekeningen moeten exact gevolgd worden om compiler-errors te vermijden:
- **Initialisatie**: `_plugin.initialize(settings: initializationSettings)` (gebruik **verplicht** de `settings:` named parameter).
- **Cancel**: `_plugin.cancel(id: id)` (gebruik **verplicht** de `id:` named parameter).
- **Timezone**: Altijd initialiseren vóór scheduling met `timezone_data.initializeTimeZones()`.

---

## Bekende Randvoorwaarden & Oplossingen

1. **Exact Alarms op Android 13+ (API 33+)**:
   Android vereist expliciete toestemming voor exact alarms. In [lib/notification_service.dart](lib/notification_service.dart) vangen we eventuele weigeringen/crashes op door elegant terug te vallen op een inexact alarm (`AndroidScheduleMode.inexactAllowWhileIdle`).
2. **Timezone fallback**:
   Bij gebrek aan native timezone-koppeling (bijvoorbeeld in tests of op afwijkende emulators) valt de app automatisch terug op UTC in plaats van te crashen.
3. **Mocking in tests**:
   Alle tests gebruiken de `FakeReminderScheduler` om te zorgen dat er geen echte native platform channels aangeroepen worden tijdens `flutter test`.
