import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:timeago/timeago.dart' as timeago;
import '../../models/message.dart';
import '../../services/message_service.dart';
import '../../services/supabase_service.dart';

class MessagesScreen extends StatefulWidget {
  const MessagesScreen({super.key});
  @override
  State<MessagesScreen> createState() => _MessagesScreenState();
}

class _MessagesScreenState extends State<MessagesScreen> {
  List<Conversation> _conversations = [];
  bool _loading = true;

  @override
  void initState() {
    super.initState();
    timeago.setLocaleMessages('fr', timeago.FrMessages());
    _load();
  }

  Future<void> _load() async {
    try {
      final convs = await MessageService.getConversations();
      if (mounted) setState(() { _conversations = convs; _loading = false; });
    } catch (e) {
      if (mounted) setState(() => _loading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final myId = SupabaseService.currentUserId;

    return Scaffold(
      appBar: AppBar(title: const Text('Messages')),
      body: _loading
          ? const Center(child: CircularProgressIndicator())
          : RefreshIndicator(
              onRefresh: _load,
              child: _conversations.isEmpty
                  ? Center(
                      child: Column(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Icon(Icons.chat_bubble_outline, size: 64, color: theme.colorScheme.outline),
                          const SizedBox(height: 12),
                          const Text('Aucune conversation'),
                        ],
                      ),
                    )
                  : ListView.builder(
                      itemCount: _conversations.length,
                      itemBuilder: (ctx, i) {
                        final conv = _conversations[i];
                        // Trouver l'autre participant
                        final other = conv.participants.firstWhere(
                          (p) => p['id'] != myId,
                          orElse: () => conv.participants.isNotEmpty ? conv.participants.first : {},
                        );
                        final otherName = other['name'] ?? 'Inconnu';
                        final otherAvatar = other['avatar'];
                        final trip = conv.trip;

                        return ListTile(
                          leading: CircleAvatar(
                            backgroundImage: otherAvatar != null ? NetworkImage(otherAvatar) : null,
                            child: otherAvatar == null ? Text(otherName.substring(0, 1)) : null,
                          ),
                          title: Text(otherName, style: const TextStyle(fontWeight: FontWeight.bold)),
                          subtitle: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              if (trip != null)
                                Text('${trip['departure_city']} → ${trip['arrival_city']}',
                                    style: theme.textTheme.bodySmall),
                              if (conv.lastMessageAt != null)
                                Text(
                                  timeago.format(DateTime.parse(conv.lastMessageAt!), locale: 'fr'),
                                  style: theme.textTheme.bodySmall,
                                ),
                            ],
                          ),
                          trailing: const Icon(Icons.chevron_right),
                          onTap: () => context.go('/conversations/${conv.id}'),
                        );
                      },
                    ),
            ),
    );
  }
}
