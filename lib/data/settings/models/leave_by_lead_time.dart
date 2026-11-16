/// The lead times (minutes before the leave-by time) the user can choose for a
/// leave-by reminder.
const List<int> kLeaveByLeadChoices = [5, 10, 15, 20, 30];

/// The lead time of a fresh install and of an unreadable stored value.
const int kDefaultLeaveByLeadMinutes = 10;

/// [minutes] when it is one of [kLeaveByLeadChoices], else
/// [kDefaultLeaveByLeadMinutes].
int normalizeLeaveByLead(int minutes) => kLeaveByLeadChoices.contains(minutes)
    ? minutes
    : kDefaultLeaveByLeadMinutes;
