import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import '../services/nlp_service.dart';
import '../services/database_service.dart';
import '../theme/app_theme.dart';
import 'package:google_generative_ai/google_generative_ai.dart';

class ChatScreen extends StatefulWidget {
  const ChatScreen({super.key});

  @override
  State<ChatScreen> createState() => _ChatScreenState();
}

class _ChatScreenState extends State<ChatScreen> {
  final TextEditingController _controller = TextEditingController();
  final ScrollController _scrollController = ScrollController();
  
  String? _currentChatId;
  bool _isTyping = false;
  bool _isInitializing = true;

  final NLPService _nlpService = NLPService();
  final DatabaseService _dbService = DatabaseService();

  @override
  void initState() {
    super.initState();
    _loadOrCreateSession();
  }

  Future<void> _loadOrCreateSession() async {
    try {
      final sessions = await _dbService.getChatSessions().first;
      if (sessions.docs.isNotEmpty) {
        // Since we added orderBy('updatedAt') in DatabaseService, 
        // the first one is now the most recently used.
        final chatId = sessions.docs.first.id;
        _switchSession(chatId);
      } else {
        await _startNewSession();
      }
    } catch (e) {
      await _startNewSession();
    }
  }

  void _switchSession(String chatId) async {
    setState(() {
      _isInitializing = true;
      _currentChatId = chatId;
    });
    await _syncHistoryToAI(chatId);
    if (mounted) {
      setState(() {
        _isInitializing = false;
      });
    }
  }

  Future<void> _syncHistoryToAI(String chatId) async {
    try {
      // Get the last 20 messages for context
      final messagesSnapshot = await _dbService.getChatMessages(chatId).first;
      final List<Content> history = [];
      
      // Messages are ordered by timestamp descending in getChatMessages, 
      // but ChatSession expects them in chronological order.
      final docs = messagesSnapshot.docs.reversed.toList();
      
      for (var doc in docs) {
        final data = doc.data() as Map<String, dynamic>;
        final text = data['text'] as String? ?? '';
        final sender = data['sender'] as String? ?? 'bot';
        
        if (sender == 'user') {
          history.add(Content.text(text));
        } else {
          history.add(Content.model([TextPart(text)]));
        }
      }
      
      _nlpService.initChatWithHistory(history);
    } catch (e) {
      print("Error syncing history: $e");
    }
  }

  Future<void> _startNewSession() async {
    const greeting = "Hello! I am SereneU, your AI companion. How are you feeling today?";
    _nlpService.resetConversation();
    final id = await _dbService.createChatSession("Mental Wellness Chat");
    await _dbService.saveChatMessage(id, greeting, 'bot');
    if (mounted) {
      setState(() {
        _currentChatId = id;
        _isInitializing = false;
      });
    }
  }

  void _scrollToBottom() {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (_scrollController.hasClients) {
        _scrollController.animateTo(
          0,
          duration: const Duration(milliseconds: 300),
          curve: Curves.easeOut,
        );
      }
    });
  }

  void _handleSend() async {
    if (_controller.text.trim().isEmpty || _currentChatId == null) return;

    final text = _controller.text.trim();
    final chatId = _currentChatId!;
    _controller.clear();

    // Save user message
    await _dbService.saveChatMessage(chatId, text, 'user');

    setState(() => _isTyping = true);
    _scrollToBottom();

    // Get AI response
    final result = await _nlpService.processMessage(text);

    if (!mounted) return;

    // Save bot response
    await _dbService.saveChatMessage(chatId, result['text'], 'bot');

    setState(() => _isTyping = false);

    if (result['show_modal'] == true) {
      await _dbService.logCrisisEvent(text);
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text("Counselor has been alerted immediately via Email/SMS."),
            backgroundColor: AppTheme.dangerColor,
            duration: Duration(seconds: 5),
          ),
        );
      }
      _showCrisisModal();
    }

    _scrollToBottom();
  }

  void _showCrisisModal() {
    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (ctx) => AlertDialog(
        backgroundColor: AppTheme.surfaceColor,
        title: const Text("Emergency Support", style: TextStyle(color: Colors.white)),
        content: const Text(
            "If you are in Malaysia and need immediate support:\n\nMalaysia Center One\nPhone: +603-27806803 / +6017-6133039\nEmail: admin@mmha.org.my\nHours: Mon-Fri, 9am-5pm\n\nTalian HEAL: 15555\n\nYou deserve help. Please reach out.",
            style: TextStyle(color: Colors.white70)),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: const Text("OK", style: TextStyle(color: AppTheme.primaryColor)),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppTheme.bgColor,
      appBar: AppBar(
        title: const Text("SereneU AI Companion"),
        backgroundColor: AppTheme.surfaceColor,
        elevation: 0,
        actions: [
          IconButton(
            icon: const Icon(Icons.refresh, size: 20),
            onPressed: _startNewSession,
            tooltip: "Start New Chat",
          ),
        ],
      ),
      drawer: _buildDrawer(),
      body: _isInitializing 
        ? const Center(child: CircularProgressIndicator(color: AppTheme.primaryColor))
        : Column(
            children: [
              Expanded(
                child: StreamBuilder<QuerySnapshot>(
                  stream: _dbService.getChatMessages(_currentChatId!),
                  builder: (context, snapshot) {
                    if (!snapshot.hasData) return const Center(child: CircularProgressIndicator());
                    final docs = snapshot.data!.docs;

                    return ListView.builder(
                      controller: _scrollController,
                      padding: const EdgeInsets.all(16),
                      reverse: true,
                      itemCount: docs.length + (_isTyping ? 1 : 0),
                      itemBuilder: (context, index) {
                        if (index == 0 && _isTyping) {
                          return _buildBubble("...", false);
                        }
                        
                        final docIndex = _isTyping ? index - 1 : index;
                        final data = docs[docIndex].data() as Map<String, dynamic>;
                        final isUser = data['sender'] == 'user';
                        
                        return _buildBubble(data['text'], isUser);
                      },
                    );
                  },
                ),
              ),
              _buildInputArea(),
            ],
          ),
    );
  }

  Widget _buildBubble(String text, bool isUser) {
    return Align(
      alignment: isUser ? Alignment.centerRight : Alignment.centerLeft,
      child: Container(
        margin: const EdgeInsets.symmetric(vertical: 4),
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
        constraints: BoxConstraints(
          maxWidth: MediaQuery.of(context).size.width * 0.75,
        ),
        decoration: BoxDecoration(
          color: isUser ? AppTheme.primaryColor.withValues(alpha: 0.2) : AppTheme.surfaceColor,
          borderRadius: BorderRadius.circular(20).copyWith(
            bottomRight: isUser ? const Radius.circular(4) : null,
            bottomLeft: !isUser ? const Radius.circular(4) : null,
          ),
          border: Border.all(
            color: isUser ? AppTheme.primaryColor.withValues(alpha: 0.5) : Colors.white10,
          ),
        ),
        child: Text(
          text,
          style: const TextStyle(color: Colors.white, fontSize: 14),
        ),
      ),
    );
  }

  Widget _buildDrawer() {
    return Drawer(
      backgroundColor: AppTheme.bgColor,
      child: Column(
        children: [
          DrawerHeader(
            decoration: const BoxDecoration(color: AppTheme.surfaceColor),
            child: Center(
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  const Icon(Icons.history, color: AppTheme.primaryColor, size: 40),
                  const SizedBox(height: 12),
                  const Text("Chat History", style: TextStyle(color: Colors.white, fontSize: 18, fontWeight: FontWeight.bold)),
                ],
              ),
            ),
          ),
          Expanded(
            child: StreamBuilder<QuerySnapshot>(
              stream: _dbService.getChatSessions(),
              builder: (context, snapshot) {
                if (snapshot.hasError) {
                  return Center(
                    child: Padding(
                      padding: const EdgeInsets.all(16.0),
                      child: Text("Error: ${snapshot.error}", style: const TextStyle(color: Colors.red, fontSize: 12)),
                    ),
                  );
                }
                if (!snapshot.hasData) return const Center(child: CircularProgressIndicator());
                
                // Sort in memory to avoid needing a Firestore composite index
                final docs = snapshot.data!.docs.toList();
                docs.sort((a, b) {
                  final aData = a.data() as Map<String, dynamic>;
                  final bData = b.data() as Map<String, dynamic>;
                  final aTime = aData['updatedAt'] as Timestamp?;
                  final bTime = bData['updatedAt'] as Timestamp?;
                  if (aTime == null) return 1;
                  if (bTime == null) return -1;
                  return bTime.compareTo(aTime);
                });

                if (docs.isEmpty) return const Center(child: Text("No history yet", style: TextStyle(color: Colors.grey)));

                return ListView.builder(
                  padding: EdgeInsets.zero,
                  itemCount: docs.length,
                  itemBuilder: (context, index) {
                    final data = docs[index].data() as Map<String, dynamic>;
                    final isSelected = docs[index].id == _currentChatId;
                    
                    return ListTile(
                      leading: Icon(Icons.chat_bubble_outline, color: isSelected ? AppTheme.primaryColor : Colors.grey, size: 20),
                      title: Text(
                        data['title'] ?? 'Mental Wellness Chat',
                        style: TextStyle(
                          color: isSelected ? Colors.white : Colors.grey[400],
                          fontSize: 14,
                          fontWeight: isSelected ? FontWeight.bold : FontWeight.normal,
                        ),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                      subtitle: Text(
                        data['lastMessage'] ?? 'No messages',
                        style: TextStyle(color: Colors.grey[600], fontSize: 11),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                      selected: isSelected,
                      onTap: () {
                        Navigator.pop(context); // Close drawer
                        if (!isSelected) {
                          _switchSession(docs[index].id);
                        }
                      },
                    );
                  },
                );
              },
            ),
          ),
          Padding(
            padding: const EdgeInsets.all(16.0),
            child: ElevatedButton.icon(
              onPressed: () {
                Navigator.pop(context);
                _startNewSession();
              },
              icon: const Icon(Icons.add, color: Colors.white),
              label: const Text(
                "New Chat",
                style: TextStyle(
                  fontWeight: FontWeight.bold,
                  fontSize: 16,
                  color: Colors.white,
                ),
              ),
              style: ElevatedButton.styleFrom(
                backgroundColor: AppTheme.primaryColor,
                foregroundColor: Colors.white,
                minimumSize: const Size(double.infinity, 50),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(25),
                ),
                elevation: 2,
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildInputArea() {
    return Container(
      padding: const EdgeInsets.fromLTRB(16, 8, 16, 24),
      decoration: BoxDecoration(
        color: AppTheme.surfaceColor,
        boxShadow: [
          BoxShadow(color: Colors.black.withValues(alpha: 0.2), blurRadius: 10, offset: const Offset(0, -2))
        ],
      ),
      child: Row(
        children: [
          Expanded(
            child: TextField(
              controller: _controller,
              style: const TextStyle(color: Colors.white),
              decoration: InputDecoration(
                hintText: "Type a message...",
                hintStyle: TextStyle(color: Colors.white.withValues(alpha: 0.3)),
                filled: true,
                fillColor: AppTheme.bgColor,
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(24),
                  borderSide: BorderSide.none,
                ),
                contentPadding: const EdgeInsets.symmetric(horizontal: 20, vertical: 12),
              ),
              onSubmitted: (_) => _handleSend(),
            ),
          ),
          const SizedBox(width: 8),
          CircleAvatar(
            backgroundColor: AppTheme.primaryColor,
            child: IconButton(
              icon: const Icon(Icons.send, color: Colors.white, size: 20),
              onPressed: _handleSend,
            ),
          ),
        ],
      ),
    );
  }
}
