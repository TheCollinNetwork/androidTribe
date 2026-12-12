import '../networking/llm_client.dart';
import '../repositories/local_onboarding_repository.dart';
import '../repositories/onboarding_repository.dart';
import '../security/secure_storage.dart';
import 'data_eraser.dart';
import 'key_store.dart';
import 'key_tester.dart';
import 'llm_post_generator.dart';
import 'platform_credentials.dart';
import 'post_generator.dart';
import 'schedule_controller.dart';
import 'schedule_repository.dart';
import 'reminder_scheduler.dart';

/// Builds and owns every service the app uses, in one place.
///
/// Screens receive what they need from here and never create storage or
/// network objects themselves. Because everything shares one
/// [SecretStorage], there is exactly one place private data is kept.
class AppServices {
  final SecretStorage storage;
  final OnboardingRepository onboarding;
  final KeyStore keys;
  final PlatformCredentialStore platforms;
  final ScheduleController schedule;
  final PostGenerator generator;
  final KeyTester keyTester;
  final DataEraser eraser;
  final LlmClient _client;

  AppServices._({
    required this.storage,
    required this.onboarding,
    required this.keys,
    required this.platforms,
    required this.schedule,
    required this.generator,
    required this.keyTester,
    required this.eraser,
    required this._client,
  });

  factory AppServices.create({SecretStorage? storage}) {
    final secure = storage ?? SecureStorage();
    final client = LlmClient();
    final keys = SecureKeyStore(secure);
    final reminders = LocalReminderScheduler();
    return AppServices._(
      storage: secure,
      onboarding: LocalOnboardingRepository(secure),
      keys: keys,
      platforms: SecurePlatformCredentialStore(secure),
      schedule: ScheduleController(LocalScheduleRepository(secure), reminders),
      generator: LlmPostGenerator(keyStore: keys, client: client),
      keyTester: KeyTester(client),
      eraser: DataEraser(secure, reminders),
      client: client,
    );
  }

  void dispose() {
    _client.close();
    schedule.dispose();
  }
}
