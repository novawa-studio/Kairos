import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import 'package:kairos/layers/technical/AppShell/navigation_entries.dart';
import 'package:kairos/layers/technical/Formatting/text_format.dart';
import 'package:kairos/layers/technical/Session/session_cubit.dart';
import 'package:kairos/layers/technical/Theme/kairos_colors.dart';

class MainShell extends StatelessWidget {
  const MainShell({super.key, required this.currentPath, required this.child});

  final String currentPath;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    final entries = bottomBarEntries;
    final activeBottomIndex = entries.indexWhere((entry) => isNavigationEntryActive(entry.path, currentPath));
    final isMoreMenuPageActive = moreMenuEntries.any((entry) => isNavigationEntryActive(entry.path, currentPath));
    return Scaffold(
      body: child,
      bottomNavigationBar: NavigationBar(
        selectedIndex: activeBottomIndex >= 0 ? activeBottomIndex : entries.length,
        labelBehavior: NavigationDestinationLabelBehavior.alwaysShow,
        onDestinationSelected: (selectedIndex) {
          if (selectedIndex < entries.length) {
            context.go(entries[selectedIndex].path);
          } else {
            showMoreMenu(context, currentPath);
          }
        },
        destinations: [
          for (final entry in entries)
            NavigationDestination(
              icon: entry.isPrimaryAction ? const _PrimaryActionIcon() : Icon(entry.icon),
              selectedIcon: entry.isPrimaryAction ? const _PrimaryActionIcon() : Icon(entry.icon, color: KairosColors.primary),
              label: entry.shortLabel,
            ),
          NavigationDestination(
            icon: Icon(Icons.more_horiz, color: isMoreMenuPageActive ? KairosColors.primary : null),
            selectedIcon: const Icon(Icons.more_horiz, color: KairosColors.primary),
            label: 'Plus',
            tooltip: isMoreMenuPageActive ? 'Plus, page active : ${moreMenuEntries.firstWhere((entry) => isNavigationEntryActive(entry.path, currentPath)).label}' : 'Plus',
          ),
        ],
      ),
    );
  }
}

class _PrimaryActionIcon extends StatelessWidget {
  const _PrimaryActionIcon();

  @override
  Widget build(BuildContext context) => Container(
        padding: const EdgeInsets.all(4),
        decoration: BoxDecoration(color: KairosColors.primary, borderRadius: BorderRadius.circular(8)),
        child: const Icon(Icons.add, color: KairosColors.onPrimary),
      );
}

Future<void> showMoreMenu(BuildContext context, String currentPath) => showModalBottomSheet<void>(
      context: context,
      builder: (sheetContext) {
        final user = sheetContext.read<SessionCubit>().signedInUser;
        return SafeArea(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              if (user != null)
                ListTile(
                  leading: CircleAvatar(
                    backgroundColor: KairosColors.surfaceVariant,
                    child: Text(describeUserInitials(user.displayName)),
                  ),
                  title: Text(user.displayName),
                  subtitle: Text(user.email),
                ),
              for (final entry in moreMenuEntries)
                ListTile(
                  leading: Icon(entry.icon),
                  title: Text(entry.label),
                  selected: isNavigationEntryActive(entry.path, currentPath),
                  selectedColor: KairosColors.primary,
                  onTap: () {
                    Navigator.of(sheetContext).pop();
                    context.go(entry.path);
                  },
                ),
              const Divider(),
              ListTile(
                leading: const Icon(Icons.logout),
                title: const Text('Se déconnecter'),
                onTap: () {
                  Navigator.of(sheetContext).pop();
                  context.read<SessionCubit>().signOut();
                },
              ),
            ],
          ),
        );
      },
    );
