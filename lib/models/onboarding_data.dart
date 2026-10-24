/// Data collected across the onboarding flow.
class OnboardingData {
  String stageName;
  String writingStyleReferences;
  Set<String> selectedPlatforms;
  String? selectedLlm;

  OnboardingData({
    this.stageName = '',
    this.writingStyleReferences = '',
    Set<String>? selectedPlatforms,
    this.selectedLlm,
  }) : selectedPlatforms = selectedPlatforms ?? {};

  Map<String, dynamic> toJson() => {
        'stageName': stageName,
        'writingStyleReferences': writingStyleReferences,
        'selectedPlatforms': selectedPlatforms.toList(),
        'selectedLlm': selectedLlm,
      };

  factory OnboardingData.fromJson(Map<String, dynamic> json) {
    return OnboardingData(
      stageName: json['stageName'] as String? ?? '',
      writingStyleReferences: json['writingStyleReferences'] as String? ?? '',
      selectedPlatforms: Set<String>.from(json['selectedPlatforms'] as List? ?? []),
      selectedLlm: json['selectedLlm'] as String?,
    );
  }
}
