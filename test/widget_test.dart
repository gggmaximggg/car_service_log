import 'dart:async';

import 'package:car_service_log/app.dart';
import 'package:car_service_log/core/auth/auth_repository.dart';
import 'package:car_service_log/core/data/active_vehicle_store.dart';
import 'package:car_service_log/core/data/journal_state.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

class FakeAuthRepository extends AuthRepository {
  Account? current;
  bool restored = true;
  int signInCalls = 0;
  Completer<void>? pending;
  AuthFailure? failure;
  int profileUpdates = 0;
  int emailChangeCalls = 0;
  String? requestedEmail, confirmationPassword;
  AuthFailure? emailFailure;
  Completer<void>? emailPending;
  @override
  bool get ready => restored;
  @override
  Account? get account => current;
  void publish(Account? value) {
    current = value;
    notifyListeners();
  }

  @override
  Future<void> signIn({required String email, required String password}) async {
    signInCalls++;
    if (pending != null) await pending!.future;
    if (failure != null) throw failure!;
    publish(Account(uid: 'test-user', email: email, name: 'Максим'));
  }

  @override
  Future<void> signUp({
    required String name,
    required String email,
    required String password,
  }) async {
    publish(Account(uid: 'new-user', email: email, name: name));
  }

  @override
  Future<void> signOut() async => publish(null);
  @override
  Future<void> resetPassword(String email) async {}
  @override
  Future<void> updateProfile({required String name}) async {
    profileUpdates++;
    final old = current!;
    publish(
      Account(
        uid: old.uid,
        email: old.email,
        name: name,
        photoUrl: old.photoUrl,
      ),
    );
  }

  @override
  Future<void> requestEmailChange({
    required String email,
    required String currentPassword,
  }) async {
    emailChangeCalls++;
    requestedEmail = email;
    confirmationPassword = currentPassword;
    if (emailPending != null) await emailPending!.future;
    if (emailFailure != null) throw emailFailure!;
  }

  @override
  Future<void> changePassword({
    required String currentPassword,
    required String newPassword,
  }) async {}
  @override
  Future<void> reload() async {}
}

Future<void> start(WidgetTester tester, FakeAuthRepository repository) async {
  tester.view.physicalSize = const Size(500, 1200);
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.resetPhysicalSize);
  addTearDown(tester.view.resetDevicePixelRatio);
  await tester.pumpWidget(CarServiceApp(repository: repository));
  await tester.pump();
}

Future<void> tap(WidgetTester tester, String text) async {
  final finder = find.text(text).last;
  await tester.ensureVisible(finder);
  await tester.tap(finder);
  await tester.pump();
}

Future<void> fill(WidgetTester tester, String label, String value) async {
  final finder = find.widgetWithText(TextFormField, label);
  await tester.ensureVisible(finder);
  await tester.enterText(finder, value);
  await tester.pump();
}

void main() {
  test(
    'Vehicle selection survives a new journal and ignores a stale read',
    () async {
      final store = MemoryActiveVehicleStore();
      final journal = JournalState(activeVehicleStore: store);
      journal.selectVehicle(2);
      await Future<void>.delayed(Duration.zero);
      expect(journal.activeVehicle?.id, 2);
      expect(store.savedId, 2);
      journal.dispose();

      final restored = JournalState(activeVehicleStore: store);
      await Future<void>.delayed(Duration.zero);
      expect(restored.activeVehicle?.id, 2);
      restored.dispose();
    },
  );

  testWidgets('Invalid local input never calls authentication', (tester) async {
    final repository = FakeAuthRepository();
    await start(tester, repository);
    await fill(tester, 'Електронна пошта', 'invalid');
    await tap(tester, 'Увійти');
    expect(find.text('Вкажіть коректну пошту'), findsOneWidget);
    expect(find.text('Вкажіть пароль'), findsOneWidget);
    expect(repository.signInCalls, 0);
  });
  testWidgets(
    'Pending request blocks duplicates and displays a returned error',
    (tester) async {
      final repository = FakeAuthRepository()
        ..pending = Completer<void>()
        ..failure = const AuthFailure('Перевірте email і пароль');
      await start(tester, repository);
      await fill(tester, 'Електронна пошта', 'test@example.com');
      await fill(tester, 'Пароль', 'secret123');
      await tap(tester, 'Увійти');
      expect(find.text('Зачекайте…'), findsOneWidget);
      final button = tester.widget<FilledButton>(
        find.byType(FilledButton).first,
      );
      expect(button.onPressed, isNull);
      expect(repository.signInCalls, 1);
      repository.pending!.complete();
      await tester.pumpAndSettle();
      expect(find.text('Перевірте email і пароль'), findsOneWidget);
      expect(find.text('Вхід'), findsOneWidget);
    },
  );
  testWidgets('Restored session opens home; sign-out clears edit routes', (
    tester,
  ) async {
    final repository = FakeAuthRepository()
      ..current = const Account(
        uid: 'persisted',
        email: 'test@example.com',
        name: 'Максим',
      );
    await start(tester, repository);
    await tester.pumpAndSettle();
    expect(find.text('Вітаємо, Максим!'), findsOneWidget);
    await tap(tester, 'Профіль');
    await tester.pumpAndSettle();
    await tap(tester, 'Редагувати профіль');
    await tester.pumpAndSettle();
    repository.publish(null);
    await tester.pumpAndSettle();
    expect(find.text('Вхід'), findsOneWidget);
    expect(find.text('Редагування профілю'), findsNothing);
  });
  testWidgets(
    'Refresh of the same UID keeps the open form and updates profile',
    (tester) async {
      final repository = FakeAuthRepository()
        ..current = const Account(
          uid: 'same',
          email: 'test@example.com',
          name: 'Максим',
        );
      await start(tester, repository);
      await tester.pumpAndSettle();
      await tap(tester, 'Профіль');
      await tester.pumpAndSettle();
      await tap(tester, 'Редагувати профіль');
      await tester.pumpAndSettle();
      await fill(tester, 'Ім’я', 'Олексій');
      repository.publish(
        const Account(
          uid: 'same',
          email: 'test@example.com',
          name: 'Максим оновлений',
        ),
      );
      await tester.pumpAndSettle();
      expect(find.text('Редагування профілю'), findsOneWidget);
      expect(find.text('Олексій'), findsOneWidget);
      await tap(tester, 'Зберегти зміни');
      await tester.pumpAndSettle();
      expect(find.text('Профіль збережено.'), findsOneWidget);
      expect(repository.account!.name, 'Олексій');
      expect(find.text('Редагування профілю'), findsNothing);
      expect(find.text('Олексій'), findsOneWidget);
      expect(repository.emailChangeCalls, 0);
      expect(tester.takeException(), isNull);
    },
  );
  testWidgets(
    'Email confirmation can be cancelled without saving either field',
    (tester) async {
      final repository = await openProfileEditor(tester);
      expect(find.byType(TextFormField), findsNWidgets(2));
      expect(find.text('HTTPS-посилання на фото'), findsNothing);
      expect(find.text('Оновити дані акаунта'), findsNothing);
      await fill(tester, 'Ім’я', 'Олексій');
      await fill(tester, 'Електронна пошта', 'new@example.com');
      await tap(tester, 'Зберегти зміни');
      await tester.pumpAndSettle();
      expect(find.byType(AlertDialog), findsOneWidget);
      await tap(tester, 'Скасувати');
      await tester.pumpAndSettle();
      expect(repository.profileUpdates, 0);
      expect(repository.emailChangeCalls, 0);
      expect(find.text('Редагування профілю'), findsOneWidget);
      expect(find.text('new@example.com'), findsOneWidget);
    },
  );
  testWidgets(
    'Saving email validates password, blocks duplicates, and returns to profile',
    (tester) async {
      final repository = await openProfileEditor(tester);
      repository.emailPending = Completer<void>();
      await fill(tester, 'Електронна пошта', 'new@example.com');
      await tap(tester, 'Зберегти зміни');
      await tester.pumpAndSettle();
      await tap(tester, 'Підтвердити');
      expect(find.text('Вкажіть пароль'), findsOneWidget);
      expect(repository.emailChangeCalls, 0);
      await fill(tester, 'Поточний пароль', '  secret123  ');
      await tap(tester, 'Підтвердити');
      await tester.pump();
      await tester.pump(const Duration(seconds: 1));
      expect(repository.emailChangeCalls, 1);
      expect(repository.confirmationPassword, '  secret123  ');
      expect(repository.requestedEmail, 'new@example.com');
      expect(repository.profileUpdates, 0);
      expect(
        tester.widget<FilledButton>(find.byType(FilledButton).first).onPressed,
        isNull,
      );
      repository.emailPending!.complete();
      await tester.pumpAndSettle();
      expect(find.text('Редагування профілю'), findsNothing);
      expect(find.text('test@example.com'), findsOneWidget);
      expect(find.textContaining('Підтвердьте нову пошту'), findsOneWidget);
      expect(tester.takeException(), isNull);
    },
  );
  testWidgets(
    'Email failure reports a saved name and keeps the form for retry',
    (tester) async {
      final repository = await openProfileEditor(tester);
      repository.emailFailure = const AuthFailure('Перевірте поточний пароль.');
      await fill(tester, 'Ім’я', 'Олексій');
      await fill(tester, 'Електронна пошта', 'new@example.com');
      await tap(tester, 'Зберегти зміни');
      await tester.pumpAndSettle();
      await fill(tester, 'Поточний пароль', 'wrong-password');
      await tap(tester, 'Підтвердити');
      await tester.pumpAndSettle();
      expect(
        find.text('Ім’я збережено. Перевірте поточний пароль.'),
        findsOneWidget,
      );
      expect(find.text('Редагування профілю'), findsOneWidget);
      expect(repository.account!.name, 'Олексій');
      expect(repository.account!.email, 'test@example.com');
      repository.emailFailure = null;
      await tap(tester, 'Зберегти зміни');
      await tester.pumpAndSettle();
      await fill(tester, 'Поточний пароль', 'correct-password');
      await tap(tester, 'Підтвердити');
      await tester.pumpAndSettle();
      expect(repository.profileUpdates, 1);
      expect(repository.emailChangeCalls, 2);
      expect(find.text('Редагування профілю'), findsNothing);
    },
  );

  testWidgets('Vehicle changes update the active car, mileage and history', (
    tester,
  ) async {
    await start(tester, signedInRepository());
    await tester.pumpAndSettle();
    await tap(tester, 'Авто');
    await tapTooltip(tester, 'Зробити активним');
    await tap(tester, 'Головна');
    expect(find.text('Skoda Octavia A7'), findsOneWidget);
    await tap(tester, 'Оновити пробіг');
    await tester.pumpAndSettle();
    await tapTooltip(tester, 'Додати пробіг');
    await tester.enterText(find.byType(TextField), '94120');
    await tap(tester, 'Зберегти пробіг');
    expect(find.text('Новий пробіг має перевищувати поточний'), findsOneWidget);
    await tester.enterText(find.byType(TextField), '95000');
    await tap(tester, 'Зберегти пробіг');
    await tester.pumpAndSettle();
    expect(find.text('95\u00a0000 км'), findsOneWidget);
    await goBack(tester);
    expect(find.textContaining('95\u00a0000 км'), findsOneWidget);

    await tap(tester, 'Авто');
    await tapTooltip(tester, 'Додати автомобіль');
    await fill(tester, 'Марка', 'Honda');
    await fill(tester, 'Модель', 'Civic');
    await fill(tester, 'Рік випуску', '2020');
    await fill(tester, 'Державний номер', 'AC 1111 TT');
    await fill(tester, 'Початковий пробіг, км', '1000');
    await tap(tester, 'Додати авто');
    await tester.pumpAndSettle();
    await tap(tester, 'Honda Civic');
    await tester.pumpAndSettle();
    await tapTooltip(tester, 'Редагувати авто');
    await fill(tester, 'Модель', 'Civic Sport');
    await tap(tester, 'Зберегти зміни');
    await tester.pumpAndSettle();
    expect(find.text('Honda Civic Sport'), findsOneWidget);
    await tapTooltip(tester, 'Видалити автомобіль');
    await tap(tester, 'Видалити');
    await tester.pumpAndSettle();
    expect(find.text('Honda Civic Sport'), findsNothing);

    await tap(tester, 'Skoda Octavia A7');
    await tester.pumpAndSettle();
    await tapTooltip(tester, 'Видалити автомобіль');
    await tap(tester, 'Видалити');
    await tester.pumpAndSettle();
    await tap(tester, 'Головна');
    expect(find.text('Volkswagen Golf VII'), findsOneWidget);
    expect(find.text('7\u00a0550 грн'), findsOneWidget);
  });

  testWidgets('Service form validates and updates bills, search and filters', (
    tester,
  ) async {
    await start(tester, signedInRepository());
    await tester.pumpAndSettle();
    expect(find.text('15\u00a0340 грн'), findsOneWidget);
    await tap(tester, 'Історія');
    await tapTooltip(tester, 'Додати запис');
    await tap(tester, 'Додати запис');
    await tester.pumpAndSettle();
    expect(find.text('Заповніть це поле'), findsOneWidget);
    await fill(tester, 'Назва запису', 'Тестове ТО');
    await fill(tester, 'СТО', 'Майстерня Тест');
    await fill(tester, 'Вартість робіт, грн', '100,50');
    await tap(tester, 'Додати деталь');
    await fill(tester, 'Назва деталі', 'Фільтр');
    await fill(tester, 'Кількість', '2');
    await fill(tester, 'Ціна за одиницю, грн', '25,25');
    expect(find.text('Загальна вартість  151 грн'), findsOneWidget);
    await tap(tester, 'Додати запис');
    await tester.pumpAndSettle();

    final search = find.byType(TextField);
    await tester.enterText(search, 'МАЙСТЕРНЯ ТЕСТ');
    await tester.pumpAndSettle();
    expect(find.text('Тестове ТО'), findsOneWidget);
    expect(find.text('Заміна масла'), findsNothing);
    await tap(tester, 'Усі типи');
    await tester.pumpAndSettle();
    await tap(tester, 'Ремонт');
    await tester.pumpAndSettle();
    expect(find.text('За цими умовами записів немає'), findsOneWidget);
    await tap(tester, 'Ремонт');
    await tester.pumpAndSettle();
    await tap(tester, 'Усі типи');
    await tester.pumpAndSettle();

    await tap(tester, 'Тестове ТО');
    await tester.pumpAndSettle();
    expect(find.text('Усього  151 грн'), findsOneWidget);
    await tapTooltip(tester, 'Редагувати запис');
    await fill(tester, 'Інші витрати, грн', '9');
    await tap(tester, 'Зберегти зміни');
    await tester.pumpAndSettle();
    expect(find.text('Усього  160 грн'), findsOneWidget);
    await goBack(tester);
    await tap(tester, 'Головна');
    expect(find.text('15\u00a0500 грн'), findsOneWidget);
    await tap(tester, 'Тестове ТО');
    await tester.pumpAndSettle();
    await tapTooltip(tester, 'Видалити запис');
    await tap(tester, 'Видалити');
    await tester.pumpAndSettle();
    expect(find.text('15\u00a0340 грн'), findsOneWidget);
    expect(find.text('Тестове ТО'), findsNothing);
  });
}

FakeAuthRepository signedInRepository() => FakeAuthRepository()
  ..current = const Account(
    uid: 'journal-user',
    email: 'test@example.com',
    name: 'Максим',
  );

class MemoryActiveVehicleStore implements ActiveVehicleStore {
  @override
  final uid = 'journal-user';
  int? savedId = 1;

  @override
  Future<int?> load() async => savedId;

  @override
  Future<void> save(int? vehicleId) async => savedId = vehicleId;
}

Future<void> tapTooltip(WidgetTester tester, String tooltip) async {
  await tester.pumpAndSettle();
  await tester.tap(find.byTooltip(tooltip));
  await tester.pumpAndSettle();
}

Future<void> goBack(WidgetTester tester) async {
  await tester.tap(find.byType(BackButton));
  await tester.pumpAndSettle();
}

Future<FakeAuthRepository> openProfileEditor(WidgetTester tester) async {
  final repository = FakeAuthRepository()
    ..current = const Account(
      uid: 'same',
      email: 'test@example.com',
      name: 'Максим',
    );
  await start(tester, repository);
  await tester.pumpAndSettle();
  await tap(tester, 'Профіль');
  await tester.pumpAndSettle();
  await tap(tester, 'Редагувати профіль');
  await tester.pumpAndSettle();
  return repository;
}
