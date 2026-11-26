import 'package:flutter/material.dart';
import '../../../../core/utils/colors.dart';
import '../../data/models/fixture_model.dart';
import '../../data/models/team_model.dart';

class FixtureCard extends StatelessWidget {
  final Fixture fixture;
  final Map<int, Team> teamsById;
  final VoidCallback onTap;
  final VoidCallback onEdit;
  final VoidCallback onDelete;
  final VoidCallback? onStartMatch;
  final VoidCallback? onContinueMatch;

  const FixtureCard({
    super.key,
    required this.fixture,
    required this.teamsById,
    required this.onTap,
    required this.onEdit,
    required this.onDelete,
    this.onStartMatch,
    this.onContinueMatch,
  });

  String get _teamAName =>
      fixture.teamAId != null ? (teamsById[fixture.teamAId]?.name ?? 'Unknown') : (fixture.teamAPlaceholder ?? 'TBD');

  String get _teamBName =>
      fixture.teamBId != null ? (teamsById[fixture.teamBId]?.name ?? 'Unknown') : (fixture.teamBPlaceholder ?? 'TBD');

  Color _statusColor(String status) {
    switch (status) {
      case 'Live':
        return Colors.redAccent;
      case 'Completed':
        return Colors.blueAccent;
      case 'Cancelled':
        return Colors.grey;
      case 'Upcoming':
      default:
        return Colors.amberAccent;
    }
  }

  @override
  Widget build(BuildContext context) {
    final statusColor = _statusColor(fixture.status);

    return Card(
      margin: const EdgeInsets.only(bottom: 12),
      color: AppColors.cardBackground,
      elevation: 3,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(14),
        side: BorderSide(color: Colors.white.withValues(alpha: 0.08)),
      ),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(14),
        child: Padding(
          padding: const EdgeInsets.all(14),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Text(
                    fixture.matchNumber != null ? 'Match ${fixture.matchNumber}' : 'Fixture',
                    style: TextStyle(color: AppColors.textSecondary, fontSize: 11, fontWeight: FontWeight.bold),
                  ),
                  if (fixture.round != null) ...[
                    Text('  •  ', style: TextStyle(color: AppColors.textTertiary, fontSize: 11)),
                    Expanded(
                      child: Text(
                        fixture.round!,
                        style: TextStyle(color: AppColors.textSecondary, fontSize: 11, fontWeight: FontWeight.bold),
                        overflow: TextOverflow.ellipsis,
                      ),
                    ),
                  ] else
                    const Spacer(),
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                    decoration: BoxDecoration(
                      color: statusColor.withValues(alpha: 0.15),
                      borderRadius: BorderRadius.circular(8),
                      border: Border.all(color: statusColor.withValues(alpha: 0.4)),
                    ),
                    child: Text(
                      fixture.status,
                      style: TextStyle(color: statusColor, fontSize: 10, fontWeight: FontWeight.bold),
                    ),
                  ),
                  PopupMenuButton<String>(
                    icon: Icon(Icons.more_vert, color: AppColors.textTertiary, size: 18),
                    color: AppColors.cardBackground,
                    onSelected: (val) {
                      if (val == 'edit') onEdit();
                      if (val == 'delete') onDelete();
                    },
                    itemBuilder: (context) => [
                      PopupMenuItem(value: 'edit', child: Text('Edit', style: TextStyle(color: AppColors.textPrimary))),
                      const PopupMenuItem(value: 'delete', child: Text('Delete', style: TextStyle(color: Colors.redAccent))),
                    ],
                  ),
                ],
              ),
              const SizedBox(height: 10),
              Row(
                children: [
                  Expanded(
                    child: Text(
                      _teamAName,
                      textAlign: TextAlign.end,
                      style: TextStyle(color: AppColors.textPrimary, fontSize: 14, fontWeight: FontWeight.bold),
                      overflow: TextOverflow.ellipsis,
                    ),
                  ),
                  Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 10),
                    child: Text('vs', style: TextStyle(color: AppColors.textTertiary, fontSize: 12)),
                  ),
                  Expanded(
                    child: Text(
                      _teamBName,
                      style: TextStyle(color: AppColors.textPrimary, fontSize: 14, fontWeight: FontWeight.bold),
                      overflow: TextOverflow.ellipsis,
                    ),
                  ),
                ],
              ),
              if (fixture.venue != null || fixture.fixtureDate != null) ...[
                const SizedBox(height: 8),
                Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    if (fixture.fixtureDate != null) ...[
                      Icon(Icons.calendar_today, size: 11, color: AppColors.textTertiary),
                      const SizedBox(width: 4),
                      Text(
                        fixture.fixtureTime != null ? '${fixture.fixtureDate}, ${fixture.fixtureTime}' : fixture.fixtureDate!,
                        style: TextStyle(color: AppColors.textTertiary, fontSize: 11),
                      ),
                    ],
                    if (fixture.venue != null) ...[
                      const SizedBox(width: 10),
                      Icon(Icons.location_on, size: 11, color: AppColors.textTertiary),
                      const SizedBox(width: 4),
                      Text(fixture.venue!, style: TextStyle(color: AppColors.textTertiary, fontSize: 11)),
                    ],
                  ],
                ),
              ],
              if ((fixture.status == 'Upcoming' && fixture.teamsResolved && onStartMatch != null) ||
                  (fixture.status == 'Live' && onContinueMatch != null)) ...[
                const SizedBox(height: 10),
                SizedBox(
                  width: double.infinity,
                  child: ElevatedButton.icon(
                    onPressed: fixture.status == 'Live' ? onContinueMatch : onStartMatch,
                    icon: Icon(fixture.status == 'Live' ? Icons.play_circle : Icons.sports_cricket, size: 16, color: Colors.black),
                    label: Text(
                      fixture.status == 'Live' ? 'Continue Match' : 'Start Match',
                      style: const TextStyle(color: Colors.black, fontWeight: FontWeight.bold),
                    ),
                    style: ElevatedButton.styleFrom(
                      backgroundColor: const Color(0xFFFBC02D),
                      padding: const EdgeInsets.symmetric(vertical: 10),
                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
                    ),
                  ),
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }
}
