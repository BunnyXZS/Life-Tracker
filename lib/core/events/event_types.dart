/// Canonical event type names (§4, §7). Past tense — a fact, not a command.
/// Centralized so producers and consumers can't drift apart on spelling.
class EventTypes {
  EventTypes._();

  static const habitCompleted = 'habit.completed';
  static const habitMissed = 'habit.missed';

  static const contractCreated = 'contract.created';
  static const contractActivated = 'contract.activated';
  static const contractCheckpointMet = 'contract.checkpoint_met';
  static const contractCheckpointMissed = 'contract.checkpoint_missed';
  static const contractFulfilled = 'contract.fulfilled';
  static const contractBroken = 'contract.broken';

  static const recoveryCompleted = 'recovery.completed';

  static const rewardUnlocked = 'reward.unlocked';
  static const rewardClaimed = 'reward.claimed';

  static const penaltyTriggered = 'penalty.triggered';

  static const vaultLocked = 'vault.locked';
  static const vaultUnlocked = 'vault.unlocked';

  static const expenseCreated = 'expense.created';
  static const incomeCreated = 'income.created';

  static const goalCreated = 'goal.created';
  static const goalProgressUpdated = 'goal.progress_updated';
  static const goalAchieved = 'goal.achieved';

  static const journalEntryCreated = 'journal.entry_created';
}
