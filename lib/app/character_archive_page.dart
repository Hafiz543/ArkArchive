import 'package:material_ui/material_ui.dart';

import '../story_player/data/asset_store.dart';
import 'app_theme.dart';
import 'archive_widgets.dart';
import 'character_archive_data.dart';
import 'character_archive_widgets.dart';
import 'character_detail_page.dart';

class CharacterArchivePage extends StatefulWidget {
  const CharacterArchivePage({
    super.key,
    required this.store,
    this.repository,
    this.active = true,
    this.onBrowse,
    this.onReplay,
  });
  final AssetStore store;
  final CharacterRepository? repository;
  final bool active;
  final VoidCallback? onBrowse;
  final CharacterReplay? onReplay;
  @override
  State<CharacterArchivePage> createState() => _CharacterArchivePageState();
}

class _CharacterArchivePageState extends State<CharacterArchivePage> {
  late final _repository = widget.repository ?? CharacterRepository();
  final _search = TextEditingController();
  final _scroll = ScrollController();
  Future<CharacterIndex>? _future;
  String _kind = '', _profession = '', _faction = '';
  int? _rarity;
  CharacterOrder _order = CharacterOrder.appearances;

  @override
  void initState() {
    super.initState();
    if (widget.active) _future = _repository.loadIndex();
  }

  @override
  void didUpdateWidget(CharacterArchivePage oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.active && _future == null) _future = _repository.loadIndex();
  }

  @override
  void dispose() {
    _search.dispose();
    _scroll.dispose();
    super.dispose();
  }

  void _change(VoidCallback change) {
    setState(change);
    if (_scroll.hasClients) _scroll.jumpTo(0);
  }

  int get _filterCount =>
      (_profession.isNotEmpty ? 1 : 0) +
      (_faction.isNotEmpty ? 1 : 0) +
      (_rarity != null ? 1 : 0);

  void _clearFilters() => _change(() {
    _kind = '';
    _profession = '';
    _faction = '';
    _rarity = null;
  });

  Future<void> _selectKind(String value) async {
    if (value == _kind) return;
    if (value != 'operator' && _filterCount > 0) {
      final confirmed = await showDialog<bool>(
        context: context,
        builder: (context) => AlertDialog(
          title: const Text('Ganti tipe karakter?'),
          content: const Text('Setelah diganti, filter class, faksi, dan bintang akan dihapus.'),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context, false),
              child: const Text('Batal'),
            ),
            FilledButton(
              onPressed: () => Navigator.pop(context, true),
              child: const Text('Ganti'),
            ),
          ],
        ),
      );
      if (confirmed != true || !mounted) return;
    }
    _change(() {
      _kind = value;
      if (value != 'operator') {
        _profession = '';
        _faction = '';
        _rarity = null;
      }
    });
  }

  Future<void> _filters(CharacterIndex index) async {
    var profession = _profession, faction = _faction;
    var rarity = _rarity;
    final factions =
        index.people
            .where((p) => p.isOperator)
            .map((p) => p.faction)
            .where((s) => s.isNotEmpty)
            .toSet()
            .toList()
          ..sort();
    final classes =
        index.people
            .expand((p) => p.forms)
            .map((p) => p.profession)
            .where((s) => s.isNotEmpty)
            .toSet()
            .toList()
          ..sort();
    final applied = await showModalBottomSheet<bool>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      constraints: const BoxConstraints(maxWidth: 640),
      builder: (context) => StatefulBuilder(
        builder: (context, update) => SingleChildScrollView(
          padding: EdgeInsets.fromLTRB(
            24,
            24,
            24,
            24 + MediaQuery.viewInsetsOf(context).bottom,
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              const Text(
                'Filter Operator',
                style: TextStyle(fontSize: 22, fontWeight: FontWeight.w700),
              ),
              const SizedBox(height: 20),
              const Text('Class (termasuk semua bentuk)'),
              Wrap(
                spacing: 8,
                children: [
                  for (final c in ['', ...classes])
                    ChoiceChip(
                      label: Text(c.isEmpty ? 'Semua Class' : c),
                      selected: profession == c,
                      onSelected: (_) => update(() => profession = c),
                    ),
                ],
              ),
              const SizedBox(height: 16),
              DropdownButtonFormField<String>(
                key: ValueKey(faction),
                initialValue: faction,
                isExpanded: true,
                decoration: const InputDecoration(labelText: 'Faksi'),
                items: [
                  const DropdownMenuItem(value: '', child: Text('Semua Faksi')),
                  ...factions.map(
                    (f) => DropdownMenuItem(
                      value: f,
                      child: Text(f, overflow: TextOverflow.ellipsis),
                    ),
                  ),
                ],
                onChanged: (v) => update(() => faction = v ?? ''),
              ),
              const SizedBox(height: 16),
              const Text('Bintang (termasuk semua bentuk)'),
              Wrap(
                spacing: 8,
                children: [
                  for (var i = 0; i <= 6; i++)
                    ChoiceChip(
                      label: Text(i == 0 ? 'Semua Bintang' : '$i Bintang'),
                      selected: (rarity ?? 0) == i,
                      onSelected: (_) =>
                          update(() => rarity = i == 0 ? null : i),
                    ),
                ],
              ),
              const Text('Class dan bintang harus dipenuhi oleh bentuk yang sama.'),
              const SizedBox(height: 24),
              FilledButton(
                onPressed: () => Navigator.pop(context, true),
                child: const Text('Terapkan Filter'),
              ),
              TextButton(
                onPressed: () => update(() {
                  profession = '';
                  faction = '';
                  rarity = null;
                }),
                child: const Text('Reset Filter'),
              ),
            ],
          ),
        ),
      ),
    );
    if (applied == true && mounted) {
      _change(() {
        _profession = profession;
        _faction = faction;
        _rarity = rarity;
        if (profession.isNotEmpty || faction.isNotEmpty || rarity != null) {
          _kind = 'operator';
        }
      });
    }
  }

  Future<void> _open(CharacterIndex index, CharacterSummary person) async {
    await Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => CharacterDetailPage(
          person: person,
          index: index,
          repository: _repository,
          store: widget.store,
          onReplay: widget.onReplay,
        ),
      ),
    );
  }

  Widget _header(CharacterIndex index) {
    final orderLabel = switch (_order) {
      CharacterOrder.appearances => 'Jumlah Kemunculan',
      CharacterOrder.firstAppearance => 'Kemunculan Pertama',
      CharacterOrder.name => 'Nama Karakter',
      CharacterOrder.rarity => 'Bintang',
    };
    return ArchivePageHeader(
      key: const Key('character-header'),
      title: 'Arsip Karakter',
      subtitle: 'Memuat ${index.people.length} karakter',
      maxWidth: 1440,
      bottom: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          TextField(
            controller: _search,
            onChanged: (_) => _change(() {}),
            textInputAction: TextInputAction.search,
            decoration: InputDecoration(
              hintText: 'Cari karakter, codename, atau nama Inggris',
              prefixIcon: const Icon(Icons.search),
              suffixIcon: _search.text.isEmpty
                  ? null
                  : IconButton(
                      tooltip: 'Hapus Pencarian',
                      onPressed: () => _change(_search.clear),
                      icon: const Icon(Icons.close),
                    ),
            ),
          ),
          const SizedBox(height: 8),
          Row(
            children: [
              Expanded(
                child: SingleChildScrollView(
                  scrollDirection: Axis.horizontal,
                  child: Row(
                    children: [
                      for (final (value, label) in [
                        ('', 'Semua'),
                        ('operator', 'Operator'),
                        ('npc', 'Karakter Cerita'),
                      ])
                        Semantics(
                          selected: _kind == value,
                          child: TextButton(
                            onPressed: () => _selectKind(value),
                            style: TextButton.styleFrom(
                              foregroundColor: _kind == value
                                  ? AppColors.of(context).text
                                  : AppColors.of(context).subtext,
                              padding: const EdgeInsets.symmetric(
                                horizontal: 10,
                              ),
                            ),
                            child: DecoratedBox(
                              decoration: BoxDecoration(
                                border: Border(
                                  bottom: BorderSide(
                                    color: _kind == value
                                        ? AppColors.of(context).indicator
                                        : Colors.transparent,
                                    width: 2,
                                  ),
                                ),
                              ),
                              child: Padding(
                                padding: const EdgeInsets.symmetric(
                                  vertical: 8,
                                ),
                                child: Text(label),
                              ),
                            ),
                          ),
                        ),
                    ],
                  ),
                ),
              ),
              IconButton(
                tooltip: _filterCount == 0 ? 'Filter' : 'Filter: $_filterCount dipilih',
                onPressed: () => _filters(index),
                icon: Badge(
                  isLabelVisible: _filterCount > 0,
                  label: Text('$_filterCount'),
                  child: const Icon(Icons.filter_alt_outlined),
                ),
              ),
              PopupMenuButton<CharacterOrder>(
                tooltip: 'Urutkan: $orderLabel',
                initialValue: _order,
                onSelected: (value) => _change(() => _order = value),
                itemBuilder: (_) => [
                  for (final (value, label) in [
                    (CharacterOrder.appearances, 'Jumlah Kemunculan'),
                    (CharacterOrder.firstAppearance, 'Kemunculan Pertama'),
                    (CharacterOrder.name, 'Nama Karakter'),
                    (CharacterOrder.rarity, 'Bintang'),
                  ])
                    CheckedPopupMenuItem(
                      value: value,
                      checked: _order == value,
                      child: Text(label),
                    ),
                ],
                icon: const Icon(Icons.sort),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _card(CharacterIndex index, CharacterSummary person) => Card(
    clipBehavior: Clip.antiAlias,
    child: InkWell(
      onTap: () => _open(index, person),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Expanded(
            child: CharacterPortrait(
              store: widget.store,
              url: person.thumbnailUrl,
              name: person.name,
              fit: BoxFit.cover,
            ),
          ),
          Padding(
            padding: const EdgeInsets.all(12),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  person.name,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  person.isOperator
                      ? '${person.profession} · ${person.rarity} Bintang'
                      : 'Karakter Cerita',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    color: AppColors.of(context).subtext,
                    fontSize: 12,
                  ),
                ),
                if (person.faction.isNotEmpty)
                  Text(
                    person.faction,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      color: AppColors.of(context).subtext,
                      fontSize: 12,
                    ),
                  ),
                const SizedBox(height: 8),
                Text(
                  '${person.storyCount} cerita · ${person.lineCount} baris',
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(fontSize: 12),
                ),
              ],
            ),
          ),
        ],
      ),
    ),
  );

  @override
  Widget build(BuildContext context) {
    if (_future == null) return const SizedBox.shrink();
    return FutureBuilder<CharacterIndex>(
      future: _future,
      builder: (context, snapshot) {
        if (snapshot.hasError) {
          return CharacterLoadError(
            onRetry: () => setState(() {
              _future = _repository.loadIndex(reload: true);
            }),
            onBrowse: widget.onBrowse,
          );
        }
        final index = snapshot.data;
        if (index == null) {
          return ListView(
            padding: const EdgeInsets.all(20),
            children: [
              const ArchiveHeading('Arsip Karakter', subtitle: 'Sedang membaca arsip lokal…'),
              const SizedBox(height: 24),
              for (var i = 0; i < 6; i++)
                Padding(
                  padding: EdgeInsets.only(bottom: 16),
                  child: SizedBox(
                    height: 72,
                    child: ColoredBox(color: AppColors.of(context).panel),
                  ),
                ),
            ],
          );
        }
        final people = index.search(
          query: _search.text,
          kind: _kind,
          profession: _profession,
          faction: _faction,
          rarity: _rarity,
          order: _order,
        );
        return Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 1440),
            child: LayoutBuilder(
              builder: (context, constraints) {
                final scale = MediaQuery.textScalerOf(context).scale(14) / 14;
                final width = constraints.maxWidth - 40;
                final columns = width < 600 && scale <= 1.5
                    ? 2
                    : (width / (210 * scale.clamp(1, 1.6))).floor().clamp(1, 6);
                final date =
                    index.generatedAt?.toIso8601String().split('T').first ??
                    'Mengikuti update aplikasi';
                return Column(
                  children: [
                    _header(index),
                    Expanded(
                      child: CustomScrollView(
                        controller: _scroll,
                        key: const PageStorageKey('character-archive-list'),
                        slivers: [
                          SliverToBoxAdapter(
                            child: Padding(
                              padding: const EdgeInsets.fromLTRB(20, 16, 20, 0),
                              child: Text(
                                'Menampilkan ${people.length} karakter · Statistik kemunculan hanya mencakup dialog yang teridentifikasi · Data $date',
                                style: TextStyle(
                                  color: AppColors.of(context).subtext,
                                  fontSize: 12,
                                ),
                              ),
                            ),
                          ),
                          if (people.isEmpty)
                            SliverFillRemaining(
                              hasScrollBody: false,
                              child: Padding(
                                padding: const EdgeInsets.all(24),
                                child: Column(
                                  mainAxisAlignment: MainAxisAlignment.center,
                                  children: [
                                    const Text(
                                      'Tidak ditemukan karakter yang cocok',
                                      style: TextStyle(fontSize: 18),
                                    ),
                                    const SizedBox(height: 12),
                                    if (_filterCount > 0 || _kind.isNotEmpty)
                                      OutlinedButton(
                                        onPressed: _clearFilters,
                                        child: const Text('Hapus Filter'),
                                      ),
                                    if (_search.text.isNotEmpty)
                                      TextButton(
                                        onPressed: () => _change(_search.clear),
                                        child: const Text('Hapus Pencarian'),
                                      ),
                                  ],
                                ),
                              ),
                            )
                          else
                            SliverPadding(
                              padding: const EdgeInsets.fromLTRB(
                                20,
                                20,
                                20,
                                104,
                              ),
                              sliver: SliverGrid(
                                gridDelegate:
                                    SliverGridDelegateWithFixedCrossAxisCount(
                                      crossAxisCount: columns,
                                      mainAxisSpacing: 12,
                                      crossAxisSpacing: 12,
                                      mainAxisExtent: 160 + 100 * scale,
                                    ),
                                delegate: SliverChildBuilderDelegate(
                                  (context, i) => _card(index, people[i]),
                                  childCount: people.length,
                                ),
                              ),
                            ),
                        ],
                      ),
                    ),
                  ],
                );
              },
            ),
          ),
        );
      },
    );
  }
}
