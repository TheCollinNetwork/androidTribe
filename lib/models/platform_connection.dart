import 'walkthrough.dart';

/// How an account is connected.
enum ConnectionMethod {
  /// The user pastes their own API keys or tokens, guided by a walkthrough.
  keys,

  /// The user signs in to the platform (an OAuth login). Nothing to paste.
  signIn,
}

/// One value a platform needs (an API key, a token, an account ID...).
class CredentialField {
  /// Name used inside the stored record.
  final String key;
  final String label;
  final String hint;

  /// Secrets are masked on screen, registered for redaction, and never shown
  /// again after saving. Plain identifiers (account IDs) are not secret.
  final bool secret;

  const CredentialField(this.key, this.label, this.hint, {this.secret = true});
}

/// What it takes to connect one platform, in that platform's own terms.
class PlatformSpec {
  /// Matches the platform names used in onboarding ("X / Twitter" etc.).
  final String platform;

  /// Whether this platform uses pasted keys or a sign-in.
  ///
  /// This is the ONE setting to change if a platform connects differently in
  /// the iOS app. Key-based platforms show the key form and walkthrough;
  /// sign-in platforms show a sign-in entry instead and never ask for keys.
  final ConnectionMethod method;

  final List<CredentialField> fields;

  /// The step-by-step guide to getting the keys. The last step is always
  /// "paste them here".
  final List<WalkthroughStep> steps;
  final String portalUrl;

  /// An honest note about limits: expiry, approval requirements.
  final String limitNote;

  const PlatformSpec({
    required this.platform,
    required this.method,
    required this.fields,
    required this.steps,
    required this.portalUrl,
    required this.limitNote,
  });

  bool get usesKeys => method == ConnectionMethod.keys;

  /// Safe to use inside a storage name.
  String get slug => platform.toLowerCase().replaceAll(RegExp(r'[^a-z0-9]+'), '_');
}

/// The platforms the app knows how to connect.
///
/// Checked against each platform's developer documentation. Social platforms
/// differ from AI providers: most need several values, and several expire.
///
/// Connection methods, confirmed against the iOS app: X / Twitter connects by
/// signing in; Instagram, Facebook, Threads, TikTok and YouTube connect with
/// keys the user creates themselves. To change how a platform connects,
/// change its `method:` below. The screens follow automatically.
class PlatformCatalog {
  PlatformCatalog._();

  static const List<PlatformSpec> all = [
    PlatformSpec(
      platform: 'Instagram',
      method: ConnectionMethod.keys,
      fields: [
        CredentialField('access_token', 'Access token', 'Long-lived access token'),
        CredentialField(
          'account_id',
          'Instagram account ID',
          'A number, not your @username',
          secret: false,
        ),
      ],
      steps: [
        WalkthroughStep(
          'Use a Professional account',
          'Posting through Instagram\'s API needs a Professional account (Creator or Business). You can switch in Instagram\'s settings.',
        ),
        WalkthroughStep(
          'Create a Meta app',
          'In Meta for Developers, create an app and add the Instagram product. Sign in with the account you post from.',
        ),
        WalkthroughStep(
          'Generate an access token',
          'Create a long-lived access token that includes permission to publish content. Copy it right away.',
        ),
        WalkthroughStep(
          'Find your account ID',
          'You also need your Instagram account ID. It is a number, not your @username.',
        ),
        WalkthroughStep(
          'Paste both here',
          'Go back, paste the token and the account ID into the matching boxes, and save.',
        ),
      ],
      portalUrl: 'https://developers.facebook.com/apps',
      limitNote:
          'Meta access tokens expire (long-lived ones after about 60 days). When it stops working, paste a fresh one.',
    ),
    PlatformSpec(
      platform: 'TikTok',
      method: ConnectionMethod.keys,
      fields: [
        CredentialField('client_key', 'Client key', 'From your TikTok app', secret: false),
        CredentialField('client_secret', 'Client secret', 'From your TikTok app'),
        CredentialField('access_token', 'Access token', 'Access token for your account'),
        CredentialField('refresh_token', 'Refresh token', 'Refresh token for your account'),
      ],
      steps: [
        WalkthroughStep(
          'Create a TikTok app',
          'At TikTok for Developers, create an app and add the Content Posting API.',
        ),
        WalkthroughStep(
          'Copy the client key and secret',
          'These identify your app. Keep the secret private.',
        ),
        WalkthroughStep(
          'Authorize your account',
          'Sign in to your own TikTok account through your app to receive an access token and a refresh token.',
        ),
        WalkthroughStep(
          'Paste all four here',
          'Go back, paste each value into the matching box, and save.',
        ),
      ],
      portalUrl: 'https://developers.tiktok.com',
      limitNote:
          'TikTok access tokens last 24 hours, and a refresh token stops working once it has been used. Until TikTok approves your app, everything posted through its API is private.',
    ),
    PlatformSpec(
      platform: 'X / Twitter',
      method: ConnectionMethod.signIn,
      fields: [
        CredentialField('api_key', 'API key', 'Your app\'s API key'),
        CredentialField('api_secret', 'API key secret', 'Your app\'s API key secret'),
        CredentialField('access_token', 'Access token', 'Access token for your account'),
        CredentialField(
          'access_token_secret',
          'Access token secret',
          'Access token secret for your account',
        ),
      ],
      steps: [
        WalkthroughStep(
          'Open the X Developer Console',
          'Sign in with the account you post from, then create a project and an app.',
        ),
        WalkthroughStep(
          'Allow posting',
          'In the app\'s settings, set permissions to Read and Write. Do this before generating any tokens.',
        ),
        WalkthroughStep(
          'Generate the API key and secret',
          'These are your app\'s keys. Copy both right away, because they are only shown once.',
        ),
        WalkthroughStep(
          'Generate the access token and secret',
          'These let the app post as you. If you change permissions later, generate them again.',
        ),
        WalkthroughStep(
          'Paste all four here',
          'Go back, paste each value into the matching box, and save.',
        ),
      ],
      portalUrl: 'https://developer.x.com',
      limitNote:
          'Posting through X\'s API depends on your developer plan and its limits.',
    ),
    PlatformSpec(
      platform: 'YouTube',
      method: ConnectionMethod.keys,
      fields: [
        CredentialField(
          'client_id',
          'OAuth client ID',
          'Ends in .apps.googleusercontent.com',
          secret: false,
        ),
        CredentialField('client_secret', 'OAuth client secret', 'From your OAuth client'),
        CredentialField('refresh_token', 'Refresh token', 'Refresh token for your channel'),
      ],
      steps: [
        WalkthroughStep(
          'Set up a Google Cloud project',
          'In Google Cloud Console, create a project and turn on the YouTube Data API v3.',
        ),
        WalkthroughStep(
          'Create an OAuth client',
          'Create an OAuth client and note its client ID and client secret.',
        ),
        WalkthroughStep(
          'Authorize your channel',
          'Sign in with the channel\'s Google account and allow video uploads, to receive a refresh token.',
        ),
        WalkthroughStep(
          'Paste all three here',
          'Go back, paste each value into the matching box, and save.',
        ),
      ],
      portalUrl: 'https://console.cloud.google.com/apis/credentials',
      limitNote:
          'Until Google audits your project, videos uploaded through the API are locked to private. Refresh tokens from apps still in Testing status can expire quickly.',
    ),
    PlatformSpec(
      platform: 'Facebook',
      method: ConnectionMethod.keys,
      fields: [
        CredentialField('access_token', 'Page access token', 'Token for your Facebook Page'),
        CredentialField('page_id', 'Page ID', 'A number', secret: false),
      ],
      steps: [
        WalkthroughStep(
          'Create a Meta app',
          'In Meta for Developers, create an app. Sign in with an account that manages your Facebook Page.',
        ),
        WalkthroughStep(
          'Generate a Page access token',
          'Create a Page access token that includes permission to publish posts to your Page. Copy it right away.',
        ),
        WalkthroughStep(
          'Find your Page ID',
          'Open your Facebook Page and look under About. The Page ID is a number.',
        ),
        WalkthroughStep(
          'Paste both here',
          'Go back, paste the token and the Page ID into the matching boxes, and save.',
        ),
      ],
      portalUrl: 'https://developers.facebook.com/apps',
      limitNote:
          'Meta access tokens can expire. When posting stops working, paste a fresh one.',
    ),
    PlatformSpec(
      platform: 'Threads',
      method: ConnectionMethod.keys,
      fields: [
        CredentialField('access_token', 'Threads access token', 'Access token for Threads'),
        CredentialField(
          'user_id',
          'Threads user ID',
          'A number (not your Instagram ID)',
          secret: false,
        ),
      ],
      steps: [
        WalkthroughStep(
          'Create a Meta app',
          'In Meta for Developers, create an app and add Threads.',
        ),
        WalkthroughStep(
          'Generate an access token',
          'Create an access token that includes permission to publish to Threads. Copy it right away.',
        ),
        WalkthroughStep(
          'Find your Threads user ID',
          'Your Threads user ID is a number, and it is separate from your Instagram ID.',
        ),
        WalkthroughStep(
          'Paste both here',
          'Go back, paste the token and the user ID into the matching boxes, and save.',
        ),
      ],
      portalUrl: 'https://developers.facebook.com/apps',
      limitNote:
          'Meta access tokens expire (long-lived ones after about 60 days). When it stops working, paste a fresh one.',
    ),
  ];

  static PlatformSpec? specFor(String platform) {
    for (final spec in all) {
      if (spec.platform == platform) return spec;
    }
    return null;
  }
}

/// The saved values for one platform.
class PlatformCredentials {
  final Map<String, String> values;
  final DateTime savedAt;

  const PlatformCredentials({required this.values, required this.savedAt});

  /// True when every field the platform needs has a value.
  bool isCompleteFor(PlatformSpec spec) =>
      spec.fields.every((f) => (values[f.key] ?? '').isNotEmpty);

  /// The last four characters of a saved value, for showing "ends in ...".
  /// Short values show nothing, so a tail never gives away much of a secret.
  String maskedTail(String fieldKey) {
    final value = values[fieldKey] ?? '';
    return value.length >= 12 ? value.substring(value.length - 4) : '';
  }
}
