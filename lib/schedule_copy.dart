/// One honest description of what scheduling does, shared by every screen.
const String scheduleExplainer =
    "TribeBuilder saves this on your phone and sends you a reminder at the time you pick. It doesn't post for you: tap the reminder, then copy or share the caption.";

String scheduleButtonLabel(int count) => count == 0
    ? 'Choose a platform'
    : count == 1
        ? 'Set 1 reminder'
        : 'Set $count reminders';

String scheduledMessage(int count, bool remindersOn) {
  if (remindersOn) {
    return count == 1
        ? 'Reminder set for 1 post.'
        : 'Reminders set for $count posts.';
  }
  return "Saved, but notifications are off, so you won't be reminded. Turn them on in Android settings.";
}
