/// Something you can spend points on. The ids are what the inventory and
/// the chore actions already use.
class RewardItem {
  const RewardItem({
    required this.id,
    required this.name,
    required this.cost,
    required this.description,
  });

  final String id;
  final String name;
  final int cost;
  final String description;
}

const passItem = RewardItem(
  id: 'veto_card',
  name: 'Pass',
  cost: 150,
  description: 'Hand a chore you were given back to the house.',
);

const skipItem = RewardItem(
  id: 'skip_pass',
  name: 'Skip',
  cost: 500,
  description: 'Skip one time of a repeating chore.',
);

/// What the Rewards sheet sells, cheapest first. Snoozing is free now, so
/// the old Snooze Token is gone.
const rewardItems = [passItem, skipItem];

/// The cheapest reward. Below this, Today's "All done" card doesn't point
/// at Rewards.
final cheapestReward = rewardItems
    .map((i) => i.cost)
    .reduce((a, b) => a < b ? a : b);

/// "You have 2", "None yet".
String ownedLabel(int count) => count == 0 ? 'None yet' : 'You have $count';

/// "1,240".
String groupedNumber(int n) {
  final s = n.abs().toString();
  final out = StringBuffer(n < 0 ? '-' : '');
  for (var i = 0; i < s.length; i++) {
    if (i > 0 && (s.length - i) % 3 == 0) out.write(',');
    out.write(s[i]);
  }
  return out.toString();
}
