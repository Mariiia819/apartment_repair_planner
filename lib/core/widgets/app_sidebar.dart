import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../providers/profile_provider.dart';
import '../theme/app_colors.dart';
import 'sidebar_nav_item.dart';

/// Розділи головного екрана застосунку.
enum AppSection {
  home('Головна', Icons.home_rounded),
  stages('Етапи ремонту', Icons.checklist_rounded),
  estimate('Кошторис', Icons.attach_money_rounded),
  materials('Матеріали', Icons.grid_view_rounded),
  profile('Профіль', Icons.person_outline_rounded);

  final String label;
  final IconData icon;
  const AppSection(this.label, this.icon);
}

/// Спільне бокове меню для всіх розділів (раніше воно було скопійоване
/// окремо в Dashboard і в Profile).
class AppSidebar extends StatelessWidget {
  final AppSection current;
  final ValueChanged<AppSection> onSelect;
  final VoidCallback onLogout;

  const AppSidebar({
    super.key,
    required this.current,
    required this.onSelect,
    required this.onLogout,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      width: 248,
      color: AppColors.ink,
      padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 24),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // --- Лоґо ---
          Row(
            children: [
              Transform.rotate(
                angle: 0.78,
                child: Container(
                  width: 16,
                  height: 16,
                  decoration: BoxDecoration(
                    color: AppColors.accent,
                    borderRadius: BorderRadius.circular(3),
                  ),
                ),
              ),
              const SizedBox(width: 10),
              const Text(
                'Кресля',
                style: TextStyle(
                  color: Colors.white,
                  fontSize: 19,
                  fontWeight: FontWeight.bold,
                ),
              ),
            ],
          ),
          const SizedBox(height: 28),

          // --- Пункти меню ---
          for (final section in AppSection.values)
            SidebarNavItem(
              icon: section.icon,
              label: section.label,
              isActive: section == current,
              onTap: () => onSelect(section),
            ),

          const Spacer(),

          // --- Міні-картка профілю ---
          // Consumer перебудовує лише цю картку, коли змінюються дані профілю.
          Consumer<ProfileProvider>(
            builder: (context, profile, _) => InkWell(
              onTap: () => onSelect(AppSection.profile),
              borderRadius: BorderRadius.circular(8),
              child: Padding(
                padding: const EdgeInsets.symmetric(vertical: 8),
                child: Row(
                  children: [
                    CircleAvatar(
                      radius: 18,
                      backgroundColor: AppColors.accent,
                      backgroundImage: profile.photoUrl != null
                          ? NetworkImage(
                              profile.photoUrl!,
                              webHtmlElementStrategy:
                                  WebHtmlElementStrategy.fallback,
                            )
                          : null,
                      child: profile.photoUrl == null
                          ? Text(
                              profile.initials,
                              style: const TextStyle(
                                color: Colors.white,
                                fontWeight: FontWeight.bold,
                                fontSize: 13,
                              ),
                            )
                          : null,
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            profile.name.isEmpty ? 'Користувач' : profile.name,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(
                              color: Colors.white,
                              fontSize: 13,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                          Text(
                            profile.email,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(
                              color: Color(0xFFA9A297),
                              fontSize: 11,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
          const SizedBox(height: 10),

          // --- Вийти ---
          SizedBox(
            width: double.infinity,
            child: OutlinedButton(
              onPressed: onLogout,
              style: OutlinedButton.styleFrom(
                foregroundColor: Colors.white,
                side: const BorderSide(color: Color(0x33FFFFFF)),
                padding: const EdgeInsets.symmetric(vertical: 12),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(8),
                ),
              ),
              child: const Text(
                'Вийти',
                style: TextStyle(fontWeight: FontWeight.w600, fontSize: 13.5),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
