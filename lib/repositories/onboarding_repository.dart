import '../models/onboarding_data.dart';

/// Contract for saving/loading onboarding data.
///
/// The UI only ever talks to this interface. Today it's backed by
/// [LocalOnboardingRepository] (on-device storage). When you're ready to
/// move to a real backend, write a `RemoteOnboardingRepository` that
/// implements the same methods (e.g. calling your API with `http` or `dio`),
/// and swap it in wherever the repository is constructed — no screen code
/// needs to change.
abstract class OnboardingRepository {
  Future<void> save(OnboardingData data);

  Future<OnboardingData?> load();

  Future<void> clear();
}
