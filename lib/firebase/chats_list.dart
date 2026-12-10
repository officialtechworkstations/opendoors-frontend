import 'dart:convert';


import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:material_ui/material_ui.dart';
import 'package:get/get.dart';
import 'package:opendoors/Api/config.dart';
import 'package:opendoors/Api/data_store.dart';
import 'package:opendoors/firebase/chat_screen.dart';
import 'package:opendoors/firebase/chat_service.dart';
import 'package:opendoors/model/fontfamily_model.dart';
import 'package:opendoors/utils/Dark_lightmode.dart';
import 'package:intl/intl.dart';
import 'package:provider/provider.dart';
import 'package:opendoors/utils/fast_spinner.dart';

class ChatList extends StatefulWidget {
  const ChatList({super.key});

  @override
  State<ChatList> createState() => _ChatListState();
}

class _ChatListState extends State<ChatList> {
  late ColorNotifire notifire;
  final TextEditingController searchController = TextEditingController();

  // ── Search state ─────────────────────────────────────────────────────────────
  // Keyed by uid → physically impossible to get duplicates.
  final Map<String, Map<String, dynamic>> _chatItemsMap = {};
  final Map<String, Future<DocumentSnapshot>> _userProfiles = {};
  List<Map<String, dynamic>> _searchResults = [];

  final ChatServices _chatServices = ChatServices();

  @override
  void dispose() {
    searchController.dispose();
    super.dispose();
  }

  // ── Helpers ──────────────────────────────────────────────────────────────────

  /// Safely formats a Firestore [Timestamp] (or null) as "hh:mm a".
  String _formatTimestamp(dynamic ts) {
    if (ts == null) return '';
    try {
      final Timestamp stamp = ts as Timestamp;
      return DateFormat('hh:mm a').format(
        DateTime.fromMicrosecondsSinceEpoch(stamp.microsecondsSinceEpoch),
      );
    } catch (_) {
      return '';
    }
  }

  // ── Build ─────────────────────────────────────────────────────────────────────

  @override
  Widget build(BuildContext context) {
    notifire = Provider.of<ColorNotifire>(context, listen: true);
    return Scaffold(
      backgroundColor: notifire.getbgcolor,
      appBar: AppBar(
        backgroundColor: notifire.getbgcolor,
        centerTitle: true,
        elevation: 0,
        leading: BackButton(
          color: notifire.getwhiteblackcolor,
          onPressed: () => Get.back(),
        ),
        title: Text(
          'Chats',
          style: TextStyle(
            fontFamily: FontFamily.gilroyBold,
            fontSize: 18,
            color: notifire.getwhiteblackcolor,
          ),
        ),
      ),
      body: Column(
        children: [
          // ── Search bar ─────────────────────────────────────────────────────
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 15),
            child: TextField(
              style: TextStyle(
                color: notifire.getwhiteblackcolor,
                fontFamily: FontFamily.gilroyMedium,
                fontSize: 16,
              ),
              controller: searchController,
              decoration: InputDecoration(
                contentPadding: const EdgeInsets.all(15),
                isDense: true,
                hintStyle: TextStyle(color: notifire.getgreycolor),
                hintText: 'Search..',
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(10),
                  borderSide: BorderSide(color: notifire.getborderColor),
                ),
                enabledBorder: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(10),
                  borderSide: BorderSide(color: notifire.getborderColor),
                ),
                focusedBorder: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(10),
                  borderSide: BorderSide(color: notifire.getborderColor),
                ),
                disabledBorder: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(10),
                  borderSide: BorderSide(color: notifire.getborderColor),
                ),
                errorBorder: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(10),
                  borderSide: BorderSide(color: notifire.getborderColor),
                ),
              ),
              onChanged: (s) {
                setState(() {
                  if (s.isEmpty) {
                    _searchResults = [];
                  } else {
                    _searchResults = _chatItemsMap.values
                        .where((item) => item['name']
                            .toString()
                            .toLowerCase()
                            .contains(s.toLowerCase()))
                        .toList();
                  }
                });
              },
            ),
          ),

          // ── List area ──────────────────────────────────────────────────────
          if (searchController.text.isEmpty)
            Expanded(child: _buildUserList())
          else if (_searchResults.isEmpty)
            Expanded(
              child: Center(
                child: Text(
                  'User Not Found',
                  style: TextStyle(
                    fontFamily: FontFamily.gilroyMedium,
                    color: notifire.getwhiteblackcolor,
                  ),
                ),
              ),
            )
          else
            Expanded(
              child: ListView.builder(
                padding: const EdgeInsets.symmetric(vertical: 8),
                itemCount: _searchResults.length,
                itemBuilder: (context, index) {
                  final item = _searchResults[index];
                  return _buildChatTile(
                    uid: item['uid'] as String,
                    name: item['name'] as String,
                    proPic: item['image'] as String,
                    lastMessage: item['message'] as String,
                    lastTimestamp: item['timestamp'] as Timestamp?,
                    isUnread: item['isUnread'] as bool? ?? false,
                  );
                },
              ),
            ),
        ],
      ),
    );
  }

  Widget _buildBackgroundStreamer(String currentUserId) {
    return StreamBuilder<QuerySnapshot>(
      stream: _chatServices.getUserChats(userId: currentUserId),
      builder: (context, snapshot) {
        if (!snapshot.hasData) return const SizedBox.shrink();
        final docs = snapshot.data!.docs;
        final participants = <String>{};
        for (final doc in docs) {
          final data = doc.data()! as Map<String, dynamic>;
          final roomParticipants = data['participants'];
          if (roomParticipants is List) {
            participants.addAll(
              roomParticipants.map((participant) => participant.toString()),
            );
          }
        }
        participants.remove(currentUserId);
        WidgetsBinding.instance.addPostFrameCallback((_) {
          if (!mounted) return;
          final staleIds =
              _chatItemsMap.keys.where((id) => !participants.contains(id));
          if (staleIds.isNotEmpty) {
            for (final id in staleIds) {
              _chatItemsMap.remove(id);
            }
            setState(() {});
          }
        });

        return Column(
          children: docs.map<Widget>((doc) {
            final room = doc.data()! as Map<String, dynamic>;
            final participants = room['participants'];
            if (participants is! List) {
              return const SizedBox.shrink();
            }
            final otherUserId = participants
                .map((participant) => participant.toString())
                .firstWhere(
                  (participant) => participant != currentUserId,
                  orElse: () => '',
                );
            if (otherUserId.isEmpty) return const SizedBox.shrink();

            return FutureBuilder<DocumentSnapshot>(
              future: _userProfiles.putIfAbsent(
                otherUserId,
                () => FirebaseFirestore.instance
                    .collection('opendoors_users')
                    .doc(otherUserId)
                    .get(),
              ),
              builder: (context, userSnapshot) {
                if (!userSnapshot.hasData || !userSnapshot.data!.exists) {
                  return const SizedBox.shrink();
                }
                final user = userSnapshot.data!.data() as Map<String, dynamic>?;
                if (user == null) return const SizedBox.shrink();
                return StreamBuilder<QuerySnapshot>(
                  stream: _chatServices.getLastMessage(
                    userId: otherUserId,
                    otherUserId: currentUserId,
                  ),
                  builder: (context, messageSnapshot) {
                    if (!messageSnapshot.hasData ||
                        messageSnapshot.data!.docs.isEmpty) {
                      return const SizedBox.shrink();
                    }
                    final message = messageSnapshot.data!.docs.first.data()
                        as Map<String, dynamic>;
                    final timestamp = message['timestamp'] as Timestamp?;
                    final isUnread = message['reciverId']?.toString() ==
                            currentUserId &&
                        message['isRead'] == false;
                    final name = user['name']?.toString() ?? 'Unknown';
                    final image = user['pro_pic']?.toString() ?? 'null';
                    final text = message['message']?.toString() ?? '';

                    WidgetsBinding.instance.addPostFrameCallback((_) {
                      if (!mounted) return;
                      final current = _chatItemsMap[otherUserId];
                      if (current != null &&
                          current['message'] == text &&
                          current['timestamp'] == timestamp &&
                          current['name'] == name &&
                          current['image'] == image &&
                          current['isUnread'] == isUnread) {
                        return;
                      }
                      _chatItemsMap[otherUserId] = {
                        'name': name,
                        'image': image,
                        'uid': otherUserId,
                        'message': text,
                        'timestamp': timestamp,
                        'isUnread': isUnread,
                      };
                      setState(() {});
                    });
                    return const SizedBox.shrink();
                  },
                );
              },
            );
          }).toList(),
        );
      },
    );
  }

  Widget _buildUserList() {
    // Guard: if the user session hasn't loaded yet, show a spinner.
    final rawId = getData.read('UserLogin')?['id'];
    if (rawId == null) {
      return const Center(child: FastSpinner());
    }
    final String currentUserId = rawId.toString();

    final activeChats = _chatItemsMap.values.toList();
    activeChats.sort((a, b) {
      final t1 = a['timestamp'] as Timestamp?;
      final t2 = b['timestamp'] as Timestamp?;
      if (t1 == null && t2 == null) return 0;
      if (t1 == null) return 1;
      if (t2 == null) return -1;
      return t2.compareTo(t1);
    });

    return Stack(
      children: [
        Offstage(
          offstage: true,
          child: SingleChildScrollView(
            child: _buildBackgroundStreamer(currentUserId),
          ),
        ),
        activeChats.isEmpty
            ? Center(
                child: Text(
                  'No conversations yet',
                  style: TextStyle(
                    fontSize: 18,
                    color: notifire.getwhiteblackcolor,
                    fontFamily: FontFamily.gilroyBold,
                  ),
                ),
              )
            : ListView.builder(
                padding: const EdgeInsets.symmetric(vertical: 8),
                itemCount: activeChats.length,
                itemBuilder: (context, index) {
                  final item = activeChats[index];
                  return _buildChatTile(
                    uid: item['uid'] as String,
                    name: item['name'] as String,
                    proPic: item['image'] as String,
                    lastMessage: item['message'] as String,
                    lastTimestamp: item['timestamp'] as Timestamp?,
                    isUnread: item['isUnread'] as bool? ?? false,
                  );
                },
              ),
      ],
    );
  }

  String _getDisplayMessage(String message) {
    if (message.startsWith('{') && message.endsWith('}')) {
      try {
        final parsed = jsonDecode(message);
        if (parsed is Map<String, dynamic> && parsed['type'] == 'property') {
          final title = parsed['title'] ?? '';
          return 'Inquiry: $title';
        }
      } catch (_) {}
    }
    return message;
  }

  Widget _buildChatTile({
    required String uid,
    required String name,
    required String proPic,
    required String lastMessage,
    required Timestamp? lastTimestamp,
    required bool isUnread,
  }) {
    final String timeStr = _formatTimestamp(lastTimestamp);
    return ListTile(
      onTap: () {
        Get.to(ChatPage(
          proPic: proPic,
          resiverUserId: uid,
          resiverUseremail: name,
        ));
      },
      leading: (proPic == 'null' || proPic.isEmpty)
          ? const CircleAvatar(
              backgroundColor: Colors.transparent,
              radius: 25,
              backgroundImage: AssetImage('assets/images/profile-default.png'))
          : CircleAvatar(
              backgroundColor: Colors.transparent,
              radius: 25,
              onBackgroundImageError: (_, __) {},
              backgroundImage: NetworkImage('${Config.imageUrl}$proPic')),
      title: Text(
        name,
        style: TextStyle(
          color: notifire.getwhiteblackcolor,
          fontFamily: FontFamily.gilroyMedium,
        ),
      ),
      subtitle: Text(
        _getDisplayMessage(lastMessage),
        maxLines: 1,
        overflow: TextOverflow.ellipsis,
        style: TextStyle(
          fontSize: 14,
          color: notifire.getwhiteblackcolor,
          fontFamily: isUnread ? FontFamily.gilroyBold : FontFamily.gilroyLight,
          fontWeight: isUnread ? FontWeight.bold : FontWeight.normal,
        ),
      ),
      trailing: timeStr.isNotEmpty
          ? Text(
              timeStr,
              style: TextStyle(
                fontSize: 10,
                color: notifire.getwhiteblackcolor,
                fontFamily:
                    isUnread ? FontFamily.gilroyBold : FontFamily.gilroyLight,
                fontWeight: isUnread ? FontWeight.bold : FontWeight.normal,
              ),
            )
          : null,
    );
  }
}
