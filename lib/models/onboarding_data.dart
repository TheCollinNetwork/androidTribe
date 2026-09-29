/// Data collected across the onboarding flow.
class OnboardingData {
  String artistName;
  String writingStyleReferences;
  Set<String> selectedPlatforms;
  String? selectedLlm;

  OnboardingData({
    this.artistName = '',
    this.writingStyleReferences = '',
    Set<String>? selectedPlatforms,
    this.selectedLlm,
  }) : selectedPlatforms = selectedPlatforms ?? {};

  Map<String, dynamic> toJson() => {
        'artistName': artistName,
        'writingStyleReferences': writingStyleReferences,
        'selectedPlatforms': selectedPlatforms.toList(),
        'selectedLlm': selectedLlm,
      };

  factory OnboardingData.fromJson(Map<String, dynamic> json) {
    return OnboardingData(
      artistName: json['artistName'] as String? ?? '',
      writingStyleReferences: json['writingStyleReferences'] as String? ?? '',
      selectedPlatforms: Set<String>.from(json['selectedPlatforms'] as List? ?? []),
      selectedLlm: json['selectedLlm'] as String?,
    );
  }
}
