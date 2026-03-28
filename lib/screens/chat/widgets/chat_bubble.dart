import 'package:flutter/material.dart';
import 'package:flutter_markdown/flutter_markdown.dart';
import 'package:google_fonts/google_fonts.dart';
import '../../../services/chat_api_service.dart';
import '../../../theme/app_theme.dart';

class ChatBubble extends StatelessWidget {
  final ChatMessage message;

  const ChatBubble({Key? key, required this.message}) : super(key: key);

  @override
  Widget build(BuildContext context) {
    bool isUser = message.role == 'user';

    return Container(
      margin: const EdgeInsets.symmetric(vertical: 8.0),
      child: Row(
        mainAxisAlignment:
            isUser ? MainAxisAlignment.end : MainAxisAlignment.start,
        crossAxisAlignment: CrossAxisAlignment.end,
        children: [
          if (!isUser) _buildAvatar(Icons.smart_toy, AppTheme.neonCyan),
          if (!isUser) const SizedBox(width: 8),
          Flexible(
            child: Container(
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: isUser
                    ? AppTheme.cardSurface.withOpacity(0.8)
                    : AppTheme.cardSurface.withOpacity(0.4),
                borderRadius: BorderRadius.only(
                  topLeft: const Radius.circular(20),
                  topRight: const Radius.circular(20),
                  bottomLeft: isUser ? const Radius.circular(20) : Radius.zero,
                  bottomRight: isUser ? Radius.zero : const Radius.circular(20),
                ),
                border: Border.all(
                  color: isUser
                      ? AppTheme.glassBorder
                      : AppTheme.neonCyan.withOpacity(0.2),
                ),
                boxShadow: [
                  if (!isUser)
                    BoxShadow(
                      color: AppTheme.neonCyan.withOpacity(0.05),
                      blurRadius: 10,
                      spreadRadius: 1,
                    )
                ],
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  if (message.type == 'error')
                    Container(
                      margin: const EdgeInsets.only(bottom: 8),
                      padding: const EdgeInsets.all(8),
                      decoration: BoxDecoration(
                        color: Colors.red.withOpacity(0.1),
                        borderRadius: BorderRadius.circular(8),
                      ),
                      child: Text(
                        "SYSTEM ERROR",
                        style: GoogleFonts.jetBrainsMono(
                          color: Colors.redAccent,
                          fontWeight: FontWeight.bold,
                          fontSize: 10,
                        ),
                      ),
                    ),
                  
                  MarkdownBody(
                    data: message.content,
                    styleSheet: MarkdownStyleSheet(
                      p: GoogleFonts.inter(
                        color: Colors.white,
                        fontSize: 14,
                        height: 1.5,
                      ),
                      code: GoogleFonts.jetBrainsMono(
                        backgroundColor: Colors.black45,
                        color: AppTheme.neonCyan,
                        fontSize: 12,
                      ),
                      codeblockDecoration: BoxDecoration(
                        color: Colors.black54,
                        borderRadius: BorderRadius.circular(8),
                        border: Border.all(color: AppTheme.glassBorder),
                      ),
                    ),
                  ),

                  if (message.type == 'tool_call' && message.tool == 'auditContract')
                    _buildAuditWidget(message.data),
                    
                  if (message.type == 'tool_call' && message.tool == 'generateContract')
                    _buildGenerateWidget(message.data),
                ],
              ),
            ),
          ),
          if (isUser) const SizedBox(width: 8),
          if (isUser) _buildAvatar(Icons.person, AppTheme.textSecondary),
        ],
      ),
    );
  }

  Widget _buildAvatar(IconData icon, Color color) {
    return Container(
      width: 32,
      height: 32,
      decoration: BoxDecoration(
        color: AppTheme.bgPrimary,
        shape: BoxShape.circle,
        border: Border.all(color: color.withOpacity(0.5)),
        boxShadow: [
          BoxShadow(
            color: color.withOpacity(0.2),
            blurRadius: 5,
          )
        ],
      ),
      child: Icon(icon, color: color, size: 16),
    );
  }

  Widget _buildAuditWidget(Map<String, dynamic>? data) {
    if (data == null || data['categories'] == null) return const SizedBox();

    return Container(
      margin: const EdgeInsets.only(top: 12),
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: Colors.black26,
        borderRadius: BorderRadius.circular(12),
        border: Border(left: BorderSide(color: AppTheme.neonGreen, width: 3)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const Icon(Icons.security, color: AppTheme.neonGreen, size: 16),
              const SizedBox(width: 8),
              Text(
                "Security Audit: ${data['overallScore']}/100",
                style: GoogleFonts.spaceGrotesk(
                  color: AppTheme.neonGreen,
                  fontWeight: FontWeight.bold,
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          Text(
            data['summary'] ?? '',
            style: GoogleFonts.inter(color: AppTheme.textSecondary, fontSize: 12),
            maxLines: 2,
            overflow: TextOverflow.ellipsis,
          )
        ],
      ),
    );
  }

  Widget _buildGenerateWidget(Map<String, dynamic>? data) {
    return Container(
      margin: const EdgeInsets.only(top: 12),
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: Colors.black26,
        borderRadius: BorderRadius.circular(12),
        border: Border(left: BorderSide(color: AppTheme.neonPurple, width: 3)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const Icon(Icons.code, color: AppTheme.neonPurple, size: 16),
              const SizedBox(width: 8),
              Text(
                "Contract Generated",
                style: GoogleFonts.spaceGrotesk(
                  color: AppTheme.neonPurple,
                  fontWeight: FontWeight.bold,
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          Text(
            "The generated contract has been auto-saved to your history.",
            style: GoogleFonts.inter(color: AppTheme.textSecondary, fontSize: 12),
          ),
        ],
      ),
    );
  }
}
