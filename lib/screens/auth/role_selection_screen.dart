import 'package:flutter/material.dart';
import '../../models/user_model.dart';

/// Widget to select a role (Patient, Doctor, Admin).
/// Doctor and Admin show an info message about approval requirement.
class RoleSelectionWidget extends StatelessWidget {
  final UserRole? selectedRole;
  final ValueChanged<UserRole> onRoleSelected;

  const RoleSelectionWidget({
    super.key,
    required this.selectedRole,
    required this.onRoleSelected,
  });

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        _RoleTile(
          role: UserRole.patient,
          title: 'Patient',
          subtitle: 'Direct access after sign up',
          icon: Icons.person,
          isSelected: selectedRole == UserRole.patient,
          onTap: () => onRoleSelected(UserRole.patient),
        ),
        const SizedBox(height: 8),
        _RoleTile(
          role: UserRole.doctor,
          title: 'Doctor',
          subtitle: 'Requires admin approval + re-authentication',
          icon: Icons.medical_services,
          isSelected: selectedRole == UserRole.doctor,
          onTap: () => onRoleSelected(UserRole.doctor),
        ),
        const SizedBox(height: 8),
        _RoleTile(
          role: UserRole.admin,
          title: 'Admin',
          subtitle: 'Requires approval + re-authentication',
          icon: Icons.admin_panel_settings,
          isSelected: selectedRole == UserRole.admin,
          onTap: () => onRoleSelected(UserRole.admin),
        ),
      ],
    );
  }
}

class _RoleTile extends StatelessWidget {
  final UserRole role;
  final String title;
  final String subtitle;
  final IconData icon;
  final bool isSelected;
  final VoidCallback onTap;

  const _RoleTile({
    required this.role,
    required this.title,
    required this.subtitle,
    required this.icon,
    required this.isSelected,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return Card(
      elevation: isSelected ? 4 : 1,
      color: isSelected
          ? Theme.of(context).colorScheme.primaryContainer
          : null,
      child: ListTile(
        leading: Icon(icon, color: Theme.of(context).colorScheme.primary),
        title: Text(title),
        subtitle: Text(subtitle),
        selected: isSelected,
        onTap: onTap,
      ),
    );
  }
}
