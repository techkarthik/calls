import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../core/constants/app_colors.dart';
import '../../core/utils/date_formatter.dart';
import '../../models/client_call_model.dart';
import '../../providers/auth_provider.dart';
import '../../providers/call_provider.dart';
import '../widgets/empty_state_widget.dart';
import '../widgets/priority_badge.dart';
import 'call_detail_screen.dart';

class CompletedCallsScreen extends StatefulWidget {
  const CompletedCallsScreen({super.key});

  @override
  State<CompletedCallsScreen> createState() => _CompletedCallsScreenState();
}

class _CompletedCallsScreenState extends State<CompletedCallsScreen> {
  final _searchController = TextEditingController();
  String _searchQuery = '';

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      context.read<CallProvider>().fetchCompletedCalls();
    });
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  Future<void> _reopenCall(ClientCallModel call) async {
    final auth = context.read<AuthProvider>();
    final callProvider = context.read<CallProvider>();

    final success = await callProvider.reopenCall(
      callId: call.id,
      senderUsername: auth.currentUser?.username ?? 'Agent',
    );

    if (success && mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Call for "${call.clientName}" reopened and moved to Active Calls!'),
          backgroundColor: AppColors.accent,
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final callProvider = context.watch<CallProvider>();
    final completedList = callProvider.getFilteredCompletedCalls(_searchQuery);

    return Scaffold(
      appBar: AppBar(
        title: const Text('Completed Calls Archive'),
        actions: [
          IconButton(
            icon: const Icon(Icons.refresh),
            tooltip: 'Refresh',
            onPressed: () => callProvider.fetchCompletedCalls(),
          ),
        ],
      ),
      body: Column(
        children: [
          // Analytics Header Card
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
            color: isDark ? AppColors.darkSurface : Colors.white,
            child: Column(
              children: [
                Row(
                  children: [
                    Container(
                      padding: const EdgeInsets.all(8),
                      decoration: BoxDecoration(
                        color: AppColors.accent.withOpacity(0.15),
                        shape: BoxShape.circle,
                      ),
                      child: const Icon(Icons.check_circle_rounded, color: AppColors.accent, size: 22),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            'Completed Records (${callProvider.completedCalls.length})',
                            style: TextStyle(
                              fontSize: 16,
                              fontWeight: FontWeight.bold,
                              color: isDark ? AppColors.darkTextPrimary : AppColors.lightTextPrimary,
                            ),
                          ),
                          Text(
                            'Calls resolved and archived from active WhatsApp chats',
                            style: TextStyle(
                              fontSize: 12,
                              color: isDark ? AppColors.darkTextSecondary : AppColors.lightTextSecondary,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 12),

                // Search Bar
                TextField(
                  controller: _searchController,
                  decoration: InputDecoration(
                    hintText: 'Search completed calls by client, agent, or requirement...',
                    prefixIcon: const Icon(Icons.search, size: 20),
                    suffixIcon: _searchQuery.isNotEmpty
                        ? IconButton(
                            icon: const Icon(Icons.clear, size: 18),
                            onPressed: () {
                              _searchController.clear();
                              setState(() => _searchQuery = '');
                            },
                          )
                        : null,
                    isDense: true,
                    contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
                  ),
                  onChanged: (val) => setState(() => _searchQuery = val),
                ),
              ],
            ),
          ),
          const Divider(height: 1),

          // Completed Calls List
          Expanded(
            child: callProvider.isLoading
                ? const Center(child: CircularProgressIndicator())
                : completedList.isEmpty
                    ? EmptyStateWidget(
                        icon: Icons.archive_outlined,
                        title: _searchQuery.isNotEmpty ? 'No Matching Calls' : 'No Completed Calls Yet',
                        message: _searchQuery.isNotEmpty
                            ? 'No archived calls found matching "$_searchQuery".'
                            : 'Calls marked as "Completed" will automatically be saved here for record-keeping.',
                      )
                    : ListView.separated(
                        itemCount: completedList.length,
                        separatorBuilder: (_, _) => const Divider(height: 1),
                        itemBuilder: (context, index) {
                          final call = completedList[index];

                          return ListTile(
                            contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
                            leading: Stack(
                              children: [
                                CircleAvatar(
                                  radius: 24,
                                  backgroundColor: AppColors.statusCompleted.withOpacity(0.15),
                                  child: Text(
                                    call.clientName.isNotEmpty
                                        ? call.clientName[0].toUpperCase()
                                        : '?',
                                    style: const TextStyle(
                                      color: AppColors.statusCompleted,
                                      fontWeight: FontWeight.bold,
                                      fontSize: 16,
                                    ),
                                  ),
                                ),
                                const Positioned(
                                  right: 0,
                                  bottom: 0,
                                  child: Icon(
                                    Icons.check_circle,
                                    color: AppColors.statusCompleted,
                                    size: 16,
                                  ),
                                ),
                              ],
                            ),
                            title: Row(
                              mainAxisAlignment: MainAxisAlignment.spaceBetween,
                              children: [
                                Expanded(
                                  child: Text(
                                    call.clientName,
                                    style: TextStyle(
                                      fontWeight: FontWeight.bold,
                                      fontSize: 15,
                                      color: isDark ? AppColors.darkTextPrimary : AppColors.lightTextPrimary,
                                    ),
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                  ),
                                ),
                                PriorityBadge(priority: call.priority, isCompact: true),
                              ],
                            ),
                            subtitle: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                const SizedBox(height: 4),
                                Text(
                                  call.requirement,
                                  maxLines: 2,
                                  overflow: TextOverflow.ellipsis,
                                  style: TextStyle(
                                    fontSize: 13,
                                    color: isDark ? AppColors.darkTextSecondary : AppColors.lightTextSecondary,
                                  ),
                                ),
                                const SizedBox(height: 6),
                                Row(
                                  children: [
                                    Icon(
                                      Icons.person_outline,
                                      size: 12,
                                      color: isDark ? AppColors.darkTextSecondary : AppColors.lightTextSecondary,
                                    ),
                                    const SizedBox(width: 3),
                                    Text(
                                      call.assignedUser,
                                      style: TextStyle(
                                        fontSize: 11,
                                        color: isDark ? AppColors.darkTextSecondary : AppColors.lightTextSecondary,
                                      ),
                                    ),
                                    const SizedBox(width: 12),
                                    Icon(
                                      Icons.event_available_outlined,
                                      size: 12,
                                      color: isDark ? AppColors.darkTextSecondary : AppColors.lightTextSecondary,
                                    ),
                                    const SizedBox(width: 3),
                                    Text(
                                      'Completed ${DateFormatter.formatWhatsAppTime(call.updatedAt)}',
                                      style: TextStyle(
                                        fontSize: 11,
                                        color: isDark ? AppColors.darkTextSecondary : AppColors.lightTextSecondary,
                                      ),
                                    ),
                                  ],
                                ),
                              ],
                            ),
                            trailing: PopupMenuButton<String>(
                              icon: const Icon(Icons.more_vert, size: 20),
                              onSelected: (val) {
                                if (val == 'view') {
                                  Navigator.push(
                                    context,
                                    MaterialPageRoute(
                                      builder: (_) => CallDetailScreen(callId: call.id),
                                    ),
                                  );
                                } else if (val == 'reopen') {
                                  _reopenCall(call);
                                }
                              },
                              itemBuilder: (_) => const [
                                PopupMenuItem(
                                  value: 'view',
                                  child: Row(
                                    children: [
                                      Icon(Icons.visibility_outlined, size: 18),
                                      SizedBox(width: 8),
                                      Text('View Messenger History'),
                                    ],
                                  ),
                                ),
                                PopupMenuItem(
                                  value: 'reopen',
                                  child: Row(
                                    children: [
                                      Icon(Icons.restore_page_outlined, size: 18, color: AppColors.accent),
                                      SizedBox(width: 8),
                                      Text('Reopen to Active Calls', style: TextStyle(color: AppColors.accent)),
                                    ],
                                  ),
                                ),
                              ],
                            ),
                            onTap: () {
                              Navigator.push(
                                context,
                                MaterialPageRoute(
                                  builder: (_) => CallDetailScreen(callId: call.id),
                                ),
                              );
                            },
                          );
                        },
                      ),
          ),
        ],
      ),
    );
  }
}
