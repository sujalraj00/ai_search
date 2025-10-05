import 'dart:async';

import 'package:ai_search/pages/chat_page.dart';
import 'package:ai_search/services/chat_web_service.dart';
import 'package:ai_search/services/agent_service.dart';
import 'package:ai_search/themes/colors.dart';
import 'package:ai_search/widget/search_bar_button.dart';
import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

class SearchSection extends StatefulWidget {
  const SearchSection({super.key});

  @override
  State<SearchSection> createState() => _SearchSectionState();
}

class _SearchSectionState extends State<SearchSection> {
  final TextEditingController queryController = TextEditingController();
  final ChatWebService chatService = ChatWebService();
  final AgentService agentService = AgentService();
  bool isAgentMode = false;
  StreamSubscription? _agentSubscription;
  bool _isAgentInitializing = false;

  @override
  void initState() {
    super.initState();
    chatService.connect();
  }

  @override
  void dispose() {
    _agentSubscription?.cancel();
    agentService.dispose();
    super.dispose();
  }

  void _toggleAgentMode() {
    if (isAgentMode) {
      _deactivateAgentMode();
    } else {
      _activateAgentMode();
    }
  }

  void _activateAgentMode() async {
    setState(() {
      _isAgentInitializing = true;
    });

    try {
      // Connect to MCP server
      await agentService.initialize();

      // Only listen to agent responses if not already listening
      if (_agentSubscription == null) {
        _agentSubscription = chatService.agentResponseStream.listen((response) {
          // Handle real-time agent responses if needed
          print('Agent response: $response');
        });
      }

      setState(() {
        isAgentMode = true;
      });

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('🤖 Agent mode activated!'),
          backgroundColor: Colors.green,
        ),
      );
    } catch (e) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('❌ Failed to connect to agent: $e'),
          backgroundColor: Colors.red,
        ),
      );
    } finally {
      setState(() {
        _isAgentInitializing = false;
      });
    }
  }

  void _deactivateAgentMode() {
    _agentSubscription?.cancel();
    _agentSubscription = null;
    agentService.dispose();

    setState(() {
      isAgentMode = false;
    });

    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text('🔌 Agent mode deactivated'),
        backgroundColor: Colors.blue,
      ),
    );
  }

  Future<void> _handleSearch() async {
    final query = queryController.text.trim();
    if (query.isEmpty) return;

    if (isAgentMode) {
      // Route to appropriate agent based on query content
      await _handleAgentQuery(query);
    } else {
      // Normal search flow
      ChatWebService().chat(query);
      Navigator.of(context).push(
        MaterialPageRoute(builder: (context) => ChatPage(question: query)),
      );
    }
  }

  Future<void> _handleAgentQuery(String query) async {
    try {
      // Determine if query should use browser agent or MCP tools
      if (_shouldUseBrowserAgent(query)) {
        await _callBrowserAgent(query);
      } else {
        await _callMCPAgent(query);
      }
    } catch (e) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('❌ Agent error: $e'),
          backgroundColor: Colors.red,
        ),
      );
    }
  }

  bool _shouldUseBrowserAgent(String query) {
    final lowerQuery = query.toLowerCase();
    // Use browser agent for web-related tasks
    return lowerQuery.contains('check') ||
        lowerQuery.contains('price') ||
        lowerQuery.contains('compare') ||
        lowerQuery.contains('website') ||
        lowerQuery.contains('online') ||
        lowerQuery.contains('shop') ||
        lowerQuery.contains('store');
  }

  Future<void> _callBrowserAgent(String query) async {
    // Navigate to chat page with browser agent response
    Navigator.of(context).push(
      MaterialPageRoute(
        builder:
            (context) => ChatPage(
              question: query,
              isAgentMode: true,
              agentType: 'browser',
            ),
      ),
    );
  }

  Future<void> _callMCPAgent(String query) async {
    // Navigate to chat page with MCP agent response
    Navigator.of(context).push(
      MaterialPageRoute(
        builder:
            (context) =>
                ChatPage(question: query, isAgentMode: true, agentType: 'mcp'),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.center,
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        Text(
          'Where knowledge begins',
          style: GoogleFonts.ibmPlexMono(
            fontSize: 40,
            fontWeight: FontWeight.w400,
            height: 1.2,
            letterSpacing: -0.5,
          ),
        ),
        const SizedBox(height: 32),
        Container(
          width: 700,
          decoration: BoxDecoration(
            color: AppColors.searchBar,
            borderRadius: BorderRadius.circular(8),
            border: Border.all(color: AppColors.searchBarBorder, width: 1.5),
          ),
          child: Column(
            children: [
              Padding(
                padding: const EdgeInsets.all(16.0),
                child: TextField(
                  controller: queryController,
                  decoration: InputDecoration(
                    hintText: 'Search Anything...',
                    hintStyle: TextStyle(
                      color: AppColors.textGrey,
                      fontSize: 16,
                    ),
                    border: InputBorder.none,
                    isDense: true,
                    contentPadding: EdgeInsets.zero,
                  ),
                ),
              ),
              Padding(
                padding: const EdgeInsets.all(10.0),
                child: Row(
                  children: [
                    SearchBarButton(
                      icon: Icons.auto_awesome_outlined,
                      text: 'Focus',
                      onTap: () {},
                    ),
                    const SizedBox(width: 12),
                    SearchBarButton(
                      icon: Icons.add_circle_outline,
                      text: 'Attach',
                      onTap: () {},
                    ),
                    // Agent button with toggle functionality
                    GestureDetector(
                      onTap: _isAgentInitializing ? null : _toggleAgentMode,
                      child: Container(
                        padding: EdgeInsets.symmetric(
                          horizontal: 12,
                          vertical: 6,
                        ),
                        decoration: BoxDecoration(
                          color:
                              isAgentMode
                                  ? AppColors.submitButton
                                  : AppColors.searchBar,
                          borderRadius: BorderRadius.circular(16),
                          border: Border.all(
                            color:
                                isAgentMode
                                    ? AppColors.submitButton
                                    : AppColors.searchBarBorder,
                          ),
                        ),
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            if (_isAgentInitializing)
                              SizedBox(
                                width: 16,
                                height: 16,
                                child: CircularProgressIndicator(
                                  strokeWidth: 2,
                                  valueColor: AlwaysStoppedAnimation<Color>(
                                    isAgentMode
                                        ? Colors.white
                                        : AppColors.textGrey,
                                  ),
                                ),
                              )
                            else
                              Icon(
                                Icons.handshake,
                                size: 16,
                                color:
                                    isAgentMode
                                        ? Colors.white
                                        : AppColors.textGrey,
                              ),
                            SizedBox(width: 4),
                            Text(
                              'Agent',
                              style: GoogleFonts.ibmPlexMono(
                                fontSize: 12,
                                color:
                                    isAgentMode
                                        ? Colors.white
                                        : AppColors.textGrey,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                    const Spacer(),
                    GestureDetector(
                      onTap: _handleSearch,
                      child: Container(
                        padding: EdgeInsets.all(9),
                        decoration: BoxDecoration(
                          color: AppColors.submitButton,
                          borderRadius: BorderRadius.circular(40),
                        ),
                        child: Icon(
                          Icons.arrow_forward,
                          color: AppColors.background,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }
}
