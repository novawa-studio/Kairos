import 'package:flutter/material.dart';

enum NavigationPlacement { bottomBar, moreMenu }

class NavigationEntry {
  const NavigationEntry({
    required this.label,
    required this.shortLabel,
    required this.path,
    required this.icon,
    required this.placement,
    this.isPrimaryAction = false,
  });

  final String label;
  final String shortLabel;
  final String path;
  final IconData icon;
  final NavigationPlacement placement;
  final bool isPrimaryAction;
}

const List<NavigationEntry> mainNavigationEntries = [
  NavigationEntry(label: 'Tableau de bord', shortLabel: 'Accueil', path: '/', icon: Icons.dashboard_outlined, placement: NavigationPlacement.bottomBar),
  NavigationEntry(label: 'Stock', shortLabel: 'Stock', path: '/stock', icon: Icons.inventory_2_outlined, placement: NavigationPlacement.bottomBar),
  NavigationEntry(
    label: 'Ajouter',
    shortLabel: 'Ajouter',
    path: '/ajouter',
    icon: Icons.add,
    placement: NavigationPlacement.bottomBar,
    isPrimaryAction: true,
  ),
  NavigationEntry(label: 'Ventes', shortLabel: 'Ventes', path: '/ventes', icon: Icons.payments_outlined, placement: NavigationPlacement.bottomBar),
  NavigationEntry(label: 'Livraisons', shortLabel: 'Livraisons', path: '/livraisons', icon: Icons.local_shipping_outlined, placement: NavigationPlacement.moreMenu),
  NavigationEntry(label: 'Dettes', shortLabel: 'Dettes', path: '/dettes', icon: Icons.account_balance_wallet_outlined, placement: NavigationPlacement.moreMenu),
  NavigationEntry(label: 'Lieux', shortLabel: 'Lieux', path: '/lieux', icon: Icons.place_outlined, placement: NavigationPlacement.moreMenu),
  NavigationEntry(label: 'Personnes', shortLabel: 'Personnes', path: '/personnes', icon: Icons.group_outlined, placement: NavigationPlacement.moreMenu),
  NavigationEntry(label: 'Réglages', shortLabel: 'Réglages', path: '/reglages', icon: Icons.settings_outlined, placement: NavigationPlacement.moreMenu),
];

List<NavigationEntry> get bottomBarEntries =>
    mainNavigationEntries.where((entry) => entry.placement == NavigationPlacement.bottomBar).toList();

List<NavigationEntry> get moreMenuEntries =>
    mainNavigationEntries.where((entry) => entry.placement == NavigationPlacement.moreMenu).toList();

const Map<String, String> _entryRootsByAlias = {'/produits': '/stock'};

bool isNavigationEntryActive(String entryPath, String currentPath) {
  if (entryPath == '/') {
    return currentPath == '/';
  }
  final pathSegments = currentPath.split('/');
  final currentRoot = '/${pathSegments.length > 1 ? pathSegments[1] : ''}';
  final resolvedRoot = _entryRootsByAlias[currentRoot] ?? currentRoot;
  return resolvedRoot == entryPath;
}
