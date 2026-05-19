import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../../../core/constants/app_colors.dart';
import '../../../core/constants/app_text_styles.dart';
import '../../../core/utils/snackbar_helper.dart';
import '../../auth/providers/auth_provider.dart';
import '../../members/providers/members_provider.dart';
import '../../auth/models/user_model.dart';
import '../providers/workout_provider.dart';
import '../../../dummy_data/dummy_workout_plans.dart';

class MemberWorkoutCreationScreen extends ConsumerStatefulWidget {
  final String memberId;
  final bool isOwnProfile;

  const MemberWorkoutCreationScreen({
    super.key,
    required this.memberId,
    required this.isOwnProfile,
  });

  @override
  ConsumerState<MemberWorkoutCreationScreen> createState() => _MemberWorkoutCreationScreenState();
}

class _MemberWorkoutCreationScreenState extends ConsumerState<MemberWorkoutCreationScreen> {
  late List<WorkoutDay> _workoutDays;
  late TextEditingController _planNameController;
  String _selectedGoal = 'general_fitness';

  @override
  void initState() {
    super.initState();
    _planNameController = TextEditingController();
    _initializeWorkout();
  }

  @override
  void dispose() {
    _planNameController.dispose();
    super.dispose();
  }

  void _initializeWorkout() {
    final existingPlans = ref.read(workoutPlansProvider);
    final existingPlan = existingPlans.cast<MemberWorkoutPlan?>().firstWhere(
      (p) => p?.memberId == widget.memberId,
      orElse: () => null,
    );

    if (existingPlan != null) {
      _selectedGoal = existingPlan.goal;
      _planNameController.text = existingPlan.planName;
      _workoutDays = existingPlan.days;
    } else {
      _planNameController.text = 'New Workout Plan';
      _workoutDays = [
        const WorkoutDay(dayLabel: 'Monday', exercises: []),
        const WorkoutDay(dayLabel: 'Tuesday', exercises: []),
        const WorkoutDay(dayLabel: 'Wednesday', exercises: []),
        const WorkoutDay(dayLabel: 'Thursday', exercises: []),
        const WorkoutDay(dayLabel: 'Friday', exercises: []),
        const WorkoutDay(dayLabel: 'Saturday', exercises: []),
        const WorkoutDay(dayLabel: 'Sunday', exercises: []),
      ];
    }
  }

  void _addExerciseToDay(int dayIndex) {
    showDialog(
      context: context,
      builder: (ctx) => _AddExerciseDialog(
        onAdd: (name, sets, reps, rest, notes) {
          final exercise = WorkoutExercise(
            name: name,
            sets: sets,
            reps: reps,
            restSeconds: rest,
            notes: notes.isEmpty ? null : notes,
          );
          setState(() {
            final updatedDay = _workoutDays[dayIndex];
            _workoutDays[dayIndex] = updatedDay.copyWith(
              exercises: [...updatedDay.exercises, exercise],
            );
          });
        },
      ),
    );
  }

  void _removeExercise(int dayIndex, int exerciseIndex) {
    setState(() {
      final day = _workoutDays[dayIndex];
      final updatedExercises = [...day.exercises];
      updatedExercises.removeAt(exerciseIndex);
      _workoutDays[dayIndex] = day.copyWith(exercises: updatedExercises);
    });
  }

  void _saveWorkout() {
    final allMembers = ref.read(membersProvider);
    final memberList = allMembers.where((m) => m.id == widget.memberId).toList();
    if (memberList.isEmpty) return;
    final member = memberList.first;
    final authState = ref.read(authProvider);

    final plan = MemberWorkoutPlan(
      id: 'wp_${DateTime.now().millisecondsSinceEpoch}',
      memberId: member.id,
      memberName: member.name,
      planName: _planNameController.text.isEmpty ? 'Workout Plan' : _planNameController.text,
      createdAt: DateTime.now(),
      goal: _selectedGoal,
      days: _workoutDays,
      isCreatedByMember: authState.selectedRole == UserRole.member,
    );

    ref.read(workoutPlansProvider.notifier).addPlan(plan);
    SnackbarHelper.showSuccess(context, 'Workout plan saved successfully ✓');
    context.pop();
  }

  @override
  Widget build(BuildContext context) {
    final allMembers = ref.watch(membersProvider);
    final memberList = allMembers.where((m) => m.id == widget.memberId).toList();
    final member = memberList.isNotEmpty ? memberList.first : null;
    final authState = ref.watch(authProvider);

    if (member == null) {
      return const Scaffold(
        body: Center(child: Text('Member not found')),
      );
    }

    final createdByMember = authState.selectedRole == UserRole.member;

    return Scaffold(
      backgroundColor: Colors.white,
      appBar: AppBar(
        title: const Text('Create Workout Plan', style: TextStyle(fontWeight: FontWeight.bold, color: AppColors.textPrimary)),
        backgroundColor: Colors.white,
        elevation: 0,
        leading: IconButton(
          icon: const Icon(Icons.arrow_back, color: AppColors.textPrimary),
          onPressed: () => context.pop(),
        ),
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Card(
              elevation: 0,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(12),
                side: const BorderSide(color: AppColors.border),
              ),
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(member.name, style: AppTextStyles.heading2),
                    const SizedBox(height: 4),
                    Text(member.memberCode, style: AppTextStyles.caption.copyWith(color: Colors.grey)),
                    const SizedBox(height: 16),
                    Text('Plan Name', style: AppTextStyles.bodyMedium.copyWith(fontWeight: FontWeight.bold)),
                    const SizedBox(height: 8),
                    TextField(
                      controller: _planNameController,
                      decoration: InputDecoration(
                        hintText: 'Enter plan name',
                        border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
                        contentPadding: const EdgeInsets.symmetric(horizontal: 12, vertical: 12),
                      ),
                    ),
                    const SizedBox(height: 16),
                    Text('Goal', style: AppTextStyles.bodyMedium.copyWith(fontWeight: FontWeight.bold)),
                    const SizedBox(height: 8),
                    DropdownButton<String>(
                      value: _selectedGoal,
                      isExpanded: true,
                      onChanged: (value) {
                        if (value != null) setState(() => _selectedGoal = value);
                      },
                      items: const [
                        DropdownMenuItem(value: 'muscle_gain', child: Text('💪 Muscle Gain')),
                        DropdownMenuItem(value: 'weight_loss', child: Text('🔥 Weight Loss')),
                        DropdownMenuItem(value: 'general_fitness', child: Text('🎯 General Fitness')),
                      ],
                    ),
                    if (!widget.isOwnProfile && !createdByMember) ...[
                      const SizedBox(height: 12),
                      Container(
                        padding: const EdgeInsets.all(12),
                        decoration: BoxDecoration(
                          color: AppColors.primary.withValues(alpha: 0.08),
                          borderRadius: BorderRadius.circular(8),
                          border: Border.all(color: AppColors.primary.withValues(alpha: 0.2)),
                        ),
                        child: Row(
                          children: [
                            const Icon(Icons.info_outline, color: AppColors.primary, size: 20),
                            const SizedBox(width: 12),
                            Expanded(
                              child: Text(
                                'Creating workout for ${member.name}',
                                style: AppTextStyles.caption.copyWith(color: AppColors.primary),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ],
                ),
              ),
            ),
            const SizedBox(height: 24),
            Text('Workout Days', style: AppTextStyles.bodyMedium.copyWith(fontWeight: FontWeight.bold)),
            const SizedBox(height: 12),
            ..._workoutDays.asMap().entries.map((entry) {
              final dayIndex = entry.key;
              final day = entry.value;
              final hasExercises = day.exercises.isNotEmpty;

              return Padding(
                padding: const EdgeInsets.only(bottom: 16),
                child: Card(
                  elevation: 0,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(12),
                    side: const BorderSide(color: AppColors.border),
                  ),
                  child: ExpansionTile(
                    title: Row(
                      children: [
                        Text(day.dayLabel, style: AppTextStyles.bodyMedium.copyWith(fontWeight: FontWeight.bold)),
                        const SizedBox(width: 8),
                        if (hasExercises)
                          Container(
                            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                            decoration: BoxDecoration(
                              color: AppColors.success.withValues(alpha: 0.1),
                              borderRadius: BorderRadius.circular(4),
                            ),
                            child: Text(
                              '${day.exercises.length} exercises',
                              style: AppTextStyles.label.copyWith(color: AppColors.success, fontWeight: FontWeight.bold),
                            ),
                          ),
                      ],
                    ),
                    children: [
                      Padding(
                        padding: const EdgeInsets.all(16),
                        child: Column(
                          children: [
                            ...day.exercises.asMap().entries.map((ex) {
                              final exerciseIndex = ex.key;
                              final exercise = ex.value;
                              return Padding(
                                padding: const EdgeInsets.only(bottom: 12),
                                child: Card(
                                  elevation: 0,
                                  color: Colors.grey.withValues(alpha: 0.05),
                                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
                                  child: Padding(
                                    padding: const EdgeInsets.all(12),
                                    child: Row(
                                      children: [
                                        Expanded(
                                          child: Column(
                                            crossAxisAlignment: CrossAxisAlignment.start,
                                            children: [
                                              Text(exercise.name, style: const TextStyle(fontWeight: FontWeight.bold)),
                                              const SizedBox(height: 4),
                                              Text(
                                                '${exercise.sets} sets × ${exercise.reps} reps • Rest: ${exercise.restSeconds}s',
                                                style: AppTextStyles.caption.copyWith(color: Colors.grey),
                                              ),
                                              if (exercise.notes != null) ...[
                                                const SizedBox(height: 4),
                                                Text('Notes: ${exercise.notes}', style: AppTextStyles.label.copyWith(fontSize: 11)),
                                              ],
                                            ],
                                          ),
                                        ),
                                        IconButton(
                                          icon: const Icon(Icons.delete, color: Colors.red, size: 20),
                                          onPressed: () => _removeExercise(dayIndex, exerciseIndex),
                                          padding: EdgeInsets.zero,
                                        ),
                                      ],
                                    ),
                                  ),
                                ),
                              );
                            }),
                            const SizedBox(height: 8),
                            SizedBox(
                              width: double.infinity,
                              child: OutlinedButton.icon(
                                icon: const Icon(Icons.add, size: 18),
                                label: const Text('Add Exercise'),
                                style: OutlinedButton.styleFrom(
                                  foregroundColor: AppColors.primary,
                                  side: const BorderSide(color: AppColors.primary),
                                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
                                ),
                                onPressed: () => _addExerciseToDay(dayIndex),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
              );
            }).toList(),
            const SizedBox(height: 24),
            SizedBox(
              width: double.infinity,
              child: ElevatedButton.icon(
                icon: const Icon(Icons.save),
                label: const Text('Save Workout Plan', style: TextStyle(fontWeight: FontWeight.bold)),
                style: ElevatedButton.styleFrom(
                  backgroundColor: AppColors.primary,
                  foregroundColor: Colors.white,
                  padding: const EdgeInsets.symmetric(vertical: 14),
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                ),
                onPressed: _saveWorkout,
              ),
            ),
            const SizedBox(height: 16),
          ],
        ),
      ),
    );
  }
}

class _AddExerciseDialog extends StatefulWidget {
  final Function(String name, int sets, int reps, int rest, String notes) onAdd;

  const _AddExerciseDialog({required this.onAdd});

  @override
  State<_AddExerciseDialog> createState() => __AddExerciseDialogState();
}

class __AddExerciseDialogState extends State<_AddExerciseDialog> {
  final _nameController = TextEditingController();
  final _setsController = TextEditingController(text: '3');
  final _repsController = TextEditingController(text: '12');
  final _restController = TextEditingController(text: '60');
  final _notesController = TextEditingController();

  @override
  void dispose() {
    _nameController.dispose();
    _setsController.dispose();
    _repsController.dispose();
    _restController.dispose();
    _notesController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: const Text('Add Exercise'),
      content: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            TextField(
              controller: _nameController,
              decoration: const InputDecoration(
                labelText: 'Exercise Name',
                border: OutlineInputBorder(),
              ),
              autofocus: true,
            ),
            const SizedBox(height: 16),
            Row(
              children: [
                Expanded(
                  child: TextField(
                    controller: _setsController,
                    decoration: const InputDecoration(
                      labelText: 'Sets',
                      border: OutlineInputBorder(),
                    ),
                    keyboardType: TextInputType.number,
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: TextField(
                    controller: _repsController,
                    decoration: const InputDecoration(
                      labelText: 'Reps',
                      border: OutlineInputBorder(),
                    ),
                    keyboardType: TextInputType.number,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 16),
            TextField(
              controller: _restController,
              decoration: const InputDecoration(
                labelText: 'Rest (seconds)',
                border: OutlineInputBorder(),
              ),
              keyboardType: TextInputType.number,
            ),
            const SizedBox(height: 16),
            TextField(
              controller: _notesController,
              decoration: const InputDecoration(
                labelText: 'Notes (optional)',
                border: OutlineInputBorder(),
              ),
              maxLines: 2,
            ),
          ],
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context),
          child: const Text('Cancel'),
        ),
        ElevatedButton(
          style: ElevatedButton.styleFrom(backgroundColor: AppColors.primary),
          onPressed: () {
            if (_nameController.text.isEmpty) {
              SnackbarHelper.showError(context, 'Please enter exercise name');
              return;
            }
            widget.onAdd(
              _nameController.text,
              int.tryParse(_setsController.text) ?? 3,
              int.tryParse(_repsController.text) ?? 12,
              int.tryParse(_restController.text) ?? 60,
              _notesController.text,
            );
            Navigator.pop(context);
          },
          child: const Text('Add', style: TextStyle(color: Colors.white)),
        ),
      ],
    );
  }
}
