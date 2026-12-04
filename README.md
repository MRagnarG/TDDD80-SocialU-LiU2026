# LiU — TDDD80 Project: SocialU (VT 2026)

This repository contains a group project for **Linköping University (LiU)** course **TDDD80**: a calendar and social app with a **Flutter** frontend and a **Python (Flask)** backend.

> Note: This is a group project. Naming and comments are a mix of Swedish/English. This repository is a clean snapshot; the full commit history remains on the university GitLab.

---

## Om SocialU

SocialU är en kalender- och social app för mindre grupper, särskilt studenter som planerar gemensamma aktiviteter på ett enkelt och informellt sätt.

När aktiviteter planeras i vanliga meddelandeappar kan viktig information lätt försvinna i konversationer. Det kan också vara svårt att hålla koll på tid, plats, deltagare och kommentarer på ett samlat ställe.

SocialU samlar planering och social kommunikation i samma app. Användaren kan skapa event, se kommande aktiviteter, delta i vänners event, skicka meddelanden, gilla event och kommentera.

## Funktioner

- Startsidan visar dagens event, eller de tre närmast kommande eventen om inget är planerat för dagen.
- Kalendern visar planerade event tydligt markerade per dag.
- Varje event har en detaljsida med namn, beskrivning, datum, tid, plats, deltagare, likes och kommentarer.
- Platser kan öppnas i en kartapp, exempelvis Google Maps.


SocialU appens kod består av två delar:

- `backend` - servern som hanterar användare, meddelanden och evenemang.
- `frontend` - appen som användaren arbetar i.

Följ stegen nedan för att installera, starta och bygga systemet på din dator.
DU hittar även en mer beskrivande projektstruktur av den app i slutet av den README.

## Det här behöver finnas installerat

- Python 3
- Flutter med Dart 3.11 eller senare
- En webbläsare, eller Android Studio om appen ska testas för Android

## 1. Förbered backend

Öppna PowerShell i projektets huvudmapp och kör:

```powershell (Windows)
cd backend
python -m venv .venv
.\.venv\Scripts\Activate.ps1
python -m pip install -r requirements.txt
```

```bash (macOS eller Linux)
python3 -m venv .venv
source .venv/bin/activate
python -m pip install -r requirements.txt
```

Skapa sedan en fil som heter `.env.local` i mappen `backend`. Lägg in en nyckel på minst 32 tecken, till exempel:

```text
JWT_SECRET_KEY=en-lokal-nyckel-som-ar-minst-32-tecken-lang
```

Nyckeln används bara lokalt.

## 2. Starta backend

Stanna kvar i mappen `backend` och kör:

```powershell
python app.py
```

Servern startas på `http://localhost:5000`. Låt terminalfönstret vara öppet medan appen används.

Vill du lägga in några testanvändare kan du, innan servern startas, köra:

```powershell
python setup_mock_users.py
```

Testanvändarna har lösenordet `password123`.

## 3. Förbered och starta appen

Öppna ett nytt PowerShell-fönster i projektets huvudmapp och kör:

```powershell
cd frontend
flutter pub get
flutter run -d web-server
```

Att köra i Chrome är det enklaste sättet att testa systemet lokalt, eftersom appen redan är inställd för att hitta servern på samma dator.

## 4. Bygg en färdig version

För en webbversion:

```powershell
cd frontend
flutter build web
```

Den färdiga webbversionen skapas i `frontend\build\web`.

För en Android-app:

```powershell
cd frontend
flutter build apk
```

APK-filen skapas i `frontend\build\app\outputs\flutter-apk`.

Observera att en app som körs på en telefon eller Android-emulator  behöver en annan adress till backend än `localhost`.

## Testa projektet

Backend:

```powershell
cd backend
.\.venv\Scripts\Activate.ps1
python -m pytest
```

Frontend:

```powershell
cd frontend
flutter test
```

## Vanliga problem

- Om backend klagar på `JWT_SECRET_KEY`, kontrollera att `backend\.env.local` finns och att nyckeln är minst 32 tecken lång.
- Om appen inte kan hämta data, kontrollera att backend fortfarande körs på `http://localhost:5000`.
- Om Flutter-kommandon inte fungerar, kör `flutter doctor` och följ anvisningarna som visas.


## Detaljerad Projektstruktur

Efter att projektet har packats upp ser strukturen ut ungefär så här:
socialu/
├── README.md                       # Instruktioner för att installera och bygga systemet
├── backend/                        # Serverdelen av systemet
│   ├── app.py                      # Backendens startfil och API
│   ├── requirements.txt            # Python-beroenden för backend
│   ├── setup_mock_users.py         # Skapar testanvändare lokalt
│   ├── Models/                     # Modeller för data och kalenderfunktioner
│   │   ├── models.py               # Databasmodeller, till exempel användare och event
│   │   ├── Calendar.py             # Kalenderfunktioner
│   │   ├── EventActivity.py        # Information om en aktivitet
│   │   ├── SimpleDate.py           # Datumhantering
│   │   ├── TimePoint.py            # En specifik tidpunkt
│   │   ├── TimeSpan.py             # Ett tidsintervall
│   │   └── Week.py                 # Hantering av veckor
│   └── uploads/                    # Lokala profilbilder
└── frontend/                       # Flutter-appen
    ├── pubspec.yaml                # Flutter-beroenden
    ├── assets/                     # Bilder och andra resurser
    ├── lib/                        # Appens källkod
    │   ├── main.dart               # Startfil för appen
    │   ├── main_screen.dart        # Appens huvudsakliga vy
    │   ├── models/                 # Appens datamodeller
    │   │   ├── user.dart           # Användare
    │   │   ├── event.dart          # Event
    │   │   ├── message.dart        # Meddelanden
    │   │   └── comment.dart        # Kommentarer
    │   ├── providers/              # Håller reda på appens aktuella information
    │   │   ├── auth_provider.dart  # Inloggning
    │   │   ├── user_provider.dart  # Användaruppgifter
    │   │   ├── event_provider.dart # Event
    │   │   ├── message_provider.dart # Meddelanden
    │   │   └── theme_provider.dart # Appens tema
    │   ├── repositories/           # Hämtar och skickar information till backend
    │   │   ├── user_repository.dart
    │   │   ├── event_repository.dart
    │   │   └── message_repossitory.dart
    │   ├── services/               # Gemensamma hjälpfunktioner
    │   │   ├── api_service.dart    # Adress och anrop till backend
    │   │   ├── auth_service.dart   # Hanterar inloggning
    │   │   └── nominatim_service.dart # Söker efter platser
    │   ├── views/                  # Appens olika skärmar
    │   │   ├── login_screen.dart
    │   │   ├── register_screen.dart
    │   │   ├── home_screen.dart
    │   │   ├── calendar_screen.dart
    │   │   ├── event_screen.dart
    │   │   ├── create_event_screen.dart
    │   │   ├── messages_screen.dart
    │   │   ├── profile_screen.dart
    │   │   ├── users_search_screen.dart
    │   │   └── map_location_picker_screen.dart
    │   ├── widgets/                # Mindre byggdelar som används i skärmarna
    │   ├── router/                 # Styr navigering mellan skärmar
    │   ├── theme/                  # Färger och utseende
    │   └── mock/                   # Exempeldata för utveckling
    ├── android/                    # Filer för Android
    ├── ios/                        # Filer för iOS
    ├── web/                        # Filer för webbläsare
    ├── windows/                    # Filer för Windows
    ├── macos/                      # Filer för macOS
    └── linux/                      # Filer för Linux
