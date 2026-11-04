import 'dart:typed_data';

import 'package:flutter/material.dart';

import '../../core/api/models.dart';
import '../../core/context_ext.dart';
import '../../core/l10n/strings.dart';
import '../../core/theme/dd_colors.dart';
import '../../core/theme/dd_theme.dart';
import '../../core/utils/fa.dart';
import '../../core/utils/open_bytes.dart';
import '../../core/widgets/dd_widgets.dart';
import '../../core/widgets/dental_chart.dart';

/// Per-session tooth management: add treated teeth (quadrant +
/// number 1–8, with description and notes), manage their before/after
/// images, and look at the treatment history of a tooth across all
/// sessions of the patient.
class SessionTeethPage extends StatefulWidget {
  const SessionTeethPage({
    super.key,
    required this.patient,
    required this.session,
  });

  final Patient patient;
  final TreatmentSession session;

  @override
  State<SessionTeethPage> createState() => _SessionTeethPageState();
}

class _SessionTeethPageState extends State<SessionTeethPage> {
  Future<TreatmentSession>? _future;

  // Add-tooth form state. Nothing is selected until the user picks
  // a tooth from the dental chart.
  ToothQuadrant? _quadrant;
  int? _toothNumber;
  final _descriptionController = TextEditingController();
  final _notesController = TextEditingController();
  bool _adding = false;

  void _reload() {
    setState(() {
      _future = context.api.getSession(context.baseUrl, widget.session.id);
    });
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _future ??= context.api.getSession(context.baseUrl, widget.session.id);
  }

  @override
  void dispose() {
    _descriptionController.dispose();
    _notesController.dispose();
    super.dispose();
  }

  void _snack(String message) {
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(content: Text(message)));
  }

  // ------------------------------------------------------------- add tooth

  Future<void> _addTooth() async {
    final quadrant = _quadrant;
    final toothNumber = _toothNumber;
    if (quadrant == null || toothNumber == null) {
      _snack(S.selectToothFirst);
      return;
    }
    setState(() => _adding = true);
    final api = context.api;
    final baseUrl = context.baseUrl;
    try {
      await api.addTeeth(
        baseUrl,
        widget.session.id,
        teeth: [
          (
            quadrant: quadrant,
            toothNumber: toothNumber,
            description: _descriptionController.text,
            notes: _notesController.text,
          ),
        ],
      );
      if (!mounted) return;
      _descriptionController.clear();
      _notesController.clear();
      _snack(S.toothSaved);
      _reload();
    } catch (e) {
      if (mounted) _snack(e.toString());
    } finally {
      if (mounted) setState(() => _adding = false);
    }
  }

  // ---------------------------------------------------------- edit / delete

  Future<void> _editTooth(TreatmentSessionTooth tooth) async {
    final descriptionController =
        TextEditingController(text: tooth.description ?? '');
    final notesController = TextEditingController(text: tooth.notes ?? '');

    final saved = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: Text('${S.edit} — ${tooth.faLabel}'),
        content: SizedBox(
          width: 420,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              TextField(
                controller: descriptionController,
                maxLines: 2,
                decoration: InputDecoration(
                  labelText: S.toothDescription,
                  alignLabelWithHint: true,
                ),
              ),
              const SizedBox(height: 12),
              TextField(
                controller: notesController,
                maxLines: 2,
                decoration: InputDecoration(
                  labelText: S.toothNotes,
                  alignLabelWithHint: true,
                ),
              ),
            ],
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext, false),
            child: const Text(S.cancel),
          ),
          ElevatedButton(
            onPressed: () => Navigator.pop(dialogContext, true),
            child: const Text(S.save),
          ),
        ],
      ),
    );

    if (saved != true || !mounted) return;

    try {
      await context.api.updateTooth(
        context.baseUrl,
        sessionId: widget.session.id,
        toothId: tooth.id,
        quadrant: tooth.quadrant ?? ToothQuadrant.upperRight,
        toothNumber: tooth.toothNumber ?? 1,
        description: descriptionController.text,
        notes: notesController.text,
      );
      if (mounted) {
        _snack(S.toothUpdated);
        _reload();
      }
    } catch (e) {
      if (mounted) _snack(e.toString());
    } finally {
      descriptionController.dispose();
      notesController.dispose();
    }
  }

  Future<void> _deleteTooth(TreatmentSessionTooth tooth) async {
    final ok = await showDialog<bool>(
      context: context,
      builder: (_) => AlertDialog(
        title: Text('${S.delete} ${tooth.faLabel}'),
        content: const Text(S.deleteToothWarning),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text(S.cancel),
          ),
          ElevatedButton(
            style: DDButtons.danger(),
            onPressed: () => Navigator.pop(context, true),
            child: const Text(S.delete),
          ),
        ],
      ),
    );
    if (ok != true || !mounted) return;

    try {
      await context.api
          .deleteTooth(context.baseUrl, widget.session.id, tooth.id);
      if (mounted) {
        _snack(S.toothDeleted);
        _reload();
      }
    } catch (e) {
      if (mounted) _snack(e.toString());
    }
  }

  // -------------------------------------------------------- tooth history

  Future<void> _showToothHistory(TreatmentSessionTooth tooth) async {
    final api = context.api;
    final baseUrl = context.baseUrl;
    try {
      final history = await api.toothHistory(
        baseUrl,
        patientId: widget.patient.id,
        quadrant: tooth.quadrant!,
        toothNumber: tooth.toothNumber!,
      );
      if (!mounted) return;
      await showDialog(
        context: context,
        builder: (_) => AlertDialog(
          title: Text('${S.toothHistory} (${tooth.faLabel})'),
          content: SizedBox(
            width: 460,
            child: history.isEmpty
                ? const Padding(
                    padding: EdgeInsets.symmetric(vertical: 20),
                    child: Text(
                      S.noToothHistory,
                      textAlign: TextAlign.center,
                      style: TextStyle(color: DDColors.textMuted),
                    ),
                  )
                : ConstrainedBox(
                    constraints: const BoxConstraints(maxHeight: 380),
                    child: ListView.builder(
                      shrinkWrap: true,
                      itemCount: history.length,
                      itemBuilder: (_, i) {
                        final h = history[i];
                        return Padding(
                          padding: const EdgeInsets.only(bottom: 10),
                          child: Container(
                            padding: const EdgeInsets.all(12),
                            decoration: BoxDecoration(
                              color: DDColors.surfaceLavender,
                              borderRadius: BorderRadius.circular(8),
                            ),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  '${S.sessionNumber} ${faDigit(h.sessionNumber ?? i + 1)} — ${faDate(h.sessionDate)}',
                                  style: const TextStyle(
                                    fontSize: 12.5,
                                    fontWeight: FontWeight.w700,
                                  ),
                                ),
                                if ((h.description ?? '').isNotEmpty) ...[
                                  const SizedBox(height: 4),
                                  Text(
                                    h.description!,
                                    style: const TextStyle(
                                        fontSize: 12,
                                        color: DDColors.text),
                                  ),
                                ],
                                if ((h.notes ?? '').isNotEmpty) ...[
                                  const SizedBox(height: 2),
                                  Text(
                                    h.notes!,
                                    style: const TextStyle(
                                      fontSize: 11.5,
                                      color: DDColors.textMuted,
                                    ),
                                  ),
                                ],
                              ],
                            ),
                          ),
                        );
                      },
                    ),
                  ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context),
              child: const Text(S.close),
            ),
          ],
        ),
      );
    } catch (e) {
      if (mounted) _snack(e.toString());
    }
  }

  // --------------------------------------------------------------- images

  Future<void> _uploadImage(
    TreatmentSessionTooth tooth,
    ToothImageStage stage,
  ) async {
    final file = await pickFileForUpload();
    if (file == null || !mounted) return;

    try {
      await context.api.uploadToothImage(
        context.baseUrl,
        sessionId: widget.session.id,
        toothId: tooth.id,
        stage: stage,
        fileBytes: file.bytes,
        fileName: file.name,
      );
      if (mounted) {
        _snack(S.imageUploaded);
        _reload();
      }
    } catch (e) {
      if (mounted) _snack(e.toString());
    }
  }

  Future<void> _deleteImage(Attachment image) async {
    try {
      await context.api.deleteAttachment(context.baseUrl, image.id);
      if (mounted) {
        _snack(S.imageDeleted);
        _reload();
      }
    } catch (e) {
      if (mounted) _snack(e.toString());
    }
  }

  /// Opens one uploaded tooth image in an in-app viewer. The image is
  /// fetched fresh from the backend and shown zoomable inside a
  /// dialog — fully self-contained, no external system viewer.
  Future<void> _openImage(Attachment image) async {
    try {
      final bytes =
          await context.api.downloadAttachment(context.baseUrl, image.id);
      if (!mounted) return;
      await showDialog(
        context: context,
        builder: (_) =>
            _ImageViewerDialog(image: image, bytes: Uint8List.fromList(bytes)),
      );
    } catch (e) {
      if (mounted) _snack(e is String ? e : e.toString());
    }
  }

  /// Downloads the original uploaded file of one tooth image through
  /// the native save dialog — the exact bytes that were uploaded.
  Future<void> _downloadImage(Attachment image) async {
    try {
      final bytes =
          await context.api.downloadAttachment(context.baseUrl, image.id);
      if (!mounted) return;
      final message = await saveBytesWithDialog(
        bytes,
        image.fileName ?? image.title ?? 'tooth_image.jpg',
        dialogTitle: S.saveImage,
        savedPrefix: S.imageSavedTo,
      );
      if (message != null && mounted) _snack(message);
    } catch (e) {
      if (mounted) _snack(e is String ? e : e.toString());
    }
  }

  // ----------------------------------------------------------------- build

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: DDColors.background,
      appBar: AppBar(
        backgroundColor: Colors.transparent,
        elevation: 0,
        leading: BackButton(color: DDColors.text),
        title: Text(
          '${S.teethAndImages} — ${S.sessionNumber} ${faDigit(widget.session.sessionNumber ?? 0)}',
          style: const TextStyle(fontSize: 15.5),
        ),
      ),
      body: FutureBuilder<TreatmentSession>(
        future: _future,
        builder: (context, snapshot) {
          if (snapshot.connectionState != ConnectionState.done) {
            return const Center(
              child: CircularProgressIndicator(strokeWidth: 2.4),
            );
          }
          if (snapshot.hasError) {
            return DDEmptyState(
              icon: Icons.cloud_off_rounded,
              message: snapshot.error.toString(),
              actionLabel: S.retry,
              onAction: _reload,
            );
          }
          final session = snapshot.data!;
          return ListView(
            padding: const EdgeInsets.fromLTRB(26, 4, 26, 40),
            children: [
              // Session summary strip
              DDCard(
                padding: const EdgeInsets.all(16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        DDChip(
                          label:
                              '${S.sessionNumber} ${faDigit(session.sessionNumber ?? 0)}',
                          backgroundColor: DDColors.primarySoft,
                          foregroundColor: DDColors.primary,
                        ),
                        const SizedBox(width: 8),
                        Text(
                          '${faDate(session.treatmentDate)}  ${faTime(session.treatmentDate)}',
                          style: const TextStyle(
                              fontSize: 12.5, color: DDColors.textMuted),
                        ),
                        const SizedBox(width: 8),
                        DDChip(
                          label:
                              '${faDigit(session.teeth.length)} ${S.teethCount}',
                          backgroundColor: DDColors.surfaceLavender,
                          foregroundColor: DDColors.text,
                        ),
                      ],
                    ),
                    if ((session.treatmentDescription ?? '').isNotEmpty) ...[
                      const SizedBox(height: 10),
                      Text(
                        session.treatmentDescription!,
                        style:
                            const TextStyle(fontSize: 12.5, color: DDColors.text),
                      ),
                    ],
                  ],
                ),
              ),
              const SizedBox(height: 16),
              // Add-tooth form
              _AddToothCard(
                quadrant: _quadrant,
                toothNumber: _toothNumber,
                adding: _adding,
                existingTeeth: {
                  for (final t in session.teeth)
                    '${t.quadrant?.name}-${t.toothNumber}',
                },
                descriptionController: _descriptionController,
                notesController: _notesController,
                onToothPicked: (q, n) => setState(() {
                  _quadrant = q;
                  _toothNumber = n;
                }),
                onAdd: _addTooth,
              ),
              const SizedBox(height: 16),
              // Teeth
              if (session.teeth.isEmpty)
                const DDCard(
                  padding: EdgeInsets.symmetric(vertical: 26),
                  child: DDEmptyState(
                    icon: Icons.add_moderator_outlined,
                    message: S.noTeeth,
                    bubbleColor: DDColors.primarySoft,
                  ),
                )
              else
                for (final tooth in session.teeth)
                  Padding(
                    padding: const EdgeInsets.only(bottom: 14),
                    child: _ToothCard(
                      tooth: tooth,
                      onEdit: () => _editTooth(tooth),
                      onDelete: () => _deleteTooth(tooth),
                      onHistory: () => _showToothHistory(tooth),
                      onUploadImage: (stage) => _uploadImage(tooth, stage),
                      onDeleteImage: _deleteImage,
                      onOpenImage: _openImage,
                      onDownloadImage: _downloadImage,
                    ),
                  ),
            ],
          );
        },
      ),
    );
  }
}

/// The add-tooth form: a premium dental chart (odontogram) of the
/// whole mouth — two curved arches, 32 individually drawn teeth —
/// with the selected-tooth preview panel beside it, plus the
/// optional description and notes.
class _AddToothCard extends StatelessWidget {
  const _AddToothCard({
    required this.quadrant,
    required this.toothNumber,
    required this.adding,
    required this.existingTeeth,
    required this.descriptionController,
    required this.notesController,
    required this.onToothPicked,
    required this.onAdd,
  });

  /// The currently selected tooth; null until the user picks one
  /// from the dental chart.
  final ToothQuadrant? quadrant;
  final int? toothNumber;
  final bool adding;

  /// Teeth already treated in this session — drawn muted and
  /// untappable in the chart.
  final Set<String> existingTeeth;
  final TextEditingController descriptionController;
  final TextEditingController notesController;
  final void Function(ToothQuadrant quadrant, int toothNumber) onToothPicked;
  final VoidCallback onAdd;

  InputDecoration _fieldDec(String hint) => InputDecoration(
        hintText: hint,
        isDense: true,
        contentPadding:
            const EdgeInsets.symmetric(horizontal: 12, vertical: 11),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(8),
          borderSide: const BorderSide(color: DDColors.border),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(8),
          borderSide: const BorderSide(color: DDColors.primary),
        ),
      );

  @override
  Widget build(BuildContext context) {
    return DDCard(
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Compact title and instruction.
          Row(
            children: [
              const Text(
                S.addTooth,
                style: TextStyle(fontSize: 14, fontWeight: FontWeight.w700),
              ),
              const SizedBox(width: 10),
              const Expanded(
                child: Text(
                  S.selectToothPrompt,
                  style: TextStyle(
                    fontSize: 11.5,
                    color: DDColors.textMuted,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 14),
          // The dental chart with its preview panel. On wide windows
          // the panel sits beside the chart (right side of the RTL
          // layout); on narrow ones it stacks below.
          LayoutBuilder(builder: (context, constraints) {
            final wide = constraints.maxWidth >= 900;
            const panelWidth = 252.0;
            final chartAreaWidth =
                wide ? constraints.maxWidth - panelWidth - 14 : constraints.maxWidth;
            final chartWidth = chartAreaWidth.clamp(280.0, 920.0);
            final chartHeight = DentalChartGeometry.chartHeightForWidth(chartWidth);

            final chart = SizedBox(
              width: chartWidth,
              height: chartHeight,
              child: DentalChart(
                selectedQuadrant: quadrant,
                selectedToothNumber: toothNumber,
                takenTeeth: existingTeeth,
                onToothPicked: onToothPicked,
              ),
            );
            final panel = SizedBox(
              width: wide ? panelWidth : chartWidth,
              height: wide ? chartHeight : 210,
              child: ToothPreviewPanel(
                quadrant: quadrant,
                toothNumber: toothNumber,
              ),
            );

            if (wide) {
              return Row(
                children: [
                  panel,
                  const SizedBox(width: 14),
                  Expanded(child: Center(child: chart)),
                ],
              );
            }
            return Column(
              children: [
                Center(child: chart),
                const SizedBox(height: 12),
                panel,
              ],
            );
          }),
          const SizedBox(height: 14),
          Row(
            children: [
              Expanded(
                child: TextField(
                  controller: descriptionController,
                  decoration: _fieldDec(S.toothDescription),
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: TextField(
                  controller: notesController,
                  decoration: _fieldDec(S.toothNotes),
                ),
              ),
              const SizedBox(width: 10),
              ElevatedButton.icon(
                style: DDButtons.primary().copyWith(
                  padding: const WidgetStatePropertyAll(
                    EdgeInsets.symmetric(horizontal: 16, vertical: 12),
                  ),
                ),
                // Adding needs a picked tooth; before that the
                // button quietly waits.
                onPressed:
                    adding || toothNumber == null || quadrant == null
                        ? null
                        : onAdd,
                icon: adding
                    ? const SizedBox(
                        width: 14,
                        height: 14,
                        child: CircularProgressIndicator(strokeWidth: 2),
                      )
                    : const Icon(Icons.add_rounded, size: 17),
                label: const Text(S.add),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

/// One treated tooth: identity row, description/notes, and the
/// before/after image rows with upload, open and delete actions.
class _ToothCard extends StatelessWidget {
  const _ToothCard({
    required this.tooth,
    required this.onEdit,
    required this.onDelete,
    required this.onHistory,
    required this.onUploadImage,
    required this.onDeleteImage,
    required this.onOpenImage,
    required this.onDownloadImage,
  });

  final TreatmentSessionTooth tooth;
  final VoidCallback onEdit;
  final VoidCallback onDelete;
  final VoidCallback onHistory;
  final void Function(ToothImageStage stage) onUploadImage;
  final void Function(Attachment image) onDeleteImage;
  final void Function(Attachment image) onOpenImage;
  final void Function(Attachment image) onDownloadImage;

  @override
  Widget build(BuildContext context) {
    return DDCard(
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Identity row
          Row(
            children: [
              DDChip(
                label: tooth.faLabel,
                backgroundColor: DDColors.primarySoft,
                foregroundColor: DDColors.primary,
                icon: Icons.add_moderator_outlined,
              ),
              const Spacer(),
              _RoundIconAction(
                icon: Icons.history_rounded,
                tooltip: S.toothHistory,
                onTap: onHistory,
              ),
              const SizedBox(width: 4),
              _RoundIconAction(
                icon: Icons.edit_rounded,
                tooltip: S.edit,
                onTap: onEdit,
              ),
              const SizedBox(width: 4),
              _RoundIconAction(
                icon: Icons.delete_rounded,
                tooltip: S.delete,
                color: DDColors.error,
                onTap: onDelete,
              ),
            ],
          ),
          if ((tooth.description ?? '').isNotEmpty ||
              (tooth.notes ?? '').isNotEmpty) ...[
            const SizedBox(height: 10),
            if ((tooth.description ?? '').isNotEmpty)
              Text(
                tooth.description!,
                style: const TextStyle(fontSize: 12.5),
              ),
            if ((tooth.notes ?? '').isNotEmpty)
              Padding(
                padding: const EdgeInsets.only(top: 3),
                child: Text(
                  tooth.notes!,
                  style: const TextStyle(
                      fontSize: 11.5, color: DDColors.textMuted),
                ),
              ),
          ],
          const SizedBox(height: 14),
          _ImageRow(
            title: S.beforeTreatment,
            images: tooth.beforeImages,
            onUpload: () => onUploadImage(ToothImageStage.before),
            onDeleteImage: onDeleteImage,
            onOpenImage: onOpenImage,
            onDownloadImage: onDownloadImage,
          ),
          const SizedBox(height: 12),
          _ImageRow(
            title: S.afterTreatment,
            images: tooth.afterImages,
            onUpload: () => onUploadImage(ToothImageStage.after),
            onDeleteImage: onDeleteImage,
            onOpenImage: onOpenImage,
            onDownloadImage: onDownloadImage,
          ),
        ],
      ),
    );
  }
}

/// One stage row: title, thumbnails, and the upload action.
class _ImageRow extends StatelessWidget {
  const _ImageRow({
    required this.title,
    required this.images,
    required this.onUpload,
    required this.onDeleteImage,
    required this.onOpenImage,
    required this.onDownloadImage,
  });

  final String title;
  final List<Attachment> images;
  final VoidCallback onUpload;
  final void Function(Attachment image) onDeleteImage;
  final void Function(Attachment image) onOpenImage;
  final void Function(Attachment image) onDownloadImage;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(10),
      decoration: BoxDecoration(
        color: DDColors.surfaceLavender,
        borderRadius: BorderRadius.circular(8),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Text(
                title,
                style:
                    const TextStyle(fontSize: 12, fontWeight: FontWeight.w700),
              ),
              const Spacer(),
              _UploadChip(onTap: onUpload),
            ],
          ),
          if (images.isEmpty)
            const Padding(
              padding: EdgeInsets.symmetric(vertical: 8),
              child: Text(
                S.noImages,
                style:
                    TextStyle(fontSize: 11.5, color: DDColors.textMuted),
              ),
            )
          else
            Padding(
              padding: const EdgeInsets.only(top: 8),
              child: Wrap(
                spacing: 10,
                runSpacing: 10,
                children: [
                  for (final image in images)
                    _ImageThumb(
                      image: image,
                      onDelete: () => onDeleteImage(image),
                      onOpen: () => onOpenImage(image),
                      onDownload: () => onDownloadImage(image),
                    ),
                ],
              ),
            ),
        ],
      ),
    );
  }
}

/// The small «افزودن تصویر …» chip of one stage row.
class _UploadChip extends StatefulWidget {
  const _UploadChip({required this.onTap});

  final VoidCallback onTap;

  @override
  State<_UploadChip> createState() => _UploadChipState();
}

class _UploadChipState extends State<_UploadChip> {
  bool _hovered = false;

  @override
  Widget build(BuildContext context) {
    return MouseRegion(
      cursor: SystemMouseCursors.click,
      onEnter: (_) => setState(() => _hovered = true),
      onExit: (_) => setState(() => _hovered = false),
      child: GestureDetector(
        onTap: widget.onTap,
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 120),
          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
          decoration: BoxDecoration(
            color: _hovered ? DDColors.primary : DDColors.surface,
            borderRadius: BorderRadius.circular(6),
            border: Border.all(color: DDColors.primary),
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(
                Icons.add_a_photo_outlined,
                size: 14,
                color: _hovered ? Colors.white : DDColors.primary,
              ),
              const SizedBox(width: 5),
              Text(
                S.selectImage,
                style: TextStyle(
                  fontSize: 11,
                  fontWeight: FontWeight.w700,
                  color: _hovered ? Colors.white : DDColors.primary,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// One thumbnail, loaded from the download endpoint, with delete and
/// open actions.
class _ImageThumb extends StatefulWidget {
  const _ImageThumb({
    required this.image,
    required this.onDelete,
    required this.onOpen,
    required this.onDownload,
  });

  final Attachment image;
  final VoidCallback onDelete;
  final VoidCallback onOpen;
  final VoidCallback onDownload;

  @override
  State<_ImageThumb> createState() => _ImageThumbState();
}

class _ImageThumbState extends State<_ImageThumb> {
  Future<List<int>>? _bytesFuture;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _bytesFuture ??=
        context.api.downloadAttachment(context.baseUrl, widget.image.id);
  }

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        SizedBox(
          width: 108,
          height: 78,
          child: FutureBuilder<List<int>>(
            future: _bytesFuture,
            builder: (context, snapshot) {
              if (snapshot.connectionState != ConnectionState.done) {
                return Container(
                  decoration: BoxDecoration(
                    color: DDColors.primarySoft,
                    borderRadius: BorderRadius.circular(6),
                  ),
                  child: const Center(
                    child: SizedBox(
                      width: 14,
                      height: 14,
                      child: CircularProgressIndicator(strokeWidth: 2),
                    ),
                  ),
                );
              }
              if (snapshot.hasError) {
                return Container(
                  decoration: BoxDecoration(
                    color: DDColors.pink,
                    borderRadius: BorderRadius.circular(6),
                  ),
                  child: const Icon(Icons.broken_image_outlined,
                      color: DDColors.error),
                );
              }
              return Stack(
                children: [
                  Positioned.fill(
                    child: MouseRegion(
                      cursor: SystemMouseCursors.click,
                      child: GestureDetector(
                        onTap: widget.onOpen,
                        child: ClipRRect(
                          borderRadius: BorderRadius.circular(6),
                          child: Image.memory(
                            Uint8List.fromList(snapshot.data!),
                            fit: BoxFit.cover,
                            gaplessPlayback: true,
                          ),
                        ),
                      ),
                    ),
                  ),
                  Positioned(
                    top: 4,
                    right: 4,
                    child: GestureDetector(
                      onTap: widget.onDownload,
                      child: Container(
                        padding: const EdgeInsets.all(4),
                        decoration: const BoxDecoration(
                          color: Colors.white70,
                          shape: BoxShape.circle,
                        ),
                        child: const Icon(
                          Icons.download_rounded,
                          size: 13,
                          color: DDColors.primary,
                        ),
                      ),
                    ),
                  ),
                  Positioned(
                    top: 4,
                    left: 4,
                    child: GestureDetector(
                      onTap: widget.onDelete,
                      child: Container(
                        padding: const EdgeInsets.all(4),
                        decoration: const BoxDecoration(
                          color: Colors.white70,
                          shape: BoxShape.circle,
                        ),
                        child: const Icon(
                          Icons.close_rounded,
                          size: 13,
                          color: DDColors.error,
                        ),
                      ),
                    ),
                  ),
                ],
              );
            },
          ),
        ),
        const SizedBox(height: 4),
        SizedBox(
          width: 108,
          child: Text(
            widget.image.title ?? widget.image.fileName ?? '',
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: const TextStyle(
                fontSize: 10, color: DDColors.textMuted),
          ),
        ),
      ],
    );
  }
}

/// Round icon action with tooltip.
class _RoundIconAction extends StatelessWidget {
  const _RoundIconAction({
    required this.icon,
    required this.tooltip,
    required this.onTap,
    this.color,
  });

  final IconData icon;
  final String tooltip;
  final VoidCallback onTap;
  final Color? color;

  @override
  Widget build(BuildContext context) {
    return Tooltip(
      message: tooltip,
      waitDuration: const Duration(milliseconds: 300),
      child: Material(
        color: color == null
            ? DDColors.primarySoft
            : color!.withValues(alpha: 0.14),
        borderRadius: BorderRadius.circular(6),
        child: InkWell(
          borderRadius: BorderRadius.circular(6),
          onTap: onTap,
          child: Padding(
            padding: const EdgeInsets.all(6),
            child: Icon(icon, size: 16, color: color ?? DDColors.primary),
          ),
        ),
      ),
    );
  }
}

/// Full in-app viewer of one uploaded tooth image: zoomable
/// (InteractiveViewer), pannable, with the treatment stage and the
/// file's title. Replaces the fragile system-viewer handoff, which
/// failed whenever no external image viewer was registered.
class _ImageViewerDialog extends StatelessWidget {
  const _ImageViewerDialog({required this.image, required this.bytes});

  final Attachment image;
  final Uint8List bytes;

  @override
  Widget build(BuildContext context) {
    final stageLabel = switch (image.stage) {
      ToothImageStage.before => S.beforeTreatment,
      ToothImageStage.after => S.afterTreatment,
      _ => S.viewImage,
    };
    final name = image.title ?? image.fileName ?? S.viewImage;

    return Dialog(
      backgroundColor: Colors.transparent,
      insetPadding: const EdgeInsets.all(36),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(16),
        child: Container(
          color: DDColors.surface,
          constraints: const BoxConstraints(maxWidth: 760, maxHeight: 600),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              // Header: stage + title, and the close button.
              Container(
                width: double.infinity,
                padding: const EdgeInsetsDirectional.fromSTEB(16, 12, 8, 12),
                decoration: const BoxDecoration(
                  color: DDColors.primarySoft,
                  borderRadius: BorderRadius.vertical(
                    top: Radius.circular(16),
                  ),
                ),
                child: Row(
                  children: [
                    const Icon(Icons.image_rounded,
                        size: 17, color: DDColors.primary),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            stageLabel,
                            style: const TextStyle(
                              fontSize: 10.5,
                              color: DDColors.textMuted,
                            ),
                          ),
                          const SizedBox(height: 2),
                          Text(
                            name,
                            style: const TextStyle(
                              fontSize: 13.5,
                              fontWeight: FontWeight.w700,
                            ),
                            overflow: TextOverflow.ellipsis,
                          ),
                        ],
                      ),
                    ),
                    IconButton(
                      tooltip: S.downloadImage,
                      onPressed: () async {
                        final messenger = ScaffoldMessenger.of(context);
                        try {
                          final message = await saveBytesWithDialog(
                            bytes,
                            image.fileName ?? image.title ?? 'tooth_image.jpg',
                            dialogTitle: S.saveImage,
                            savedPrefix: S.imageSavedTo,
                          );
                          if (message != null && context.mounted) {
                            messenger.showSnackBar(
                              SnackBar(content: Text(message)),
                            );
                          }
                        } catch (e) {
                          if (context.mounted) {
                            messenger.showSnackBar(
                              SnackBar(
                                  content: Text(e is String ? e : e.toString())),
                            );
                          }
                        }
                      },
                      icon: const Icon(Icons.download_rounded, size: 19),
                    ),
                    IconButton(
                      tooltip: S.close,
                      onPressed: () => Navigator.of(context).pop(),
                      icon: const Icon(Icons.close_rounded, size: 19),
                    ),
                  ],
                ),
              ),
              // The image itself, contained and zoomable.
              Flexible(
                child: Padding(
                  padding: const EdgeInsets.all(10),
                  child: LayoutBuilder(
                    builder: (context, constraints) => InteractiveViewer(
                      maxScale: 6,
                      minScale: 1,
                      child: SizedBox(
                        width: constraints.maxWidth,
                        height: constraints.maxHeight,
                        child: Image.memory(bytes, fit: BoxFit.contain),
                      ),
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
