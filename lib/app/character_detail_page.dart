import 'package:material_ui/material_ui.dart';

import '../story_player/data/asset_store.dart';
import 'app_theme.dart';
import 'character_archive_data.dart';
import 'character_archive_widgets.dart';

class CharacterDetailPage extends StatefulWidget {
  const CharacterDetailPage({
    super.key,
    required this.person,
    required this.index,
    required this.repository,
    required this.store,
    this.onReplay,
  });
  final CharacterSummary person;
  final CharacterIndex index;
  final CharacterRepository repository;
  final AssetStore store;
  final CharacterReplay? onReplay;
  @override
  State<CharacterDetailPage> createState() => _CharacterDetailPageState();
}

class _CharacterDetailPageState extends State<CharacterDetailPage> {
  late Future<CharacterDetail> _future = widget.repository.loadDetail(
    widget.person,
  );
  late String _form = widget.person.forms.firstOrNull?.id ?? '';
  final _expandedChapters = <String>{};
  bool _opening = false;
  String _chapterQuery = '';
  int _artIndex = 0;

  Future<void> _replay(CharacterStory story, CharacterSnippet snippet) async {
    if (_opening || widget.onReplay == null) return;
    setState(() => _opening = true);
    try {
      await widget.onReplay!(story, snippet);
    } on Object {
      if (mounted) {
        ScaffoldMessenger.of(context)
            .showSnackBar(const SnackBar(content: Text('Tidak dapat membuka cerita ini, periksa jaringan lalu coba lagi.')));
      }
    } finally {
      if (mounted) setState(() => _opening = false);
    }
  }

  Widget _identity() {
    final form = widget.person.forms.where((f) => f.id == _form).firstOrNull;
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 12),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          if (widget.person.forms.length > 1) ...[
            DropdownButtonFormField<String>(
              initialValue: _form,
              isExpanded: true,
              decoration: const InputDecoration(labelText: 'Bentuk Karakter'),
              items: widget.person.forms
                  .map(
                    (f) => DropdownMenuItem(
                      value: f.id,
                      child: Text(
                        '${f.name} · ${f.profession}',
                        overflow: TextOverflow.ellipsis,
                      ),
                    ),
                  )
                  .toList(),
              onChanged: (id) {
                if (id != null) {
                  setState(() {
                    _form = id;
                    _artIndex = 0;
                  });
                }
              },
            ),
            const SizedBox(height: 8),
          ],
          Wrap(
            spacing: 12,
            runSpacing: 4,
            children: [
              Text(
                form == null ? 'Karakter Cerita' : '${form.profession} · ${form.rarity} Bintang',
              ),
              if (widget.person.faction.isNotEmpty) Text(widget.person.faction),
              Text(
                'Teridentifikasi ${widget.person.storyCount} cerita · ${widget.person.lineCount} baris',
              ),
            ],
          ),
        ],
      ),
    );
  }

  List<CharacterArtwork> _arts(CharacterDetail detail) => detail.artwork
      .where(
        (art) =>
            art.kind != 'avatar' && (art.formId.isEmpty || art.formId == _form),
      )
      .toList();

  Widget _portrait(String url, {double height = 320}) => SizedBox(
    height: height,
    child: CharacterPortrait(
      store: widget.store,
      url: url,
      name: widget.person.name,
    ),
  );

  Widget _profile(CharacterDetail detail) {
    final profile = detail.profile.where((p) => p.appliesTo(_form)).toList();
    final arts = _arts(detail);
    return ListView(
      padding: const EdgeInsets.fromLTRB(20, 8, 20, 32),
      children: [
        _portrait(arts.firstOrNull?.url ?? widget.person.portraitUrl),
        if (widget.person.appellation.isNotEmpty)
          Padding(
            padding: const EdgeInsets.symmetric(vertical: 12),
            child: Text(
              widget.person.appellation,
              textAlign: TextAlign.center,
              style: TextStyle(color: AppColors.of(context).subtext),
            ),
          ),
        if (widget.person.aliases.isNotEmpty)
          Padding(
            padding: const EdgeInsets.only(bottom: 16),
            child: SelectableText('Nama lain: ${widget.person.aliases.join(', ')}'),
          ),
        if (profile.isEmpty)
          const Padding(
            padding: EdgeInsets.all(24),
            child: Text('Bentuk ini belum memiliki data arsip yang dapat ditampilkan.'),
          ),
        for (final section in profile)
          Card(
            child: ExpansionTile(
              key: ValueKey('${_form}_${detail.profile.indexOf(section)}'),
              initiallyExpanded: true,
              title: Text(section.title.isEmpty ? 'Data Arsip' : section.title),
              children: [
                Padding(
                  padding: const EdgeInsets.fromLTRB(16, 0, 16, 20),
                  child: Align(
                    alignment: Alignment.centerLeft,
                    child: SelectableText(
                      characterPlainText(section.text),
                      style: const TextStyle(height: 1.7),
                    ),
                  ),
                ),
              ],
            ),
          ),
        const SizedBox(height: 20),
        Text(
          'Sumber data: PRTS Wiki / data publik game. Teks mengikuti update aplikasi; catatan kemunculan hanya mencakup dialog yang teridentifikasi.',
          style: TextStyle(
            color: AppColors.of(context).subtext,
            fontSize: 12,
            height: 1.5,
          ),
        ),
      ],
    );
  }

  Future<void> _zoom(String url) async => showDialog<void>(
    context: context,
    builder: (context) => Dialog.fullscreen(
      child: Scaffold(
        appBar: AppBar(title: Text(widget.person.name)),
        body: InteractiveViewer(
          minScale: 1,
          maxScale: 4,
          child: SizedBox.expand(
            child: CharacterPortrait(
              store: widget.store,
              url: url,
              name: widget.person.name,
            ),
          ),
        ),
      ),
    ),
  );

  Widget _gallery(CharacterDetail detail) {
    final arts = _arts(detail);
    if (arts.isEmpty) {
      return const Center(
        child: Padding(
          padding: EdgeInsets.all(24),
          child: Text('Belum ada artwork yang lolos verifikasi. Gambar yang hilang tidak memengaruhi pembacaan arsip.', textAlign: TextAlign.center),
        ),
      );
    }
    final selected = arts[_artIndex.clamp(0, arts.length - 1)];
    return ListView(
      padding: const EdgeInsets.fromLTRB(20, 16, 20, 32),
      children: [
        Wrap(
          spacing: 8,
          runSpacing: 8,
          children: [
            for (var i = 0; i < arts.length; i++)
              ChoiceChip(
                label: Text(
                  '${arts[i].label}${arts[i].kind == 'avg' ? ' ${i + 1}' : ''}',
                ),
                selected: arts[i] == selected,
                onSelected: (_) => setState(() => _artIndex = i),
              ),
          ],
        ),
        const SizedBox(height: 16),
        _portrait(selected.url, height: 440),
        const SizedBox(height: 12),
        OutlinedButton.icon(
          onPressed: () => _zoom(selected.url),
          icon: const Icon(Icons.zoom_in),
          label: const Text('Perbesar'),
        ),
        const SizedBox(height: 12),
        Text(
          'Gambar dimuat dari internet sesuai kebutuhan; gambar yang sudah dimuat masuk ke cache bersama.',
          textAlign: TextAlign.center,
          style: TextStyle(color: AppColors.of(context).subtext, fontSize: 12),
        ),
      ],
    );
  }

  Widget _appearance(CharacterAppearance appearance, CharacterStory story) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(
              story.title.isEmpty ? story.path : story.title,
              style: const TextStyle(fontWeight: FontWeight.w700),
            ),
            const SizedBox(height: 6),
            Text(
              '${appearance.lineCount} baris teridentifikasi',
              style: TextStyle(
                color: AppColors.of(context).subtext,
                fontSize: 12,
              ),
            ),
            for (final snippet in appearance.snippets)
              Padding(
                padding: const EdgeInsets.only(top: 16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Text(
                      snippet.speaker,
                      style: TextStyle(
                        color: AppColors.of(context).subtext,
                        fontSize: 12,
                      ),
                    ),
                    const SizedBox(height: 4),
                    SelectableText(
                      characterPlainText(snippet.text),
                      style: const TextStyle(height: 1.6),
                    ),
                    if (widget.onReplay != null)
                      Align(
                        alignment: Alignment.centerRight,
                        child: TextButton.icon(
                          onPressed: _opening
                              ? null
                              : () => _replay(story, snippet),
                          icon: const Icon(Icons.play_circle_outline, size: 20),
                          label: const Text('Putar Ulang di Sini'),
                        ),
                      ),
                  ],
                ),
              ),
          ],
        ),
      ),
    );
  }

  Widget _appearances(CharacterDetail detail) {
    final query = _chapterQuery.trim().toLowerCase();
    final groups = <String, List<CharacterAppearance>>{};
    for (final appearance in detail.appearances) {
      final story = widget.index.stories[appearance.story];
      if (story == null ||
          !'${story.chapter} ${story.title}'.toLowerCase().contains(query)) {
        continue;
      }
      groups.putIfAbsent(story.chapter, () => []).add(appearance);
    }
    return CustomScrollView(
      slivers: [
        SliverPadding(
          padding: const EdgeInsets.fromLTRB(20, 16, 20, 12),
          sliver: SliverToBoxAdapter(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                TextField(
                  onChanged: (value) => setState(() => _chapterQuery = value),
                  decoration: const InputDecoration(
                    hintText: 'Filter chapter atau judul cerita',
                    prefixIcon: Icon(Icons.search),
                  ),
                ),
                const SizedBox(height: 12),
                if (detail.appearances.isEmpty)
                  const Padding(
                    padding: EdgeInsets.symmetric(vertical: 32),
                    child: Text('Belum ada catatan kemunculan yang teridentifikasi; bukan berarti karakter ini belum pernah muncul.'),
                  ),
                if (detail.appearances.isNotEmpty && groups.isEmpty)
                  const Padding(
                    padding: EdgeInsets.symmetric(vertical: 32),
                    child: Text('Tidak ada chapter yang cocok.'),
                  ),
              ],
            ),
          ),
        ),
        SliverPadding(
          padding: const EdgeInsets.fromLTRB(16, 0, 16, 32),
          sliver: SliverList.builder(
            itemCount: groups.length,
            itemBuilder: (context, index) {
              final chapter = groups.keys.elementAt(index);
              return ExpansionTile(
                key: ValueKey('${widget.person.id}:$chapter'),
                initiallyExpanded: _expandedChapters.contains(chapter),
                onExpansionChanged: (open) => setState(() {
                  if (open) {
                    _expandedChapters.add(chapter);
                  } else {
                    _expandedChapters.remove(chapter);
                  }
                }),
                title: Text(chapter.isEmpty ? 'Chapter Lain' : chapter),
                subtitle: Text('${groups[chapter]!.length} kemunculan teridentifikasi'),
                children: [
                  for (final appearance in groups[chapter]!)
                    _appearance(
                      appearance,
                      widget.index.stories[appearance.story]!,
                    ),
                ],
              );
            },
          ),
        ),
      ],
    );
  }

  @override
  Widget build(BuildContext context) => DefaultTabController(
    length: 3,
    child: Scaffold(
      appBar: AppBar(title: Text(widget.person.name)),
      body: SafeArea(
        top: false,
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 1080),
            child: FutureBuilder<CharacterDetail>(
              future: _future,
              builder: (context, snapshot) {
                if (snapshot.hasError) {
                  return CharacterLoadError(
                    onRetry: () => setState(() {
                      _future = widget.repository.loadDetail(
                        widget.person,
                        reload: true,
                      );
                    }),
                  );
                }
                final detail = snapshot.data;
                if (detail == null) {
                  return const Center(child: CircularProgressIndicator());
                }
                return Column(
                  children: [
                    _identity(),
                    const TabBar(
                      tabs: [
                        Tab(text: 'Arsip'),
                        Tab(text: 'Artwork'),
                        Tab(text: 'Kemunculan'),
                      ],
                    ),
                    Expanded(
                      child: TabBarView(
                        children: [
                          _profile(detail),
                          _gallery(detail),
                          _appearances(detail),
                        ],
                      ),
                    ),
                  ],
                );
              },
            ),
          ),
        ),
      ),
    ),
  );
}
