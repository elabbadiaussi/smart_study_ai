import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:intl/intl.dart';
import 'package:speech_to_text/speech_to_text.dart' as stt;
import '../models/note.dart';
import '../services/database_helper.dart';
import '../services/ai_service.dart';
import '../services/auth_service.dart';
import '../services/pdf_service.dart';
import 'package:permission_handler/permission_handler.dart';

enum SortOption { dateNewest, dateOldest, alphabetical }

class NotesPage extends StatefulWidget {
  const NotesPage({super.key});
  @override
  State<NotesPage> createState() => _NotesPageState();
}

class _NotesPageState extends State<NotesPage> {
  final _searchController = TextEditingController();
  String _searchQuery = '';
  final Set<String> _selectedTags = {};
  SortOption _sortOption = SortOption.dateNewest;

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  List<Note> _filterAndSort(List<Note> all) {
    var list = all;
    if (_searchQuery.isNotEmpty) {
      final q = _searchQuery.toLowerCase();
      list = list
          .where((n) =>
              n.title.toLowerCase().contains(q) ||
              n.content.toLowerCase().contains(q))
          .toList();
    }
    if (_selectedTags.isNotEmpty) {
      list = list
          .where((n) => _selectedTags.every((tag) => n.tags.contains(tag)))
          .toList();
    }
    switch (_sortOption) {
      case SortOption.dateNewest:
        list.sort((a, b) => b.createdAt.compareTo(a.createdAt));
        break;
      case SortOption.dateOldest:
        list.sort((a, b) => a.createdAt.compareTo(b.createdAt));
        break;
      case SortOption.alphabetical:
        list.sort((a, b) =>
            a.title.toLowerCase().compareTo(b.title.toLowerCase()));
        break;
    }
    return list;
  }

  void _openEditor({Note? note}) {
    Navigator.push(
      context,
      MaterialPageRoute(builder: (_) => NoteEditorPage(note: note)),
    );
  }

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;

    return Scaffold(
      body: StreamBuilder<List<Note>>(
        stream: DatabaseHelper.instance.notesStream(),
        builder: (context, snapshot) {
          if (snapshot.connectionState == ConnectionState.waiting) {
            return const Center(child: CircularProgressIndicator());
          }
          final allNotes = snapshot.data ?? [];
          final allTags = allNotes.expand((n) => n.tags).toSet().toList()
            ..sort();
          final notes = _filterAndSort(allNotes);

          return Column(
            children: [
              // Barre de recherche
              Padding(
                padding: const EdgeInsets.fromLTRB(16, 12, 16, 8),
                child: Row(
                  children: [
                    Expanded(
                      child: TextField(
                        controller: _searchController,
                        onChanged: (v) => setState(() => _searchQuery = v),
                        decoration: InputDecoration(
                          hintText: 'Rechercher',
                          prefixIcon: const Icon(Icons.search),
                          filled: true,
                          border: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(14),
                            borderSide: BorderSide.none,
                          ),
                          suffixIcon: _searchQuery.isNotEmpty
                              ? IconButton(
                                  icon: const Icon(Icons.close),
                                  onPressed: () {
                                    _searchController.clear();
                                    setState(() => _searchQuery = '');
                                  },
                                )
                              : null,
                          contentPadding: const EdgeInsets.symmetric(
                              vertical: 0, horizontal: 18),
                        ),
                      ),
                    ),
                    const SizedBox(width: 8),
                    Container(
                      decoration: BoxDecoration(
                        color: scheme.surfaceContainerHighest,
                        borderRadius: BorderRadius.circular(14),
                      ),
                      child: PopupMenuButton<SortOption>(
                        icon: const Icon(Icons.sort_rounded),
                        tooltip: 'Trier',
                        onSelected: (v) => setState(() => _sortOption = v),
                        itemBuilder: (_) => [
                          _sortItem(SortOption.dateNewest, 'Plus récent',
                              Icons.arrow_downward),
                          _sortItem(SortOption.dateOldest, 'Plus ancien',
                              Icons.arrow_upward),
                          _sortItem(SortOption.alphabetical, 'Alphabétique',
                              Icons.sort_by_alpha),
                        ],
                      ),
                    ),
                  ],
                ),
              ),

              // Filtres par tag
              if (allTags.isNotEmpty)
                SizedBox(
                  height: 44,
                  child: ListView(
                    scrollDirection: Axis.horizontal,
                    padding: const EdgeInsets.symmetric(horizontal: 16),
                    children: allTags.map((tag) {
                      final selected = _selectedTags.contains(tag);
                      return Padding(
                        padding: const EdgeInsets.only(right: 6),
                        child: FilterChip(
                          label: Text(tag),
                          selected: selected,
                          onSelected: (_) => setState(() {
                            if (selected) {
                              _selectedTags.remove(tag);
                            } else {
                              _selectedTags.add(tag);
                            }
                          }),
                        ),
                      );
                    }).toList(),
                  ),
                ),
              const SizedBox(height: 8),

              // Liste des notes
              Expanded(
                child: notes.isEmpty
                    ? Center(
                        child: Column(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            Container(
                              padding: const EdgeInsets.all(24),
                              decoration: BoxDecoration(
                                color: scheme.surfaceContainerHighest,
                                shape: BoxShape.circle,
                              ),
                              child: Icon(Icons.note_alt_outlined,
                                  size: 64, color: scheme.outline),
                            ),
                            const SizedBox(height: 20),
                            Text(
                              _searchQuery.isNotEmpty ||
                                      _selectedTags.isNotEmpty
                                  ? 'Aucun résultat'
                                  : 'Aucune note pour l\'instant',
                              style: TextStyle(
                                  fontSize: 16,
                                  fontWeight: FontWeight.w600,
                                  color: scheme.outline),
                            ),
                            if (_searchQuery.isEmpty &&
                                _selectedTags.isEmpty) ...[
                              const SizedBox(height: 6),
                              Text(
                                'Appuie sur + pour créer ta première note',
                                style: TextStyle(
                                    fontSize: 13, color: scheme.outline),
                              ),
                            ],
                          ],
                        ),
                      )
                    : ListView.builder(
                        padding: const EdgeInsets.fromLTRB(12, 4, 12, 90),
                        itemCount: notes.length,
                        itemBuilder: (context, i) {
                          // Petite entrée animée par carte
                          return TweenAnimationBuilder<double>(
                            tween: Tween(begin: 0, end: 1),
                            duration:
                                Duration(milliseconds: 250 + (i * 40).clamp(0, 300)),
                            curve: Curves.easeOut,
                            builder: (context, value, child) => Opacity(
                              opacity: value,
                              child: Transform.translate(
                                offset: Offset(0, 16 * (1 - value)),
                                child: child,
                              ),
                            ),
                            child:
                                _NoteCard(note: notes[i], onTap: _openEditor),
                          );
                        },
                      ),
              ),
            ],
          );
        },
      ),
      floatingActionButton: FloatingActionButton.extended(
        heroTag: 'notes_fab',
        onPressed: () => _openEditor(),
        icon: const Icon(Icons.add),
        label: const Text('Nouvelle note'),
      ),
    );
  }

  PopupMenuItem<SortOption> _sortItem(
      SortOption opt, String label, IconData icon) {
    return PopupMenuItem(
      value: opt,
      child: Row(
        children: [
          Icon(icon, size: 18),
          const SizedBox(width: 10),
          Text(label),
          if (_sortOption == opt) ...[
            const Spacer(),
            const Icon(Icons.check, size: 18, color: Colors.green),
          ],
        ],
      ),
    );
  }
}

// ==================== CARTE DE NOTE ====================
class _NoteCard extends StatelessWidget {
  final Note note;
  final void Function({Note? note}) onTap;
  const _NoteCard({required this.note, required this.onTap});

  @override
  Widget build(BuildContext context) {
    final noteColor = Color(note.colorValue);
    final isLight = noteColor.computeLuminance() > 0.5;
    final textColor = isLight ? Colors.black87 : Colors.white;

    return Card(
      color: noteColor,
      elevation: 1.5,
      shadowColor: Colors.black26,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(18),
      ),
      margin: const EdgeInsets.symmetric(vertical: 6),
      child: InkWell(
        borderRadius: BorderRadius.circular(18),
        onTap: () => onTap(note: note),
        child: Padding(
          padding: const EdgeInsets.all(14),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Expanded(
                    child: Wrap(
                      spacing: 4,
                      runSpacing: 4,
                      children: note.tags.map((tag) {
                        return Container(
                          padding: const EdgeInsets.symmetric(
                              horizontal: 8, vertical: 3),
                          decoration: BoxDecoration(
                            color: Colors.black.withValues(alpha: 0.08),
                            borderRadius: BorderRadius.circular(6),
                          ),
                          child: Text(
                            tag,
                            style: TextStyle(
                                fontSize: 11,
                                fontWeight: FontWeight.w500,
                                color: textColor),
                          ),
                        );
                      }).toList(),
                    ),
                  ),
                  IconButton(
                    visualDensity: VisualDensity.compact,
                    icon: Icon(Icons.delete_outline, color: textColor),
                    onPressed: () =>
                        DatabaseHelper.instance.deleteNote(note.id!),
                  ),
                ],
              ),
              Text(
                note.title,
                style: TextStyle(
                  fontSize: 17,
                  fontWeight: FontWeight.bold,
                  color: textColor,
                ),
              ),
              const SizedBox(height: 6),
              Text(
                note.content,
                maxLines: 3,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(color: textColor.withValues(alpha: 0.85)),
              ),
              const SizedBox(height: 10),
              Row(
                children: [
                  Icon(Icons.schedule_rounded,
                      size: 13, color: textColor.withValues(alpha: 0.6)),
                  const SizedBox(width: 4),
                  Text(
                    DateFormat('dd/MM/yyyy HH:mm').format(note.createdAt),
                    style: TextStyle(
                        fontSize: 12,
                        color: textColor.withValues(alpha: 0.6)),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}

// ==================== ÉDITEUR DE NOTE ====================
class NoteEditorPage extends StatefulWidget {
  final Note? note;
  const NoteEditorPage({super.key, this.note});
  @override
  State<NoteEditorPage> createState() => _NoteEditorPageState();
}

class _NoteEditorPageState extends State<NoteEditorPage> {
  final _titleController = TextEditingController();
  final _contentController = TextEditingController();
  final _tagInputController = TextEditingController();
  List<String> _tags = [];
  int _selectedColor = 0xFFFFFFFF;
  bool _isSaving = false;

  @override
  void initState() {
    super.initState();
    if (widget.note != null) {
      _titleController.text = widget.note!.title;
      _contentController.text = widget.note!.content;
      _tags = List.from(widget.note!.tags);
      _selectedColor = widget.note!.colorValue;
    }
  }

  void _addTag(String tag) {
    final clean = tag.trim();
    if (clean.isEmpty || _tags.contains(clean)) return;
    setState(() {
      _tags.add(clean);
      _tagInputController.clear();
    });
  }

  Future<void> _saveNote() async {
    if (_titleController.text.trim().isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Le titre est obligatoire')),
      );
      return;
    }
    setState(() => _isSaving = true);
    final note = Note(
      id: widget.note?.id,
      title: _titleController.text.trim(),
      content: _contentController.text.trim(),
      createdAt: widget.note?.createdAt ?? DateTime.now(),
      tags: _tags,
      colorValue: _selectedColor,
    );
    try {
      if (widget.note == null) {
        await DatabaseHelper.instance.createNote(note);
      } else {
        await DatabaseHelper.instance.updateNote(note);
      }
      if (mounted) Navigator.pop(context);
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Erreur : $e')),
        );
        setState(() => _isSaving = false);
      }
    }
  }

  // ==================== IA RÉSUMER ====================
  Future<void> _summarizeWithAI() async {
    if (_contentController.text.trim().length < 30) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('La note doit faire au moins 30 caractères'),
        ),
      );
      return;
    }
    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (_) => const Center(
        child: Card(
          child: Padding(
            padding: EdgeInsets.all(24),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                CircularProgressIndicator(),
                SizedBox(height: 16),
                Text('Génération en cours...'),
              ],
            ),
          ),
        ),
      ),
    );

    try {
      final summary = await AIService.summarizeNote(
        title: _titleController.text.trim().isEmpty
            ? 'Sans titre'
            : _titleController.text.trim(),
        content: _contentController.text.trim(),
      );
      if (!mounted) return;
      Navigator.pop(context);

      showModalBottomSheet(
        context: context,
        isScrollControlled: true,
        shape: const RoundedRectangleBorder(
          borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
        ),
        builder: (ctx) => DraggableScrollableSheet(
          initialChildSize: 0.65,
          maxChildSize: 0.9,
          minChildSize: 0.4,
          expand: false,
          builder: (_, scrollController) => Padding(
            padding: const EdgeInsets.all(20),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Row(
                  children: [
                    Icon(Icons.auto_awesome,
                        color: Theme.of(context).colorScheme.primary),
                    const SizedBox(width: 8),
                    const Text(
                      'Résumé IA',
                      style: TextStyle(
                          fontSize: 22, fontWeight: FontWeight.bold),
                    ),
                    const Spacer(),
                    IconButton(
                      icon: const Icon(Icons.close),
                      onPressed: () => Navigator.pop(ctx),
                    ),
                  ],
                ),
                const Divider(height: 24),
                Expanded(
                  child: SingleChildScrollView(
                    controller: scrollController,
                    child: SelectableText(
                      summary,
                      style: const TextStyle(fontSize: 16, height: 1.6),
                    ),
                  ),
                ),
                const SizedBox(height: 16),
                Row(
                  children: [
                    Expanded(
                      child: OutlinedButton.icon(
                        icon: const Icon(Icons.copy_rounded),
                        label: const Text('Copier'),
                        onPressed: () {
                          Clipboard.setData(ClipboardData(text: summary));
                          ScaffoldMessenger.of(context).showSnackBar(
                            const SnackBar(
                              content: Text('Résumé copié'),
                              duration: Duration(seconds: 2),
                            ),
                          );
                        },
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: FilledButton.icon(
                        icon: const Icon(Icons.add_rounded),
                        label: const Text('Ajouter'),
                        onPressed: () {
                          setState(() {
                            _contentController.text =
                                '${_contentController.text}\n\n--- Résumé IA ---\n$summary';
                          });
                          Navigator.pop(ctx);
                        },
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ),
      );
    } catch (e) {
      if (!mounted) return;
      Navigator.pop(context);
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(e.toString().replaceAll('Exception: ', '')),
          backgroundColor: Colors.red,
        ),
      );
    }
  }

  // ==================== DICTÉE VOCALE ====================
  Future<void> _voiceInput() async {
      // Demander la permission micro
  final status = await Permission.microphone.request();
  if (status.isDenied || status.isPermanentlyDenied) {
    if (mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Permission microphone refusée')),
      );
    }
    return;
  }

    final speech = stt.SpeechToText();
    bool available = await speech.initialize(
      onError: (e) => debugPrint('Mic error: $e'),
    );

    if (!mounted) return;

    if (!available) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Reconnaissance vocale indisponible')),
      );
      return;
    }

    String recognized = '';
    bool dialogOpen = true;
    bool listenStarted = false;

    await showDialog(
      context: context,
      barrierDismissible: false,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setDialogState) {
          if (!listenStarted) {
            listenStarted = true;
            speech.listen(
              listenOptions: stt.SpeechListenOptions(localeId: 'fr_FR'),
              onResult: (result) {
                if (!dialogOpen) return;
                setDialogState(() => recognized = result.recognizedWords);
              },
            );
          }
          Future<void> stopAndClose({bool cancel = false}) async {
            dialogOpen = false;
            if (cancel) recognized = '';
            await speech.stop();
            if (ctx.mounted) Navigator.pop(ctx);
          }

          return AlertDialog(
            title: Row(
              children: const [
                Icon(Icons.mic, color: Colors.red),
                SizedBox(width: 8),
                Text('Dictée vocale'),
              ],
            ),
            content: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                const _PulsingMic(),
                const SizedBox(height: 20),
                Container(
                  constraints: const BoxConstraints(minHeight: 80),
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: Colors.grey.withValues(alpha: 0.1),
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Text(
                    recognized.isEmpty ? 'Parle maintenant...' : recognized,
                    style: TextStyle(
                      fontSize: 16,
                      color: recognized.isEmpty ? Colors.grey : null,
                    ),
                  ),
                ),
              ],
            ),
            actions: [
              TextButton(
                onPressed: () => stopAndClose(cancel: true),
                child: const Text('Annuler'),
              ),
              FilledButton.icon(
                icon: const Icon(Icons.check),
                label: const Text('Ajouter'),
                onPressed: () => stopAndClose(),
              ),
            ],
          );
        },
      ),
    );

    dialogOpen = false;
    if (speech.isListening) await speech.stop();

    if (recognized.trim().isNotEmpty && mounted) {
      setState(() {
        final current = _contentController.text;
        _contentController.text =
            current.isEmpty ? recognized : '$current\n$recognized';
      });
    }
  }

  // ==================== EXPORT PDF ====================
  Future<void> _exportToPdf() async {
    if (_titleController.text.trim().isEmpty &&
        _contentController.text.trim().isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('La note est vide')),
      );
      return;
    }
    try {
      final user = AuthService.currentUser;
      final authorName =
          user?.displayName ?? user?.email?.split('@').first ?? 'Étudiant';

      final note = Note(
        id: widget.note?.id,
        title: _titleController.text.trim().isEmpty
            ? 'Sans titre'
            : _titleController.text.trim(),
        content: _contentController.text.trim(),
        createdAt: widget.note?.createdAt ?? DateTime.now(),
        tags: _tags,
        colorValue: _selectedColor,
      );
      await PdfService.exportNote(note: note, authorName: authorName);
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
            content: Text('Erreur PDF : $e'), backgroundColor: Colors.red),
      );
    }
  }

  // ==================== DIALOG AJOUT TAG ====================
  Future<void> _showAddTagDialog() async {
    final allNotes = await DatabaseHelper.instance.notesStream().first;
    final allUsedTags = allNotes.expand((n) => n.tags).toSet();
    final suggestions = {...SuggestedTags.defaults, ...allUsedTags}
        .where((t) => !_tags.contains(t))
        .toList()
      ..sort();

    if (!mounted) return;

    await showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setSheetState) {
          return Padding(
            padding: EdgeInsets.only(
              left: 20,
              right: 20,
              top: 20,
              bottom: MediaQuery.of(ctx).viewInsets.bottom + 20,
            ),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(
                  'Ajouter un tag',
                  style:
                      TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
                ),
                const SizedBox(height: 16),
                TextField(
                  controller: _tagInputController,
                  autofocus: true,
                  textInputAction: TextInputAction.done,
                  decoration: InputDecoration(
                    hintText: 'Nouveau tag',
                    border: const OutlineInputBorder(),
                    suffixIcon: IconButton(
                      icon: const Icon(Icons.add),
                      onPressed: () {
                        _addTag(_tagInputController.text);
                        Navigator.pop(ctx);
                      },
                    ),
                  ),
                  onSubmitted: (v) {
                    _addTag(v);
                    Navigator.pop(ctx);
                  },
                ),
                if (suggestions.isNotEmpty) ...[
                  const SizedBox(height: 16),
                  const Text('Suggestions',
                      style: TextStyle(fontWeight: FontWeight.w600)),
                  const SizedBox(height: 8),
                  Wrap(
                    spacing: 6,
                    runSpacing: 6,
                    children: suggestions.map((tag) {
                      return ActionChip(
                        label: Text(tag),
                        onPressed: () {
                          _addTag(tag);
                          Navigator.pop(ctx);
                        },
                      );
                    }).toList(),
                  ),
                ],
              ],
            ),
          );
        },
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Color(_selectedColor),
      appBar: AppBar(
        backgroundColor: Color(_selectedColor),
        title: Text(widget.note == null ? 'Nouvelle Note' : 'Modifier Note'),
        actions: [
          IconButton(
            tooltip: 'Dictée vocale',
            icon: const Icon(Icons.mic_rounded, color: Colors.red),
            onPressed: _voiceInput,
          ),
          IconButton(
            tooltip: 'Résumer avec l\'IA',
            icon: Icon(Icons.auto_awesome,
                color: Theme.of(context).colorScheme.primary),
            onPressed: _summarizeWithAI,
          ),
          IconButton(
            icon: _isSaving
                ? const SizedBox(
                    width: 20,
                    height: 20,
                    child: CircularProgressIndicator(strokeWidth: 2),
                  )
                : const Icon(Icons.save),
            onPressed: _isSaving ? null : _saveNote,
          ),
          PopupMenuButton<String>(
            tooltip: 'Plus d\'options',
            onSelected: (value) {
              if (value == 'pdf') _exportToPdf();
            },
            itemBuilder: (_) => [
              const PopupMenuItem(
                value: 'pdf',
                child: Row(
                  children: [
                    Icon(Icons.picture_as_pdf_rounded, color: Colors.red),
                    SizedBox(width: 10),
                    Text('Exporter en PDF'),
                  ],
                ),
              ),
            ],
          ),
        ],
      ),
      body: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text('Couleur',
                style: TextStyle(fontWeight: FontWeight.w600)),
            const SizedBox(height: 8),
            SizedBox(
              height: 40,
              child: ListView(
                scrollDirection: Axis.horizontal,
                children: NoteColors.palette.map((c) {
                  final selected = c == _selectedColor;
                  return GestureDetector(
                    onTap: () => setState(() => _selectedColor = c),
                    child: AnimatedContainer(
                      duration: const Duration(milliseconds: 200),
                      width: 40,
                      height: 40,
                      margin: const EdgeInsets.only(right: 10),
                      decoration: BoxDecoration(
                        color: Color(c),
                        shape: BoxShape.circle,
                        border: Border.all(
                          color: selected
                              ? Colors.black
                              : Colors.grey.shade400,
                          width: selected ? 3 : 1,
                        ),
                      ),
                      child: selected
                          ? const Icon(Icons.check, color: Colors.black)
                          : null,
                    ),
                  );
                }).toList(),
              ),
            ),
            const SizedBox(height: 16),
            const Text('Tags',
                style: TextStyle(fontWeight: FontWeight.w600)),
            const SizedBox(height: 8),
            Wrap(
              spacing: 6,
              runSpacing: 6,
              children: [
                ..._tags.map((tag) => Chip(
                      label: Text(tag),
                      deleteIcon: const Icon(Icons.close, size: 16),
                      onDeleted: () => setState(() => _tags.remove(tag)),
                    )),
                ActionChip(
                  avatar: const Icon(Icons.add, size: 18),
                  label: const Text('Ajouter'),
                  onPressed: _showAddTagDialog,
                ),
              ],
            ),
            const SizedBox(height: 16),
            TextField(
              controller: _titleController,
              decoration: const InputDecoration(
                labelText: 'Titre',
                filled: false,
                border: OutlineInputBorder(),
              ),
            ),
            const SizedBox(height: 12),
            Expanded(
              child: TextField(
                controller: _contentController,
                maxLines: null,
                expands: true,
                textAlignVertical: TextAlignVertical.top,
                decoration: const InputDecoration(
                  labelText: 'Contenu',
                  alignLabelWithHint: true,
                  filled: false,
                  border: OutlineInputBorder(),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

// ==================== ANIMATION MIC ====================
class _PulsingMic extends StatefulWidget {
  const _PulsingMic();
  @override
  State<_PulsingMic> createState() => _PulsingMicState();
}

class _PulsingMicState extends State<_PulsingMic>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller = AnimationController(
    vsync: this,
    duration: const Duration(seconds: 1),
  )..repeat(reverse: true);

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: _controller,
      builder: (context, child) {
        final scale = 1 + (_controller.value * 0.3);
        return Container(
          width: 70 * scale,
          height: 70 * scale,
          decoration: BoxDecoration(
            color: Colors.red.withValues(alpha: 0.2 / scale),
            shape: BoxShape.circle,
          ),
          child: Center(
            child: Container(
              width: 50,
              height: 50,
              decoration: const BoxDecoration(
                color: Colors.red,
                shape: BoxShape.circle,
              ),
              child: const Icon(Icons.mic, color: Colors.white, size: 28),
            ),
          ),
        );
      },
    );
  }
}