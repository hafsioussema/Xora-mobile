import 'dart:ui';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:lucide_icons/lucide_icons.dart';
import 'package:url_launcher/url_launcher.dart';
import '../../../theme/app_theme.dart';
import '../../../widgets/animated_background.dart';
import '../models/marketplace_models.dart';

class NftDetailScreen extends StatelessWidget {
  final LiveNFTListing listing;

  const NftDetailScreen({Key? key, required this.listing}) : super(key: key);

  String _sourceLabel(String source) {
    switch (source.toLowerCase()) {
      case 'opensea': return 'OpenSea';
      case 'magiceden': return 'Magic Eden';
      case 'hedera': return 'Hedera';
      default: return source;
    }
  }

  Color _sourceColor(String source) {
    switch (source.toLowerCase()) {
      case 'opensea': return const Color(0xFF2081E2);
      case 'magiceden': return AppTheme.neonMagenta;
      case 'hedera': return AppTheme.neonGreen;
      default: return AppTheme.neonPurple;
    }
  }

  Color _chainColor(String chain) {
    switch (chain.toLowerCase()) {
      case 'ethereum': return const Color(0xFF627EEA);
      case 'solana': return const Color(0xFF9945FF);
      case 'polygon': return const Color(0xFF8247E5);
      case 'hedera': return AppTheme.neonGreen;
      default: return AppTheme.neonCyan;
    }
  }

  Future<void> _openUrl(String url) async {
    final uri = Uri.parse(url);
    if (await canLaunchUrl(uri)) {
      await launchUrl(uri, mode: LaunchMode.externalApplication);
    }
  }

  void _copyToClipboard(BuildContext context, String text) {
    Clipboard.setData(ClipboardData(text: text));
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text('Copied: $text', style: GoogleFonts.inter(fontSize: 12)),
        backgroundColor: AppTheme.bgTertiary,
        behavior: SnackBarBehavior.floating,
        duration: const Duration(seconds: 2),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final sourceLabel = _sourceLabel(listing.source);
    final sourceColor = _sourceColor(listing.source);
    final chainColor = _chainColor(listing.blockchain);

    return Scaffold(
      backgroundColor: Colors.transparent,
      extendBodyBehindAppBar: true,
      appBar: AppBar(
        backgroundColor: AppTheme.bgPrimary.withOpacity(0.7),
        elevation: 0,
        flexibleSpace: ClipRRect(
          child: BackdropFilter(
            filter: ImageFilter.blur(sigmaX: 10, sigmaY: 10),
            child: Container(color: Colors.transparent),
          ),
        ),
        leading: IconButton(
          icon: const Icon(LucideIcons.arrowLeft, color: Colors.white),
          onPressed: () => Navigator.pop(context),
        ),
        title: Text(
          'NFT DETAILS',
          style: GoogleFonts.spaceGrotesk(
            color: Colors.white,
            fontWeight: FontWeight.bold,
            fontSize: 18,
            letterSpacing: 2.0,
          ),
        ),
        centerTitle: true,
      ),
      body: Stack(
        children: [
          const AnimatedBackground(),
          SafeArea(
            child: SingleChildScrollView(
              padding: const EdgeInsets.symmetric(horizontal: 16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const SizedBox(height: 8),

                  // ── Source Banner ──
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
                    decoration: BoxDecoration(
                      color: sourceColor.withOpacity(0.1),
                      borderRadius: BorderRadius.circular(12),
                      border: Border.all(color: sourceColor.withOpacity(0.3)),
                    ),
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Row(
                          children: [
                            Container(
                              width: 8, height: 8,
                              decoration: BoxDecoration(
                                color: AppTheme.neonGreen,
                                shape: BoxShape.circle,
                                boxShadow: [BoxShadow(color: AppTheme.neonGreen.withOpacity(0.5), blurRadius: 4)],
                              ),
                            ),
                            const SizedBox(width: 8),
                            Text(
                              'Live from $sourceLabel',
                              style: GoogleFonts.inter(color: sourceColor, fontSize: 13, fontWeight: FontWeight.w600),
                            ),
                          ],
                        ),
                        if (listing.id.isNotEmpty)
                          GestureDetector(
                            onTap: () {
                              if (listing.id.contains('opensea')) {
                                _openUrl('https://opensea.io/assets/${listing.blockchain}/${listing.contractAddress}/${listing.tokenId}');
                              } else if (listing.id.contains('me-')) {
                                _openUrl('https://magiceden.io/item-details/${listing.tokenId}');
                              } else if (listing.id.contains('hedera')) {
                                _openUrl('https://hashscan.io/mainnet/token/${listing.contractAddress}/${listing.tokenId}');
                              }
                            },
                            child: Row(
                              children: [
                                Text(
                                  'View on ',
                                  style: GoogleFonts.inter(color: AppTheme.textTertiary, fontSize: 12),
                                ),
                                Text(
                                  sourceLabel,
                                  style: GoogleFonts.inter(color: sourceColor, fontSize: 12, fontWeight: FontWeight.bold),
                                ),
                                const SizedBox(width: 4),
                                Icon(LucideIcons.externalLink, color: sourceColor, size: 12),
                              ],
                            ),
                          ),
                      ],
                    ),
                  ),

                  const SizedBox(height: 16),

                  // ── NFT Image ──
                  Container(
                    width: double.infinity,
                    height: 360,
                    decoration: BoxDecoration(
                      color: AppTheme.glassBg,
                      borderRadius: BorderRadius.circular(20),
                      border: Border.all(color: AppTheme.glassBorder),
                    ),
                    clipBehavior: Clip.antiAlias,
                    child: listing.imageUrl.isNotEmpty
                        ? Image.network(
                            listing.imageUrl,
                            fit: BoxFit.cover,
                            errorBuilder: (_, __, ___) => _imagePlaceholder(),
                            loadingBuilder: (context, child, loadingProgress) {
                              if (loadingProgress == null) return child;
                              return Center(
                                child: CircularProgressIndicator(
                                  value: loadingProgress.expectedTotalBytes != null
                                      ? loadingProgress.cumulativeBytesLoaded / loadingProgress.expectedTotalBytes!
                                      : null,
                                  color: AppTheme.neonCyan,
                                  strokeWidth: 2,
                                ),
                              );
                            },
                          )
                        : _imagePlaceholder(),
                  ),

                  const SizedBox(height: 20),

                  // ── Badges ──
                  Row(
                    children: [
                      _buildBadge(listing.blockchain.toUpperCase(), chainColor),
                      const SizedBox(width: 8),
                      _buildBadge(sourceLabel.toUpperCase(), sourceColor),
                    ],
                  ),

                  const SizedBox(height: 12),

                  // ── NFT Name ──
                  Text(
                    listing.name,
                    style: GoogleFonts.spaceGrotesk(
                      color: Colors.white,
                      fontSize: 28,
                      fontWeight: FontWeight.bold,
                    ),
                  ),

                  if (listing.description.isNotEmpty) ...[
                    const SizedBox(height: 8),
                    Text(
                      listing.description,
                      style: GoogleFonts.inter(color: AppTheme.textSecondary, fontSize: 14, height: 1.5),
                      maxLines: 3,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ],

                  const SizedBox(height: 24),

                  // ── Price Card ──
                  Container(
                    width: double.infinity,
                    padding: const EdgeInsets.all(20),
                    decoration: BoxDecoration(
                      color: AppTheme.glassBg,
                      borderRadius: BorderRadius.circular(16),
                      border: Border.all(color: AppTheme.glassBorder),
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'LISTED PRICE',
                          style: GoogleFonts.jetBrainsMono(
                            color: AppTheme.textTertiary,
                            fontSize: 11,
                            fontWeight: FontWeight.bold,
                            letterSpacing: 1.5,
                          ),
                        ),
                        const SizedBox(height: 8),
                        Row(
                          crossAxisAlignment: CrossAxisAlignment.baseline,
                          textBaseline: TextBaseline.alphabetic,
                          children: [
                            Text(
                              listing.price.toString(),
                              style: GoogleFonts.spaceGrotesk(
                                color: Colors.white,
                                fontSize: 32,
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                            const SizedBox(width: 8),
                            Text(
                              listing.currency,
                              style: GoogleFonts.inter(
                                color: AppTheme.textSecondary,
                                fontSize: 18,
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 16),

                        // Buttons Row
                        Row(
                          children: [
                            // BUY NOW
                            Expanded(
                              flex: 2,
                              child: Container(
                                height: 48,
                                decoration: BoxDecoration(
                                  gradient: const LinearGradient(
                                    colors: [AppTheme.neonCyan, Color(0xFF7C3AED)],
                                  ),
                                  borderRadius: BorderRadius.circular(12),
                                  boxShadow: [
                                    BoxShadow(
                                      color: AppTheme.neonCyan.withOpacity(0.3),
                                      blurRadius: 12,
                                      offset: const Offset(0, 4),
                                    ),
                                  ],
                                ),
                                child: ElevatedButton.icon(
                                  onPressed: () {
                                    // Open external marketplace URL
                                    if (listing.id.contains('opensea')) {
                                      _openUrl('https://opensea.io/assets/${listing.blockchain}/${listing.contractAddress}/${listing.tokenId}');
                                    } else if (listing.id.contains('me-')) {
                                      _openUrl('https://magiceden.io/item-details/${listing.tokenId}');
                                    } else if (listing.id.contains('hedera')) {
                                      _openUrl('https://hashscan.io/mainnet/token/${listing.contractAddress}/${listing.tokenId}');
                                    }
                                  },
                                  icon: const Icon(LucideIcons.shoppingCart, size: 18),
                                  label: Text(
                                    'BUY NOW',
                                    style: GoogleFonts.spaceGrotesk(fontWeight: FontWeight.bold, fontSize: 14),
                                  ),
                                  style: ElevatedButton.styleFrom(
                                    backgroundColor: Colors.transparent,
                                    shadowColor: Colors.transparent,
                                    foregroundColor: Colors.white,
                                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                                  ),
                                ),
                              ),
                            ),

                            const SizedBox(width: 12),

                            // Make Offer
                            Expanded(
                              flex: 1,
                              child: SizedBox(
                                height: 48,
                                child: OutlinedButton.icon(
                                  onPressed: () {
                                    // TODO: Implement make offer flow
                                  },
                                  icon: const Icon(LucideIcons.tag, size: 16),
                                  label: Text(
                                    'Offer',
                                    style: GoogleFonts.inter(fontWeight: FontWeight.w600, fontSize: 13),
                                  ),
                                  style: OutlinedButton.styleFrom(
                                    foregroundColor: AppTheme.textSecondary,
                                    side: const BorderSide(color: AppTheme.glassBorder),
                                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                                  ),
                                ),
                              ),
                            ),
                          ],
                        ),

                        const SizedBox(height: 12),
                        Center(
                          child: Row(
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                              Icon(LucideIcons.link, color: AppTheme.textTertiary, size: 14),
                              const SizedBox(width: 6),
                              Text(
                                'Connect your wallet to buy or make offers',
                                style: GoogleFonts.inter(color: AppTheme.textTertiary, fontSize: 12),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),

                  const SizedBox(height: 20),

                  // ── Details Card ──
                  Container(
                    width: double.infinity,
                    padding: const EdgeInsets.all(20),
                    decoration: BoxDecoration(
                      color: AppTheme.glassBg,
                      borderRadius: BorderRadius.circular(16),
                      border: Border.all(color: AppTheme.glassBorder),
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'DETAILS',
                          style: GoogleFonts.jetBrainsMono(
                            color: AppTheme.textTertiary,
                            fontSize: 11,
                            fontWeight: FontWeight.bold,
                            letterSpacing: 1.5,
                          ),
                        ),
                        const SizedBox(height: 16),
                        _buildDetailRow('Source', sourceLabel, valueColor: sourceColor),
                        _buildDivider(),
                        _buildDetailRow('Blockchain', listing.blockchain),
                        _buildDivider(),
                        _buildDetailRow('Currency', listing.currency),
                        _buildDivider(),
                        _buildDetailRowCopyable(context, 'Token ID', listing.tokenId),
                        _buildDivider(),
                        _buildDetailRowCopyable(context, 'Contract', listing.contractAddress),
                        _buildDivider(),
                        // View on source marketplace
                        GestureDetector(
                          onTap: () {
                            if (listing.id.contains('opensea')) {
                              _openUrl('https://opensea.io/assets/${listing.blockchain}/${listing.contractAddress}/${listing.tokenId}');
                            } else if (listing.id.contains('me-')) {
                              _openUrl('https://magiceden.io/item-details/${listing.tokenId}');
                            } else if (listing.id.contains('hedera')) {
                              _openUrl('https://hashscan.io/mainnet/token/${listing.contractAddress}/${listing.tokenId}');
                            }
                          },
                          child: Padding(
                            padding: const EdgeInsets.symmetric(vertical: 10),
                            child: Row(
                              children: [
                                Text(
                                  'View on ',
                                  style: GoogleFonts.inter(color: AppTheme.textSecondary, fontSize: 14),
                                ),
                                Text(
                                  sourceLabel,
                                  style: GoogleFonts.inter(color: sourceColor, fontSize: 14, fontWeight: FontWeight.bold),
                                ),
                                const SizedBox(width: 4),
                                Icon(LucideIcons.externalLink, color: sourceColor, size: 14),
                              ],
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),

                  const SizedBox(height: 40),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildBadge(String text, Color color) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
      decoration: BoxDecoration(
        color: color.withOpacity(0.15),
        borderRadius: BorderRadius.circular(8),
        border: Border.all(color: color.withOpacity(0.4)),
      ),
      child: Text(
        text,
        style: GoogleFonts.jetBrainsMono(
          color: color,
          fontSize: 11,
          fontWeight: FontWeight.bold,
          letterSpacing: 1.0,
        ),
      ),
    );
  }

  Widget _buildDetailRow(String label, String value, {Color? valueColor}) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 10),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text(
            label,
            style: GoogleFonts.inter(color: AppTheme.textTertiary, fontSize: 14),
          ),
          Flexible(
            child: Text(
              value,
              style: GoogleFonts.inter(
                color: valueColor ?? Colors.white,
                fontSize: 14,
                fontWeight: FontWeight.w600,
              ),
              overflow: TextOverflow.ellipsis,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildDetailRowCopyable(BuildContext context, String label, String value) {
    final displayValue = value.length > 20 ? '${value.substring(0, 16)}...' : value;
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 10),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text(
            label,
            style: GoogleFonts.inter(color: AppTheme.textTertiary, fontSize: 14),
          ),
          GestureDetector(
            onTap: () => _copyToClipboard(context, value),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  displayValue,
                  style: GoogleFonts.jetBrainsMono(color: Colors.white, fontSize: 13, fontWeight: FontWeight.w600),
                ),
                const SizedBox(width: 6),
                Icon(LucideIcons.copy, color: AppTheme.textTertiary, size: 14),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildDivider() {
    return const Divider(color: AppTheme.glassBorder, height: 1);
  }

  Widget _imagePlaceholder() {
    return Container(
      color: AppTheme.bgTertiary,
      child: Center(
        child: Icon(LucideIcons.image, color: Colors.white.withOpacity(0.2), size: 48),
      ),
    );
  }
}
