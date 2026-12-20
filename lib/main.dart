import 'dart:convert';
import 'dart:io';

import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:path_provider/path_provider.dart';

void main() {
  runApp(const CinemaApp());
}

enum MediaType { movie, series }

class MediaItem {
  final String id;
  final String title;
  final MediaType type;
  final int year;
  final String genre;
  final String quality;
  final String rating;
  final String description;
  final String posterPath; // Local file path or http/https URL
  final String downloadUrl;

  const MediaItem({
    required this.id,
    required this.title,
    required this.type,
    required this.year,
    required this.genre,
    required this.quality,
    required this.rating,
    required this.description,
    required this.posterPath,
    required this.downloadUrl,
  });

  MediaItem copyWith({
    String? id,
    String? title,
    MediaType? type,
    int? year,
    String? genre,
    String? quality,
    String? rating,
    String? description,
    String? posterPath,
    String? downloadUrl,
  }) {
    return MediaItem(
      id: id ?? this.id,
      title: title ?? this.title,
      type: type ?? this.type,
      year: year ?? this.year,
      genre: genre ?? this.genre,
      quality: quality ?? this.quality,
      rating: rating ?? this.rating,
      description: description ?? this.description,
      posterPath: posterPath ?? this.posterPath,
      downloadUrl: downloadUrl ?? this.downloadUrl,
    );
  }

  Map<String, dynamic> toJson() => {
        'id': id,
        'title': title,
        'type': type.name,
        'year': year,
        'genre': genre,
        'quality': quality,
        'rating': rating,
        'description': description,
        'posterPath': posterPath,
        'downloadUrl': downloadUrl,
      };

  factory MediaItem.fromJson(Map<String, dynamic> json) => MediaItem(
        id: json['id'] as String? ?? '',
        title: json['title'] as String? ?? '',
        type: (json['type'] == 'series') ? MediaType.series : MediaType.movie,
        year: (json['year'] as num?)?.toInt() ?? 2025,
        genre: json['genre'] as String? ?? 'درام',
        quality: json['quality'] as String? ?? '1080p WEB-DL',
        rating: json['rating'] as String? ?? '8.0',
        description: json['description'] as String? ?? '',
        posterPath: json['posterPath'] as String? ?? '',
        downloadUrl: json['downloadUrl'] as String? ?? '',
      );
}

class CinemaApp extends StatelessWidget {
  const CinemaApp({super.key});

  @override
  Widget build(BuildContext context) {
    return Directionality(
      textDirection: TextDirection.rtl,
      child: MaterialApp(
        debugShowCheckedModeBanner: false,
        title: 'سینما لینک',
        theme: ThemeData(
          useMaterial3: true,
          brightness: Brightness.dark,
          scaffoldBackgroundColor: const Color(0xFF0B0E14),
          colorScheme: const ColorScheme.dark(
            primary: Color(0xFFE50914),
            secondary: Color(0xFF38BDF8),
            surface: Color(0xFF141923),
          ),
        ),
        home: const HomeShell(),
      ),
    );
  }
}

class HomeShell extends StatefulWidget {
  const HomeShell({super.key});

  @override
  State<HomeShell> createState() => _HomeShellState();
}

class _HomeShellState extends State<HomeShell> {
  List<MediaItem> _items = [];
  bool _loading = true;
  bool _adminMode = false;
  String _search = '';
  MediaType? _filterType;

  @override
  void initState() {
    super.initState();
    _loadData();
  }

  Future<File> _storageFile() async {
    final dir = await getApplicationSupportDirectory();
    return File('${dir.path}${Platform.pathSeparator}catalog.json');
  }

  Future<void> _loadData() async {
    try {
      final file = await _storageFile();
      if (await file.exists()) {
        final raw = await file.readAsString();
        final list = jsonDecode(raw) as List<dynamic>;
        _items = list
            .map((e) => MediaItem.fromJson(e as Map<String, dynamic>))
            .toList();
      } else {
        _items = _sampleData();
        await _saveData();
      }
    } catch (_) {
      _items = _sampleData();
    }
    if (mounted) setState(() => _loading = false);
  }

  Future<void> _saveData() async {
    final file = await _storageFile();
    await file.writeAsString(
      jsonEncode(_items.map((e) => e.toJson()).toList()),
      flush: true,
    );
  }

  List<MediaItem> _sampleData() => [
        const MediaItem(
          id: '1',
          title: 'میان‌ستاره‌ای',
          type: MediaType.movie,
          year: 2014,
          genre: 'علمی تخیلی',
          quality: '4K BluRay',
          rating: '8.7',
          description: 'گروهی از کاوشگران برای یافتن آینده بشر وارد کرم‌چاله می‌شوند.',
          posterPath: 'https://image.tmdb.org/t/p/w500/gEU2QniE6E77NI6lCU6MxlNBvIx.jpg',
          downloadUrl: 'https://example.com/downloads/interstellar-4k.mkv',
        ),
        const MediaItem(
          id: '2',
          title: 'بریکینگ بد',
          type: MediaType.series,
          year: 2008,
          genre: 'جنایی، درام',
          quality: '1080p WEB-DL',
          rating: '9.5',
          description: 'معلم شیمی پس از تشخیص بیماری وارد دنیای خطرناک تولید مواد می‌شود.',
          posterPath: 'https://image.tmdb.org/t/p/w500/ggFHVNu6YYI5L9pCfOacjizRGt.jpg',
          downloadUrl: 'https://example.com/downloads/breaking-bad-s01.zip',
        ),
      ];

  Future<void> _upsertItem(MediaItem item) async {
    final idx = _items.indexWhere((e) => e.id == item.id);
    setState(() {
      if (idx >= 0) {
        _items[idx] = item;
      } else {
        _items.insert(0, item);
      }
    });
    await _saveData();
  }

  Future<void> _deleteItem(String id) async {
    setState(() => _items.removeWhere((e) => e.id == id));
    await _saveData();
  }

  Future<void> _toggleAdmin() async {
    if (_adminMode) {
      setState(() => _adminMode = false);
      return;
    }
    final ok = await showDialog<bool>(
      context: context,
      builder: (_) => const _PinDialog(),
    );
    if (ok == true && mounted) {
      setState(() => _adminMode = true);
    }
  }

  List<MediaItem> get _filteredItems {
    return _items.where((item) {
      final matchesType = _filterType == null || item.type == _filterType;
      final q = _search.trim().toLowerCase();
      final matchesQuery = q.isEmpty ||
          item.title.toLowerCase().contains(q) ||
          item.genre.toLowerCase().contains(q);
      return matchesType && matchesQuery;
    }).toList();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        backgroundColor: const Color(0xFF101520),
        title: Row(
          children: [
            const Icon(Icons.movie_filter_rounded, color: Color(0xFFE50914)),
            const SizedBox(width: 10),
            const Text('سینما لینک', style: TextStyle(fontWeight: FontWeight.bold)),
            const SizedBox(width: 12),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
              decoration: BoxDecoration(
                color: Colors.white10,
                borderRadius: BorderRadius.circular(8),
              ),
              child: Text(
                _adminMode ? 'پنل مدیریت' : 'ویترین کاربران',
                style: const TextStyle(fontSize: 12),
              ),
            ),
          ],
        ),
        actions: [
          if (_adminMode)
            Padding(
              padding: const EdgeInsets.only(left: 8),
              child: FilledButton.icon(
                onPressed: () => _openEditor(null),
                icon: const Icon(Icons.add),
                label: const Text('افزودن عنوان'),
              ),
            ),
          TextButton.icon(
            onPressed: _toggleAdmin,
            icon: Icon(_adminMode ? Icons.logout : Icons.admin_panel_settings),
            label: Text(_adminMode ? 'خروج از مدیریت' : 'مدیریت'),
          ),
          const SizedBox(width: 10),
        ],
      ),
      body: _loading
          ? const Center(child: CircularProgressIndicator())
          : Column(
              children: [
                _buildToolbar(),
                Expanded(
                  child: _filteredItems.isEmpty
                      ? const Center(child: Text('موردی پیدا نشد.'))
                      : GridView.builder(
                          padding: const EdgeInsets.all(18),
                          gridDelegate:
                              const SliverGridDelegateWithMaxCrossAxisExtent(
                            maxCrossAxisExtent: 260,
                            childAspectRatio: 0.62,
                            crossAxisSpacing: 16,
                            mainAxisSpacing: 16,
                          ),
                          itemCount: _filteredItems.length,
                          itemBuilder: (_, i) => _MediaCard(
                            item: _filteredItems[i],
                            adminMode: _adminMode,
                            onCopy: () => _copyLink(_filteredItems[i]),
                            onEdit: () => _openEditor(_filteredItems[i]),
                            onDelete: () => _deleteItem(_filteredItems[i].id),
                          ),
                        ),
                ),
              ],
            ),
    );
  }

  Widget _buildToolbar() {
    return Container(
      padding: const EdgeInsets.fromLTRB(18, 14, 18, 10),
      color: const Color(0xFF0E131D),
      child: Wrap(
        spacing: 12,
        runSpacing: 10,
        crossAxisAlignment: WrapCrossAlignment.center,
        children: [
          SizedBox(
            width: 320,
            child: TextField(
              onChanged: (v) => setState(() => _search = v),
              decoration: InputDecoration(
                hintText: 'جستجو بر اساس نام یا ژانر...',
                prefixIcon: const Icon(Icons.search),
                filled: true,
                fillColor: const Color(0xFF182030),
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(12),
                  borderSide: BorderSide.none,
                ),
              ),
            ),
          ),
          ChoiceChip(
            label: const Text('همه'),
            selected: _filterType == null,
            onSelected: (_) => setState(() => _filterType = null),
          ),
          ChoiceChip(
            label: const Text('فیلم'),
            selected: _filterType == MediaType.movie,
            onSelected: (_) => setState(() => _filterType = MediaType.movie),
          ),
          ChoiceChip(
            label: const Text('سریال'),
            selected: _filterType == MediaType.series,
            onSelected: (_) => setState(() => _filterType = MediaType.series),
          ),
        ],
      ),
    );
  }

  Future<void> _copyLink(MediaItem item) async {
    await Clipboard.setData(ClipboardData(text: item.downloadUrl));
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text('لینک «${item.title}» کپی شد.')),
    );
  }

  Future<void> _openEditor(MediaItem? existing) async {
    final result = await showDialog<MediaItem>(
      context: context,
      builder: (_) => _MediaEditorDialog(existing: existing),
    );
    if (result != null) {
      await _upsertItem(result);
    }
  }
}

class _MediaCard extends StatelessWidget {
  final MediaItem item;
  final bool adminMode;
  final VoidCallback onCopy;
  final VoidCallback onEdit;
  final VoidCallback onDelete;

  const _MediaCard({
    required this.item,
    required this.adminMode,
    required this.onCopy,
    required this.onEdit,
    required this.onDelete,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: BoxDecoration(
        color: const Color(0xFF141B29),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: Colors.white10),
      ),
      clipBehavior: Clip.antiAlias,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Expanded(
            child: Stack(
              fit: StackFit.expand,
              children: [
                _PosterImage(path: item.posterPath),
                Positioned(
                  top: 8,
                  right: 8,
                  child: Container(
                    padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                    decoration: BoxDecoration(
                      color: Colors.black87,
                      borderRadius: BorderRadius.circular(8),
                    ),
                    child: Text(
                      item.type == MediaType.movie ? 'فیلم' : 'سریال',
                      style: const TextStyle(fontSize: 11),
                    ),
                  ),
                ),
                Positioned(
                  top: 8,
                  left: 8,
                  child: Container(
                    padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                    decoration: BoxDecoration(
                      color: const Color(0xFFE50914),
                      borderRadius: BorderRadius.circular(8),
                    ),
                    child: Text(
                      '★ ${item.rating}',
                      style: const TextStyle(
                        fontSize: 11,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
          Padding(
            padding: const EdgeInsets.all(12),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  item.title,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 15),
                ),
                const SizedBox(height: 4),
                Text(
                  '${item.year} • ${item.genre} • ${item.quality}',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(color: Colors.white60, fontSize: 12),
                ),
                if (item.description.isNotEmpty) ...[
                  const SizedBox(height: 6),
                  Text(
                    item.description,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(color: Colors.white70, fontSize: 11.5),
                  ),
                ],
                const SizedBox(height: 10),
                Row(
                  children: [
                    Expanded(
                      child: FilledButton.icon(
                        onPressed: onCopy,
                        icon: const Icon(Icons.copy, size: 16),
                        label: const Text('کپی لینک'),
                      ),
                    ),
                    if (adminMode) ...[
                      const SizedBox(width: 6),
                      IconButton(
                        onPressed: onEdit,
                        icon: const Icon(Icons.edit, size: 20),
                        tooltip: 'ویرایش',
                      ),
                      IconButton(
                        onPressed: onDelete,
                        icon: const Icon(Icons.delete_outline, size: 20),
                        tooltip: 'حذف',
                      ),
                    ],
                  ],
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _PosterImage extends StatelessWidget {
  final String path;
  const _PosterImage({required this.path});

  @override
  Widget build(BuildContext context) {
    final trimmed = path.trim();
    if (trimmed.isEmpty) {
      return _fallback();
    }
    if (trimmed.startsWith('http://') || trimmed.startsWith('https://')) {
      return Image.network(
        trimmed,
        fit: BoxFit.cover,
        errorBuilder: (_, __, ___) => _fallback(),
      );
    }
    final file = File(trimmed);
    if (file.existsSync()) {
      return Image.file(
        file,
        fit: BoxFit.cover,
        errorBuilder: (_, __, ___) => _fallback(),
      );
    }
    return _fallback();
  }

  Widget _fallback() {
    return Container(
      color: const Color(0xFF1E2638),
      child: const Center(
        child: Icon(Icons.broken_image_outlined, size: 42, color: Colors.white38),
      ),
    );
  }
}

class _PinDialog extends StatefulWidget {
  const _PinDialog();

  @override
  State<_PinDialog> createState() => _PinDialogState();
}

class _PinDialogState extends State<_PinDialog> {
  final _ctrl = TextEditingController();
  String? _error;

  void _submit() {
    if (_ctrl.text.trim() == '1234') {
      Navigator.pop(context, true);
    } else {
      setState(() => _error = 'رمز اشتباه است (پیش‌فرض: 1234)');
    }
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: const Text('ورود به پنل مدیریت'),
      content: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          TextField(
            controller: _ctrl,
            obscureText: true,
            onSubmitted: (_) => _submit(),
            decoration: InputDecoration(
              labelText: 'رمز مدیریت',
              errorText: _error,
            ),
          ),
        ],
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context, false),
          child: const Text('لغو'),
        ),
        FilledButton(onPressed: _submit, child: const Text('ورود')),
      ],
    );
  }
}

class _MediaEditorDialog extends StatefulWidget {
  final MediaItem? existing;
  const _MediaEditorDialog({this.existing});

  @override
  State<_MediaEditorDialog> createState() => _MediaEditorDialogState();
}

class _MediaEditorDialogState extends State<_MediaEditorDialog> {
  late final TextEditingController _title;
  late final TextEditingController _year;
  late final TextEditingController _genre;
  late final TextEditingController _quality;
  late final TextEditingController _rating;
  late final TextEditingController _desc;
  late final TextEditingController _poster;
  late final TextEditingController _url;
  late MediaType _type;

  @override
  void initState() {
    super.initState();
    final e = widget.existing;
    _type = e?.type ?? MediaType.movie;
    _title = TextEditingController(text: e?.title ?? '');
    _year = TextEditingController(text: (e?.year ?? 2026).toString());
    _genre = TextEditingController(text: e?.genre ?? 'اکشن');
    _quality = TextEditingController(text: e?.quality ?? '1080p WEB-DL');
    _rating = TextEditingController(text: e?.rating ?? '8.5');
    _desc = TextEditingController(text: e?.description ?? '');
    _poster = TextEditingController(text: e?.posterPath ?? '');
    _url = TextEditingController(text: e?.downloadUrl ?? '');
  }

  Future<void> _pickPoster() async {
    final res = await FilePicker.platform.pickFiles(type: FileType.image);
    final path = res?.files.single.path;
    if (path != null) {
      setState(() => _poster.text = path);
    }
  }

  void _save() {
    if (_title.text.trim().isEmpty || _url.text.trim().isEmpty) return;
    final item = MediaItem(
      id: widget.existing?.id ?? DateTime.now().millisecondsSinceEpoch.toString(),
      title: _title.text.trim(),
      type: _type,
      year: int.tryParse(_year.text.trim()) ?? 2026,
      genre: _genre.text.trim().isEmpty ? 'عمومی' : _genre.text.trim(),
      quality: _quality.text.trim().isEmpty ? '1080p' : _quality.text.trim(),
      rating: _rating.text.trim().isEmpty ? '8.0' : _rating.text.trim(),
      description: _desc.text.trim(),
      posterPath: _poster.text.trim(),
      downloadUrl: _url.text.trim(),
    );
    Navigator.pop(context, item);
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: Text(widget.existing == null ? 'افزودن فیلم / سریال' : 'ویرایش عنوان'),
      content: SizedBox(
        width: 480,
        child: SingleChildScrollView(
          child: Column(
            children: [
              DropdownButtonFormField<MediaType>(
                value: _type,
                decoration: const InputDecoration(labelText: 'نوع'),
                items: const [
                  DropdownMenuItem(value: MediaType.movie, child: Text('فیلم')),
                  DropdownMenuItem(value: MediaType.series, child: Text('سریال')),
                ],
                onChanged: (v) => setState(() => _type = v ?? MediaType.movie),
              ),
              TextField(controller: _title, decoration: const InputDecoration(labelText: 'عنوان *')),
              Row(
                children: [
                  Expanded(child: TextField(controller: _year, decoration: const InputDecoration(labelText: 'سال'))),
                  const SizedBox(width: 10),
                  Expanded(child: TextField(controller: _rating, decoration: const InputDecoration(labelText: 'امتیاز'))),
                ],
              ),
              Row(
                children: [
                  Expanded(child: TextField(controller: _genre, decoration: const InputDecoration(labelText: 'ژانر'))),
                  const SizedBox(width: 10),
                  Expanded(child: TextField(controller: _quality, decoration: const InputDecoration(labelText: 'کیفیت'))),
                ],
              ),
              Row(
                children: [
                  Expanded(
                    child: TextField(
                      controller: _poster,
                      decoration: const InputDecoration(labelText: 'مسیر پوستر یا لینک عکس'),
                    ),
                  ),
                  const SizedBox(width: 8),
                  OutlinedButton.icon(
                    onPressed: _pickPoster,
                    icon: const Icon(Icons.upload_file),
                    label: const Text('انتخاب عکس'),
                  ),
                ],
              ),
              TextField(controller: _url, decoration: const InputDecoration(labelText: 'لینک دانلود *')),
              TextField(
                controller: _desc,
                maxLines: 3,
                decoration: const InputDecoration(labelText: 'توضیحات'),
              ),
            ],
          ),
        ),
      ),
      actions: [
        TextButton(onPressed: () => Navigator.pop(context), child: const Text('لغو')),
        FilledButton(onPressed: _save, child: const Text('ذخیره')),
      ],
    );
  }
}
