# Feature Specification: Medicijn Alarm

**Feature Branch**: `001-medicijn-alarm`  
**Created**: 2026-05-31  
**Status**: Draft  
**Input**: Simpele Android Flutter app die dagelijks vaste medicijnmomenten beheert en vanuit de achtergrond alarm-notificaties geeft.

## User Scenarios & Testing

### User Story 1 - Dagelijkse medicijnmomenten zien (Priority: P1)

Als gebruiker wil ik alle ingestelde medicijnmomenten in een lijst zien, zodat ik kan controleren wanneer ik een medicijn moet nemen.

**Independent Test**: Start de app na installatie en controleer dat bestaande momenten zichtbaar blijven na app-herstart.

**Acceptance Scenarios**:

1. **Given** er zijn geen momenten, **When** de app opent, **Then** toont de app een lege staat met actie om een moment toe te voegen.
2. **Given** er zijn momenten opgeslagen, **When** de app opent, **Then** toont de app per moment tijd en soort medicijn.

---

### User Story 2 - Nieuw medicijnmoment maken (Priority: P1)

Als gebruiker wil ik een medicijnmoment toevoegen met uur, minuut en soort, zodat ik dagelijks op dat moment een melding krijg.

**Independent Test**: Maak een moment aan voor een tijd kort in de toekomst en verifieer dat Android een notificatie toont, ook als de app niet op de voorgrond staat.

**Acceptance Scenarios**:

1. **Given** ik tik op toevoegen, **When** ik tijd en soort invul en opsla, **Then** verschijnt het moment in de lijst.
2. **Given** een moment is opgeslagen, **When** de ingestelde tijd bereikt wordt, **Then** toont Android een alarm-notificatie met medicijnsoort.
3. **Given** de ingestelde tijd voor vandaag is al voorbij, **When** ik opsla, **Then** plant de app de eerste notificatie voor morgen op dezelfde tijd.

---

### User Story 3 - Medicijnmoment aanpassen of verwijderen (Priority: P1)

Als gebruiker wil ik een moment kunnen wijzigen of verwijderen, zodat mijn dagelijkse schema actueel blijft.

**Independent Test**: Pas een bestaand moment aan en verwijder daarna een ander moment; controleer dat notificaties opnieuw gepland of geannuleerd worden.

**Acceptance Scenarios**:

1. **Given** een moment bestaat, **When** ik tijd of soort wijzig en opsla, **Then** toont de lijst nieuwe waarden en is de oude notificatie vervangen.
2. **Given** een moment bestaat, **When** ik verwijder bevestig, **Then** verdwijnt het moment en wordt de geplande notificatie geannuleerd.

## Requirements

### Functional Requirements

- **FR-001**: App MUST run as Flutter Android app.
- **FR-002**: App MUST let user create a daily medication reminder with hour, minute, and medication type/name.
- **FR-003**: App MUST persist reminders locally on device.
- **FR-004**: App MUST show reminders after app restart.
- **FR-005**: App MUST schedule one repeating daily Android notification per reminder.
- **FR-006**: Notification MUST fire when app is backgrounded or closed, subject to Android battery/permission limits.
- **FR-007**: App MUST request notification permission on Android 13+.
- **FR-008**: App MUST request exact alarm permission when Android requires it.
- **FR-009**: App MUST let user edit reminder time and medication type/name.
- **FR-010**: App MUST cancel and reschedule the Android notification when reminder changes.
- **FR-011**: App MUST let user delete a reminder.
- **FR-012**: App MUST cancel scheduled notification when reminder is deleted.
- **FR-013**: App MUST handle duplicate times; multiple medicines at same time are allowed if type/name differs.
- **FR-014**: App MUST validate that medication type/name is not empty.

### Non-Functional Requirements

- **NFR-001**: App SHOULD remain simple: one main screen, one add/edit flow.
- **NFR-002**: App SHOULD work offline.
- **NFR-003**: App SHOULD avoid remote services and accounts.
- **NFR-004**: App SHOULD use Android-local scheduling rather than Dart timers for background reliability.

## Entities

### MedicationReminder

- `id`: stable integer identifier used for storage and notification id.
- `hour`: integer 0-23.
- `minute`: integer 0-59.
- `medicineType`: non-empty text shown in list and notification.

## Android Scheduling Notes

- Use `flutter_local_notifications` with `zonedSchedule` and `matchDateTimeComponents: DateTimeComponents.time` for daily repeats.
- Use `timezone` package so next fire time is calculated in local time.
- Use exact alarm mode where permitted; if permission is denied, app still stores reminder but Android may delay delivery.
- Add Android permissions for notifications, exact alarms, boot receive, wake lock, and reschedule support.

## Success Criteria

- User can add, edit, delete reminders without leaving main app flow.
- Reminders survive app restart.
- Scheduled notifications appear on Android emulator while app is backgrounded.
- `flutter analyze` and widget tests pass.