import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:expenses/l10n/l10n.dart';

import '../../providers.dart';
import '../capture/capture_flow.dart';

class HomeShell extends ConsumerWidget {
  const HomeShell({super.key, required this.shell});
  final StatefulNavigationShell shell;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final pendingReview = (ref.watch(allReceiptsProvider).value ?? const [])
        .where((r) => r.needsReview && r.status == 'accepted')
        .length;
    final pendingApproval = ref.watch(pendingApprovalCountProvider);
    return Scaffold(
      body: shell,
      floatingActionButton: shell.currentIndex <= 1
          ? FloatingActionButton.extended(
              onPressed: () => startCapture(context, ref),
              icon: const Icon(Icons.document_scanner_outlined),
              label: Text(context.l10n.addReceipt),
            )
          : null,
      bottomNavigationBar: NavigationBar(
        selectedIndex: shell.currentIndex,
        onDestinationSelected: (i) => shell.goBranch(i, initialLocation: i == shell.currentIndex),
        destinations: [
          NavigationDestination(
            icon: Icon(Icons.space_dashboard_outlined),
            selectedIcon: Icon(Icons.space_dashboard),
            label: context.l10n.navDashboard,
          ),
          NavigationDestination(
            icon: Badge(
              isLabelVisible: pendingReview > 0,
              label: Text('$pendingReview'),
              child: const Icon(Icons.receipt_long_outlined),
            ),
            selectedIcon: const Icon(Icons.receipt_long),
            label: context.l10n.navReceipts,
          ),
          NavigationDestination(
            icon: Badge(
              isLabelVisible: pendingApproval > 0,
              label: Text('$pendingApproval'),
              child: const Icon(Icons.group_outlined),
            ),
            selectedIcon: Icon(Icons.group),
            label: context.l10n.navSharing,
          ),
          NavigationDestination(
            icon: Icon(Icons.settings_outlined),
            selectedIcon: Icon(Icons.settings),
            label: context.l10n.navSettings,
          ),
        ],
      ),
    );
  }
}
