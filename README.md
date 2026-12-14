# Car Service Log

Навчальний Flutter-застосунок для Android. ЛР4 підключає Firebase Authentication, Analytics і Crashlytics. Основний спосіб входу — email і пароль.
ЛР5 додає чотири вкладки й спільний стан через Provider, керування автомобілями, історію пробігу та записи ТО з пошуком, фільтром і розрахунком витрат.
ЛР6 підключає Firestore і Supabase Storage. Журнал нового користувача порожній. SharedPreferences зберігає активне авто окремо за середовищем та uid. Демонстраційні дані доступні в тестах.
ЛР7 додає Android Product Flavors dev і prod. Спільний applicationId дозволяє використовувати одну реєстрацію Firebase. Збірки встановлюються послідовно. Профіль Auth спільний, дані журналу розділені.

## Середовище

Flutter 3.47.4 / Dart 3.13.3, Android Studio, Android SDK, JDK 21, Android 10+ (API 29), Node.js для Firebase CLI.
На Windows для роботи Flutter із плагінами потрібна підтримка символьних посилань (Developer Mode).

## Firebase

Android-застосунок підключений до проєкту [`car-service-log-lab4-maksb`](https://console.firebase.google.com/project/car-service-log-lab4-maksb/overview).
Authentication → Email/Password увімкнено, Analytics прив’язаний до Android-застосунку.
Application ID: `com.example.car_service_log`.

Конфігурація міститься в `lib/firebase_options.dart` та `android/app/google-services.json`.
Google Services і Crashlytics налаштовані в Gradle. Для запуску після налаштування Firestore і Storage виконайте `flutter pub get` і `flutter run --flavor dev`.

Для повторної генерації конфігурації власником Firebase-проєкту:

```powershell
flutter pub get
npm install --global firebase-tools
firebase login
dart pub global activate flutterfire_cli
flutterfire configure --project=car-service-log-lab4-maksb --platforms=android
```

Якщо `flutterfire` відсутній у PATH, використайте:

```powershell
dart pub global run flutterfire_cli:flutterfire configure --project=car-service-log-lab4-maksb --platforms=android
```

Налаштування Email/Password збережене в `firebase.json` і вже застосоване до проєкту.
Повторне застосування власником:

```powershell
firebase deploy --only auth --project car-service-log-lab4-maksb
```

Для власної копії застосунку створіть окремий Firebase-проєкт, увімкніть Analytics і повторіть конфігурацію з його project ID.
Оновіть також `.firebaserc`, а потім застосуйте Auth-конфігурацію до свого проєкту.

## Запуск і перевірка

```powershell
dart format .
flutter analyze
flutter test
flutter run --flavor dev
```

Для перевірки Crashlytics:

```powershell
flutter run --flavor dev --dart-define=LAB4_DIAGNOSTICS=true
```

Прапорець діагностики додає в профілі кнопку надсилання контрольованої нефатальної помилки Crashlytics.
Для звичайного запуску достатньо `flutter run --flavor dev`.

```powershell
flutter build apk --debug --flavor dev
```

APK: `build/app/outputs/flutter-apk/app-dev-debug.apk`.
Встановлювати Firebase CLI або запускати Console для виконання unit/widget-тестів не потрібно: вони використовують підміни сервісів.
Події Analytics та доставку звіту Crashlytics потрібно перевірити після запуску на Android у Firebase Console.

## Реалізація

- `lib/core/auth/` — адаптер Firebase Auth, модель акаунта, валідація, повідомлення про помилки.
- `lib/core/telemetry/` — події Analytics та діагностика Crashlytics.
- `lib/features/auth/` — вхід, реєстрація, відновлення пароля.
- `lib/features/profile/` — профіль, редагування імені та email, зміна пароля.
- `lib/features/shell/` — вкладки «Головна», «Авто», «Історія» та «Профіль», вихід і оновлення акаунта.
- `lib/core/data/` — моделі журналу, JournalState і збереження активного авто.
- `lib/features/vehicles/` і `lib/features/services/` — автомобілі, пробіг і записи ТО.
- `lib/core/widgets/` — спільні віджети й асинхронні форми зі станами завантаження та помилки.

У редагуванні профілю одна форма з ім’ям і поштою та кнопками «Зберегти зміни» / «Скасувати».
Якщо змінено email, збереження запитує поточний пароль і надсилає лист підтвердження на нову адресу.
Нова пошта застосовується після підтвердження листа; дані акаунта оновлюються при поверненні в застосунок.
Перед зміною пароля також підтверджується поточний пароль.
Сеанс відновлюється Firebase Auth; вихід прибирає приватні маршрути зі стека навігації.
Email, паролі та посилання на фото не передаються в параметрах Analytics.

GitHub Actions виконує перевірки форматування, аналіз і тести.

## Хмарний журнал і доставка

Для журналу використовується Firestore (default) з правилами firestore.rules. У Supabase підключіть Firebase Auth як Third-party Auth для car-service-log-lab4-maksb і застосуйте supabase/storage.sql. Приватне сховище journal приймає JPEG та PNG до 5 МБ. Для іншого проєкту замініть URL та публічний ключ у storage_config.dart. Не передавайте посилання на приватні фото третім особам. Відкріплення файла видаляє зв’язок у формі, сам об’єкт лишається у Storage.

На Windows без підтримки symlink для Android перед flutter pub get у поточній сесії PowerShell можна задати $env:FLUTTER_WINDOWS='false' та $env:FLUTTER_LINUX='false'. Для другого середовища використовуйте flutter run --flavor prod. В обох випадках використовується Firebase Authentication.

Workflow .github/workflows/flutter.yml збирає dev і зберігає debug APK на 7 днів. Доставка в групу journal-lab7 виконується лише за ручного запуску з main. GitHub Actions отримує короткочасний доступ через Workload Identity Federation.
