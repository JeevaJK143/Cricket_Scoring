import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../../core/utils/colors.dart';
import '../../data/models/tournament_model.dart';
import '../providers/tournament_provider.dart';

class CreateTournamentPage extends ConsumerStatefulWidget {
  final Tournament? initialTournament;

  const CreateTournamentPage({super.key, this.initialTournament});

  @override
  ConsumerState<CreateTournamentPage> createState() => _CreateTournamentPageState();
}

class _CreateTournamentPageState extends ConsumerState<CreateTournamentPage> {
  final _formKey = GlobalKey<FormState>();

  late TextEditingController _nameController;
  late TextEditingController _seasonController;
  late TextEditingController _organizerController;
  late TextEditingController _locationController;
  late TextEditingController _descriptionController;
  late TextEditingController _oversController;
  late TextEditingController _playersController;

  String _matchType = 'Overs';
  int _wideRun = 1;
  int _noBallRun = 1;
  bool _lastManStands = false;
  bool _superOver = true;
  String _ballType = 'Tennis';
  String _pitchType = 'Turf';
  String _status = 'Active';
  DateTime? _startDate;
  DateTime? _endDate;

  @override
  void initState() {
    super.initState();
    final t = widget.initialTournament;
    _nameController = TextEditingController(text: t?.name ?? '');
    _seasonController = TextEditingController(text: t?.season ?? '');
    _organizerController = TextEditingController(text: t?.organizer ?? '');
    _locationController = TextEditingController(text: t?.location ?? '');
    _descriptionController = TextEditingController(text: t?.description ?? '');
    _oversController = TextEditingController(text: (t?.overs ?? 20).toString());
    _playersController = TextEditingController(text: (t?.playersPerSide ?? 11).toString());

    if (t != null) {
      _matchType = t.matchType;
      _wideRun = t.wideRun;
      _noBallRun = t.noBallRun;
      _lastManStands = t.lastManStands;
      _superOver = t.superOver;
      _ballType = t.ballType;
      _pitchType = t.pitchType;
      _status = t.status;
      if (t.startDate != null) _startDate = DateTime.tryParse(t.startDate!);
      if (t.endDate != null) _endDate = DateTime.tryParse(t.endDate!);
    }
  }

  @override
  void dispose() {
    _nameController.dispose();
    _seasonController.dispose();
    _organizerController.dispose();
    _locationController.dispose();
    _descriptionController.dispose();
    _oversController.dispose();
    _playersController.dispose();
    super.dispose();
  }

  Future<void> _saveTournament() async {
    if (!_formKey.currentState!.validate()) return;

    final isEdit = widget.initialTournament != null;
    final tournament = Tournament(
      id: widget.initialTournament?.id,
      name: _nameController.text.trim(),
      season: _seasonController.text.trim().isEmpty ? null : _seasonController.text.trim(),
      organizer: _organizerController.text.trim().isEmpty ? null : _organizerController.text.trim(),
      location: _locationController.text.trim().isEmpty ? null : _locationController.text.trim(),
      description: _descriptionController.text.trim().isEmpty ? null : _descriptionController.text.trim(),
      matchType: _matchType,
      overs: int.tryParse(_oversController.text) ?? 20,
      playersPerSide: int.tryParse(_playersController.text) ?? 11,
      wideRun: _wideRun,
      noBallRun: _noBallRun,
      lastManStands: _lastManStands,
      superOver: _superOver,
      ballType: _ballType,
      pitchType: _pitchType,
      status: _status,
      startDate: _startDate?.toIso8601String(),
      endDate: _endDate?.toIso8601String(),
      teamsCount: widget.initialTournament?.teamsCount ?? 0,
      matchesCount: widget.initialTournament?.matchesCount ?? 0,
    );

    final notifier = ref.read(tournamentListProvider.notifier);
    final success = isEdit
        ? await notifier.updateTournament(tournament)
        : await notifier.createTournament(tournament);

    if (mounted) {
      if (success) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(isEdit ? 'Tournament updated!' : 'Tournament created!'),
            backgroundColor: Colors.green,
          ),
        );
        Navigator.pop(context);
      } else {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Failed to save tournament.'),
            backgroundColor: Colors.redAccent,
          ),
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final isEdit = widget.initialTournament != null;

    return Scaffold(
      backgroundColor: AppColors.scaffoldBackground,
      appBar: AppBar(
        backgroundColor: const Color(0xFF2E4172),
        title: Text(
          isEdit ? 'Edit Tournament' : 'Create Tournament',
          style: const TextStyle(color: Colors.white, fontWeight: FontWeight.bold),
        ),
        elevation: 0,
      ),
      body: Form(
        key: _formKey,
        child: ListView(
          padding: const EdgeInsets.all(16),
          children: [
            _sectionHeader('GENERAL INFORMATION'),
            _buildTextField(
              controller: _nameController,
              label: 'Tournament Name *',
              hint: 'e.g. Premier Cricket League 2026',
              validator: (v) => v == null || v.trim().isEmpty ? 'Name is required' : null,
            ),
            const SizedBox(height: 12),
            Row(
              children: [
                Expanded(
                  child: _buildTextField(
                    controller: _seasonController,
                    label: 'Season',
                    hint: 'e.g. 2026 / Season 1',
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: _buildTextField(
                    controller: _organizerController,
                    label: 'Organizer',
                    hint: 'e.g. JK Sports Club',
                  ),
                ),
              ],
            ),
            const SizedBox(height: 12),
            _buildTextField(
              controller: _locationController,
              label: 'Location / Venue',
              hint: 'e.g. National Stadium, Chennai',
            ),
            const SizedBox(height: 12),
            _buildTextField(
              controller: _descriptionController,
              label: 'Description',
              hint: 'Brief details about tournament rules, prizes...',
              maxLines: 3,
            ),
            const SizedBox(height: 24),

            _sectionHeader('MATCH & RULES CONFIGURATION'),
            Row(
              children: [
                Expanded(
                  child: _buildTextField(
                    controller: _oversController,
                    label: 'Overs per Innings',
                    keyboardType: TextInputType.number,
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: _buildTextField(
                    controller: _playersController,
                    label: 'Players per Side',
                    keyboardType: TextInputType.number,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 16),

            _buildDropdownRow(
              label: 'Ball Type',
              value: _ballType,
              items: const ['Tennis', 'Leather', 'Other'],
              onChanged: (val) => setState(() => _ballType = val!),
            ),
            const SizedBox(height: 12),
            _buildDropdownRow(
              label: 'Pitch Type',
              value: _pitchType,
              items: const ['Turf', 'Matting', 'Cement', 'Custom'],
              onChanged: (val) => setState(() => _pitchType = val!),
            ),
            const SizedBox(height: 16),

            _switchTile('Last Man Standing', _lastManStands, (v) => setState(() => _lastManStands = v)),
            _switchTile('Super Over', _superOver, (v) => setState(() => _superOver = v)),
            const SizedBox(height: 24),

            _sectionHeader('STATUS & DATES'),
            _buildDropdownRow(
              label: 'Status',
              value: _status,
              items: const ['Active', 'Upcoming', 'Completed', 'Archived'],
              onChanged: (val) => setState(() => _status = val!),
            ),
            const SizedBox(height: 24),

            ElevatedButton(
              onPressed: _saveTournament,
              style: ElevatedButton.styleFrom(
                backgroundColor: const Color(0xFFFBC02D),
                minimumSize: const Size(double.infinity, 50),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(12),
                ),
              ),
              child: Text(
                isEdit ? 'Save Changes' : 'Create Tournament',
                style: const TextStyle(
                  color: Colors.black,
                  fontSize: 16,
                  fontWeight: FontWeight.bold,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _sectionHeader(String title) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: Text(
        title,
        style: TextStyle(
          color: AppColors.textSecondary,
          fontSize: 12,
          fontWeight: FontWeight.bold,
          letterSpacing: 1.1,
        ),
      ),
    );
  }

  Widget _buildTextField({
    required TextEditingController controller,
    required String label,
    String? hint,
    int maxLines = 1,
    TextInputType? keyboardType,
    String? Function(String?)? validator,
  }) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
      decoration: BoxDecoration(
        color: const Color(0xFF1B222E),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: Colors.white10),
      ),
      child: TextFormField(
        controller: controller,
        maxLines: maxLines,
        keyboardType: keyboardType,
        style: const TextStyle(color: Colors.white),
        validator: validator,
        decoration: InputDecoration(
          labelText: label,
          labelStyle: const TextStyle(color: Colors.white54, fontSize: 13),
          hintText: hint,
          hintStyle: const TextStyle(color: Colors.white24, fontSize: 13),
          border: InputBorder.none,
        ),
      ),
    );
  }

  Widget _buildDropdownRow({
    required String label,
    required String value,
    required List<String> items,
    required ValueChanged<String?> onChanged,
  }) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
      decoration: BoxDecoration(
        color: const Color(0xFF1B222E),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: Colors.white10),
      ),
      child: DropdownButtonHideUnderline(
        child: DropdownButton<String>(
          value: value,
          dropdownColor: AppColors.cardBackground,
          isExpanded: true,
          style: const TextStyle(color: Colors.white, fontSize: 14),
          icon: const Icon(Icons.arrow_drop_down, color: Colors.white54),
          onChanged: onChanged,
          items: items.map((e) {
            return DropdownMenuItem<String>(
              value: e,
              child: Text('$label: $e'),
            );
          }).toList(),
        ),
      ),
    );
  }

  Widget _switchTile(String title, bool value, ValueChanged<bool> onChanged) {
    return Container(
      margin: const EdgeInsets.only(bottom: 8),
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 6),
      decoration: BoxDecoration(
        color: const Color(0xFF1B222E),
        borderRadius: BorderRadius.circular(12),
      ),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text(title, style: const TextStyle(color: Colors.white, fontSize: 14)),
          Switch(
            value: value,
            onChanged: onChanged,
            activeThumbColor: const Color(0xFFFBC02D),
          ),
        ],
      ),
    );
  }
}
