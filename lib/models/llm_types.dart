/// A problem talking to an AI provider, with a message safe to show users.
class LlmException implements Exception {
  final String message;

  const LlmException(this.message);

  @override
  String toString() => message;
}

/// Thrown when the user hasn't saved a key for the active provider yet.
class MissingKeyException extends LlmException {
  const MissingKeyException(super.message);
}

/// The provider doesn't know the requested model name.
class ModelNotFoundException extends LlmException {
  const ModelNotFoundException(super.message);
}

/// A reply plus the model that produced it.
class LlmReply {
  final String text;
  final String model;

  const LlmReply(this.text, this.model);
}
