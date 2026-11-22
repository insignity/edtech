part of 'speaking_history_bloc.dart';

@immutable
sealed class SpeakingHistoryEvent {}

/// Loads the first page, replacing anything already shown.
class SpeakingHistoryFetch extends SpeakingHistoryEvent {}

/// Appends the next page. Ignored when there is none or one is in flight.
class SpeakingHistoryLoadMore extends SpeakingHistoryEvent {}

/// Re-reads the first page without clearing the screen — for when the learner
/// comes back to the tab and a new attempt may have landed. A failure leaves
/// what is already shown in place.
class SpeakingHistoryRefresh extends SpeakingHistoryEvent {}
