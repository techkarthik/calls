import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../core/constants/app_colors.dart';
import '../../models/client_call_model.dart';
import '../../providers/auth_provider.dart';
import '../../providers/call_provider.dart';
import '../../providers/theme_provider.dart';
import '../admin/user_management_screen.dart';
import '../auth/login_screen.dart';
import '../widgets/empty_state_widget.dart';
import '../widgets/whatsapp_call_tile.dart';
import 'call_detail_screen.dart';
import 'completed_calls_screen.dart';
import 'create_call_screen.dart';

class ActiveCallsScreen extends StatefulWidget {
  const ActiveCallsScreen({super.key});

  @override
  State<ActiveCallsScreen> createState() => _ActiveCallsScreenState();
}

class _ActiveCallsScreenState extends State<ActiveCallsScreen> {
  final _searchController = TextEditingController();
  bool _isSearchActive = false;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      final callProvider = context.read<CallProvider>();
      callProvider.fetchActiveCalls();
      callProvider.fetchCompletedCalls();
    });
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  void _openCallDetail(ClientCallModel call) {
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => CallDetailScreen(callId: call.id),
      ),
    );
  }

  void _openCreateCall() {
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => const CreateCallScreen(),
      ),
    );
  }

  void _confirmLogout() {
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Log out?'),
        content: const Text('Are you sure you want to log out of your account?'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: const Text('Cancel'),
          ),
          ElevatedButton(
            style: ElevatedButton.styleFrom(backgroundColor: AppColors.priorityHigh),
            onPressed: () async {
              Navigator.pop(ctx);
              final auth = context.read<AuthProvider>();
              await auth.logout();
              if (mounted) {
                Navigator.of(context).pushAndRemoveUntil(
                  MaterialPageRoute(builder: (_) => const LoginScreen()),
                  (route) => false,
                );
              }
            },
            child: const Text('Logout'),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final auth = context.watch<AuthProvider>();
    final callProvider = context.watch<CallProvider>();
    final themeProvider = context.watch<ThemeProvider>();

    final currentUser = auth.currentUser;
    final filteredCalls = callProvider.getFilteredActiveCalls(currentUser?.username);

    return Scaffold(
      appBar: AppBar(
        title: _isSearchActive
            ? TextField(
                controller: _searchController,
                autofocus: true,
                style: const TextStyle(color: Colors.white, fontSize: 16),
                cursorColor: Colors.white,
                decoration: const InputDecoration(
                  hintText: 'Search calls, clients, agents...',
                  hintStyle: TextStyle(color: Colors.white70),
                  border: InputBorder.none,
                  enabledBorder: InputBorder.none,
                  focusedBorder: InputBorder.none,
                  fillColor: Colors.transparent,
                ),
                onChanged: (val) => callProvider.setSearchQuery(val),
              )
            : Row(
                children: [
                  const Text(
                    'Client Calls',
                    style: TextStyle(fontWeight: FontWeight.w700, fontSize: 20),
                  ),
                  const SizedBox(width: 8),
                  if (callProvider.activeCalls.isNotEmpty)
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 2),
                      decoration: BoxDecoration(
                        color: AppColors.accent,
                        borderRadius: BorderRadius.circular(10),
                      ),
                      child: Text(
                        '${callProvider.activeCalls.length}',
                        style: const TextStyle(
                          color: Colors.white,
                          fontSize: 11,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                    ),
                ],
              ),
        actions: [
          // Search Toggle
          IconButton(
            icon: Icon(_isSearchActive ? Icons.close : Icons.search),
            tooltip: _isSearchActive ? 'Close Search' : 'Search Calls',
            onPressed: () {
              setState(() {
                if (_isSearchActive) {
                  _searchController.clear();
                  callProvider.setSearchQuery('');
                  _isSearchActive = false;
                } else {
                  _isSearchActive = true;
                }
              });
            },
          ),

          // Theme Switcher (Light / Dark)
          IconButton(
            icon: Icon(themeProvider.isDarkMode ? Icons.light_mode : Icons.dark_mode),
            tooltip: 'Toggle Theme',
            onPressed: () => themeProvider.toggleTheme(),
          ),

          // Completed Calls Navigation
          IconButton(
            icon: const Icon(Icons.archive_outlined),
            tooltip: 'Completed Calls Archive',
            onPressed: () {
              Navigator.push(
                context,
                MaterialPageRoute(builder: (_) => const CompletedCallsScreen()),
              );
            },
          ),

          // Profile & Actions Menu
          PopupMenuButton<String>(
            icon: const Icon(Icons.more_vert),
            onSelected: (val) {
              if (val == 'admin_panel') {
                Navigator.push(
                  context,
                  MaterialPageRoute(builder: (_) => const UserManagementScreen()),
                );
              } else if (val == 'completed') {
                Navigator.push(
                  context,
                  MaterialPageRoute(builder: (_) => const CompletedCallsScreen()),
                );
              } else if (val == 'logout') {
                _confirmLogout();
              }
            },
            itemBuilder: (_) => [
              PopupMenuItem(
                enabled: false,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      currentUser?.username ?? 'User',
                      style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 14),
                    ),
                    Text(
                      currentUser?.email ?? '',
                      style: const TextStyle(fontSize: 12, color: Colors.grey),
                    ),
                    const SizedBox(height: 4),
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                      decoration: BoxDecoration(
                        color: (currentUser?.isAdmin ?? false)
                            ? const Color(0xFFFFF8E1)
                            : const Color(0xFFE8F5E9),
                        borderRadius: BorderRadius.circular(4),
                      ),
                      child: Text(
                        (currentUser?.role ?? 'user').toUpperCase(),
                        style: TextStyle(
                          fontSize: 10,
                          fontWeight: FontWeight.bold,
                          color: (currentUser?.isAdmin ?? false)
                              ? const Color(0xFFE65100)
                              : AppColors.primary,
                        ),
                      ),
                    ),
                    const Divider(height: 12),
                  ],
                ),
              ),
              if (auth.isAdmin)
                const PopupMenuItem(
                  value: 'admin_panel',
                  child: Row(
                    children: [
                      Icon(Icons.admin_panel_settings, size: 18, color: AppColors.primaryLight),
                      SizedBox(width: 10),
                      Text('User Management'),
                    ],
                  ),
                ),
              const PopupMenuItem(
                value: 'completed',
                child: Row(
                  children: [
                    Icon(Icons.archive_outlined, size: 18, color: AppColors.accent),
                    SizedBox(width: 10),
                    Text('Completed Calls'),
                  ],
                ),
              ),
              const PopupMenuItem(
                value: 'logout',
                child: Row(
                  children: [
                    Icon(Icons.logout, size: 18, color: AppColors.priorityHigh),
                    SizedBox(width: 10),
                    Text('Log out', style: TextStyle(color: AppColors.priorityHigh)),
                  ],
                ),
              ),
            ],
          ),
        ],
      ),
      body: Column(
        children: [
          // Filter Chips Bar
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
            color: isDark ? AppColors.darkSurface : Colors.white,
            child: SingleChildScrollView(
              scrollDirection: Axis.horizontal,
              child: Row(
                children: [
                  // All Filter Chip
                  Padding(
                    padding: const EdgeInsets.only(right: 6),
                    child: FilterChip(
                      label: const Text('All'),
                      selected: callProvider.selectedPriorityFilter == null &&
                          callProvider.selectedStatusFilter == null &&
                          !callProvider.onlyMyAssigned,
                      selectedColor: AppColors.primaryLight.withOpacity(0.2),
                      checkmarkColor: AppColors.primaryLight,
                      onSelected: (_) => callProvider.resetFilters(),
                    ),
                  ),

                  // High Priority Chip
                  Padding(
                    padding: const EdgeInsets.only(right: 6),
                    child: FilterChip(
                      label: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          const Icon(Icons.local_fire_department, size: 14, color: AppColors.priorityHigh),
                          const SizedBox(width: 4),
                          const Text('High Priority'),
                          if (callProvider.callStats['high_priority']! > 0) ...[
                            const SizedBox(width: 4),
                            Container(
                              padding: const EdgeInsets.symmetric(horizontal: 5, vertical: 1),
                              decoration: const BoxDecoration(
                                color: AppColors.priorityHigh,
                                shape: BoxShape.circle,
                              ),
                              child: Text(
                                '${callProvider.callStats['high_priority']}',
                                style: const TextStyle(color: Colors.white, fontSize: 10),
                              ),
                            ),
                          ],
                        ],
                      ),
                      selected: callProvider.selectedPriorityFilter == 'High',
                      selectedColor: AppColors.priorityHigh.withOpacity(0.18),
                      checkmarkColor: AppColors.priorityHigh,
                      onSelected: (selected) {
                        callProvider.setPriorityFilter(selected ? 'High' : null);
                      },
                    ),
                  ),

                  // Pending Chip
                  Padding(
                    padding: const EdgeInsets.only(right: 6),
                    child: FilterChip(
                      label: const Text('Pending'),
                      selected: callProvider.selectedStatusFilter == 'Pending',
                      selectedColor: AppColors.statusPending.withOpacity(0.18),
                      checkmarkColor: AppColors.statusPending,
                      onSelected: (selected) {
                        callProvider.setStatusFilter(selected ? 'Pending' : null);
                      },
                    ),
                  ),

                  // Need More Info Chip
                  Padding(
                    padding: const EdgeInsets.only(right: 6),
                    child: FilterChip(
                      label: const Text('Need More Info'),
                      selected: callProvider.selectedStatusFilter == 'Need More Info',
                      selectedColor: AppColors.statusNeedMoreInfo.withOpacity(0.18),
                      checkmarkColor: AppColors.statusNeedMoreInfo,
                      onSelected: (selected) {
                        callProvider.setStatusFilter(selected ? 'Need More Info' : null);
                      },
                    ),
                  ),

                  // Cancelled Chip
                  Padding(
                    padding: const EdgeInsets.only(right: 6),
                    child: FilterChip(
                      label: const Text('Cancelled'),
                      selected: callProvider.selectedStatusFilter == 'Cancelled',
                      selectedColor: AppColors.statusCancelled.withOpacity(0.18),
                      checkmarkColor: AppColors.statusCancelled,
                      onSelected: (selected) {
                        callProvider.setStatusFilter(selected ? 'Cancelled' : null);
                      },
                    ),
                  ),

                  // Assigned to Me Chip
                  Padding(
                    padding: const EdgeInsets.only(right: 6),
                    child: FilterChip(
                      label: const Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Icon(Icons.person, size: 14),
                          SizedBox(width: 4),
                          Text('My Calls'),
                        ],
                      ),
                      selected: callProvider.onlyMyAssigned,
                      selectedColor: AppColors.secondary.withOpacity(0.18),
                      checkmarkColor: AppColors.secondary,
                      onSelected: (_) => callProvider.toggleOnlyMyAssigned(),
                    ),
                  ),
                ],
              ),
            ),
          ),
          const Divider(height: 1),

          // Active Calls List with Pull-to-Refresh
          Expanded(
            child: RefreshIndicator(
              color: AppColors.accent,
              onRefresh: () async {
                await callProvider.fetchActiveCalls();
                await callProvider.fetchCompletedCalls();
              },
              child: callProvider.isLoading && callProvider.activeCalls.isEmpty
                  ? const Center(child: CircularProgressIndicator())
                  : filteredCalls.isEmpty
                      ? EmptyStateWidget(
                          icon: Icons.chat_bubble_outline_rounded,
                          title: callProvider.searchQuery.isNotEmpty
                              ? 'No Matching Calls'
                              : 'No Active Calls',
                          message: callProvider.searchQuery.isNotEmpty
                              ? 'No active client calls match your search query.'
                              : 'All client calls are clear or have been completed! Tap below to log a new call.',
                          actionLabel: 'Log New Call',
                          onAction: _openCreateCall,
                        )
                      : ListView.builder(
                          itemCount: filteredCalls.length,
                          itemBuilder: (context, index) {
                            final call = filteredCalls[index];
                            return WhatsAppCallTile(
                              call: call,
                              onTap: () => _openCallDetail(call),
                            );
                          },
                        ),
            ),
          ),
        ],
      ),
      floatingActionButton: FloatingActionButton(
        onPressed: _openCreateCall,
        tooltip: 'Log New Call',
        child: const Icon(Icons.add_call, color: Colors.white, size: 24),
      ),
    );
  }
}
