import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:cached_network_image/cached_network_image.dart';
import '../../../config/theme/colors.dart';
import '../../../config/routes/app_routes.dart';
import '../../../providers/document_provider.dart';
import '../../../core/utils/helpers.dart';
import '../../../core/utils/date_formatter.dart';
import '../../../core/widgets/loading_indicator.dart';
import '../../../core/widgets/error_widget.dart';
import '../../../core/widgets/custom_button.dart';

class DocumentViewerScreen extends StatefulWidget {
  final String documentId;

  const DocumentViewerScreen({
    super.key,
    required this.documentId,
  });

  @override
  State<DocumentViewerScreen> createState() => _DocumentViewerScreenState();
}

class _DocumentViewerScreenState extends State<DocumentViewerScreen> {
  @override
  void initState() {
    super.initState();
    _loadDocument();
  }

  void _loadDocument() {
    context.read<DocumentProvider>().selectDocument(widget.documentId);
  }

  Future<void> _deleteDocument() async {
    final confirmed = await Helpers.showConfirmDialog(
      context,
      title: 'Delete Document',
      message: 'Are you sure you want to delete this document? This action cannot be undone.',
      confirmText: 'Delete',
      isDestructive: true,
    );

    if (!confirmed || !mounted) return;

    final documentProvider = context.read<DocumentProvider>();
    final success = await documentProvider.deleteDocument(widget.documentId);

    if (!mounted) return;

    if (success) {
      Helpers.showSnackBar(context, 'Document deleted');
      Navigator.pop(context);
    } else {
      Helpers.showSnackBar(
        context,
        documentProvider.errorMessage ?? 'Failed to delete document',
        isError: true,
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;

    return Scaffold(
      appBar: AppBar(
        title: const Text('Document'),
        centerTitle: true,
        actions: [
          PopupMenuButton<String>(
            icon: const Icon(Icons.more_vert),
            onSelected: (value) {
              switch (value) {
                case 'delete':
                  _deleteDocument();
                  break;
                case 'ask_ai':
                  // Navigate to chat with document context
                  AppRoutes.navigateTo(context, AppRoutes.chat);
                  break;
              }
            },
            itemBuilder: (context) => [
              const PopupMenuItem(
                value: 'ask_ai',
                child: Row(
                  children: [
                    Icon(Icons.chat),
                    SizedBox(width: 12),
                    Text('Ask AI about this'),
                  ],
                ),
              ),
              const PopupMenuItem(
                value: 'delete',
                child: Row(
                  children: [
                    Icon(Icons.delete, color: AppColors.error),
                    SizedBox(width: 12),
                    Text('Delete', style: TextStyle(color: AppColors.error)),
                  ],
                ),
              ),
            ],
          ),
        ],
      ),
      body: Consumer<DocumentProvider>(
        builder: (context, documentProvider, child) {
          if (documentProvider.isLoading) {
            return const Center(child: LoadingIndicator());
          }

          final document = documentProvider.selectedDocument;

          if (document == null) {
            return const NotFoundErrorWidget(itemName: 'Document');
          }

          return SingleChildScrollView(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                // Document preview
                if (document.isImage)
                  CachedNetworkImage(
                    imageUrl: document.fileUrl,
                    fit: BoxFit.contain,
                    placeholder: (context, url) => const SizedBox(
                      height: 300,
                      child: Center(child: LoadingIndicator()),
                    ),
                    errorWidget: (context, url, error) => const SizedBox(
                      height: 300,
                      child: Center(
                        child: Icon(Icons.error, size: 48, color: Colors.grey),
                      ),
                    ),
                  )
                else
                  Container(
                    height: 200,
                    margin: const EdgeInsets.all(16),
                    decoration: BoxDecoration(
                      color: isDark ? AppColors.surfaceDark : AppColors.surfaceLight,
                      borderRadius: BorderRadius.circular(16),
                    ),
                    child: Center(
                      child: Column(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Icon(
                            Helpers.getFileIcon(document.fileType),
                            size: 64,
                            color: AppColors.primary,
                          ),
                          const SizedBox(height: 16),
                          Text(
                            document.fileType.toUpperCase(),
                            style: const TextStyle(
                              fontSize: 16,
                              fontWeight: FontWeight.w600,
                              color: AppColors.primary,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),

                // Document info
                Padding(
                  padding: const EdgeInsets.all(16),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      // Filename
                      Text(
                        document.filename,
                        style: TextStyle(
                          fontSize: 20,
                          fontWeight: FontWeight.bold,
                          color: isDark
                              ? AppColors.textPrimaryDark
                              : AppColors.textPrimaryLight,
                        ),
                      ),
                      const SizedBox(height: 8),

                      // Metadata
                      Row(
                        children: [
                          Icon(
                            Icons.calendar_today,
                            size: 16,
                            color: isDark
                                ? AppColors.textSecondaryDark
                                : AppColors.textSecondaryLight,
                          ),
                          const SizedBox(width: 8),
                          Text(
                            DateFormatter.formatDateTime(document.uploadedAt),
                            style: TextStyle(
                              fontSize: 14,
                              color: isDark
                                  ? AppColors.textSecondaryDark
                                  : AppColors.textSecondaryLight,
                            ),
                          ),
                          if (document.fileSize != null) ...[
                            const SizedBox(width: 16),
                            Icon(
                              Icons.storage,
                              size: 16,
                              color: isDark
                                  ? AppColors.textSecondaryDark
                                  : AppColors.textSecondaryLight,
                            ),
                            const SizedBox(width: 8),
                            Text(
                              document.fileSizeText,
                              style: TextStyle(
                                fontSize: 14,
                                color: isDark
                                    ? AppColors.textSecondaryDark
                                    : AppColors.textSecondaryLight,
                              ),
                            ),
                          ],
                        ],
                      ),

                      // Tags
                      if (document.tags.isNotEmpty) ...[
                        const SizedBox(height: 16),
                        Wrap(
                          spacing: 8,
                          runSpacing: 8,
                          children: document.tags.map((tag) {
                            return Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 12,
                                vertical: 6,
                              ),
                              decoration: BoxDecoration(
                                color: AppColors.primary.withOpacity(0.1),
                                borderRadius: BorderRadius.circular(20),
                              ),
                              child: Text(
                                tag,
                                style: const TextStyle(
                                  fontSize: 12,
                                  color: AppColors.primary,
                                ),
                              ),
                            );
                          }).toList(),
                        ),
                      ],

                      // Summary
                      if (document.summary != null) ...[
                        const SizedBox(height: 24),
                        Text(
                          'AI Summary',
                          style: TextStyle(
                            fontSize: 16,
                            fontWeight: FontWeight.w600,
                            color: isDark
                                ? AppColors.textPrimaryDark
                                : AppColors.textPrimaryLight,
                          ),
                        ),
                        const SizedBox(height: 8),
                        Container(
                          padding: const EdgeInsets.all(16),
                          decoration: BoxDecoration(
                            color: isDark ? AppColors.surfaceDark : AppColors.surfaceLight,
                            borderRadius: BorderRadius.circular(12),
                          ),
                          child: Text(
                            document.summary!,
                            style: TextStyle(
                              fontSize: 14,
                              height: 1.5,
                              color: isDark
                                  ? AppColors.textSecondaryDark
                                  : AppColors.textSecondaryLight,
                            ),
                          ),
                        ),
                      ] else if (document.textContent != null) ...[
                        const SizedBox(height: 24),
                        CustomButton(
                          text: 'Analyze with AI',
                          onPressed: () async {
                            final success = await documentProvider.analyzeDocument(
                              document.id,
                            );
                            if (!mounted) return;
                            if (success) {
                              Helpers.showSnackBar(context, 'Analysis complete');
                            }
                          },
                          type: ButtonType.outline,
                          icon: Icons.auto_awesome,
                          isLoading: documentProvider.isLoading,
                        ),
                      ],

                      const SizedBox(height: 24),

                      // Actions
                      CustomButton(
                        text: 'Ask AI about this document',
                        onPressed: () {
                          AppRoutes.navigateTo(context, AppRoutes.chat);
                        },
                        icon: Icons.chat,
                      ),
                    ],
                  ),
                ),
              ],
            ),
          );
        },
      ),
    );
  }
}
