import 'package:material_ui/material_ui.dart';

import '../story_player/data/story_repository.dart';
import 'app_theme.dart';
import 'archive_motion.dart';
import 'archive_widgets.dart';
import 'cache_job.dart';

class CachePage extends StatefulWidget {
  const CachePage({
    super.key,
    this.groups = const [],
    this.active = true,
    this.onBack,
    required this.cached,
    this.loading = false,
    this.progressPaths = const <String>{},
    this.completedPaths = const <String>{},
    required this.onBrowse,
    required this.onRetry,
    required this.onOpen,
    required this.jobs,
    required this.onToggleJob,
    required this.onRemoveJob,
    required this.onDeleteCached,
    required this.deleting,
    required this.caching,
    required this.done,
    required this.total,
    this.exporting = false,
    this.message,
  });
  final List<StoryGroup> groups;
  final bool active;
  final VoidCallback? onBack;
  final List<StoryEntry> cached;
  final bool loading;

  /// 存有观看进度的条目路径，行内以「继续观看」标识提示。
  final Set<String> progressPaths;
  final Set<String> completedPaths;
  final VoidCallback onBrowse;
  final ValueChanged<CacheJob> onRetry;
  final ValueChanged<StoryEntry> onOpen;
  final Map<String, CacheJob> jobs;
  final ValueChanged<CacheJob> onToggleJob;
  final ValueChanged<CacheJob> onRemoveJob;
  final ValueChanged<List<StoryEntry>> onDeleteCached;
  final bool deleting;
  final bool caching;

  /// 有导出任务在后台读取缓存：删除类操作需等待其完成。
  final bool exporting;
  final int done;
  final int total;
  final String? message;

  @override
  State<CachePage> createState() => _CachePageState();
}

class _CachePageState extends State<CachePage> {
  bool _managing = false;
  final _selectedOffline = <String>{};
  StoryGroup? _activity;

  void _leaveActivity() => setState(() {
    _activity = null;
    _managing = false;
    _selectedOffline.clear();
  });

  @override
  void didUpdateWidget(covariant CachePage oldWidget) {
    super.didUpdateWidget(oldWidget);
    _selectedOffline.retainAll(widget.cached.map((entry) => entry.path));
  }

  @override
  Widget build(BuildContext context) {
    final cachedPaths = widget.cached.map((entry) => entry.path).toSet();
    final pending = widget.jobs.values
        .where(
          (job) =>
              job.status != CacheJobStatus.completed &&
              job.status != CacheJobStatus.cancelled &&
              !cachedPaths.contains(job.entry.path),
        )
        .toList();
    final offlineGroups = <StoryGroup>[];
    final ungrouped = {for (final entry in widget.cached) entry.path: entry};
    for (final group in widget.groups) {
      final entries = <StoryEntry>[
        for (final entry in group.entries) ?ungrouped.remove(entry.path),
      ];
      if (entries.isNotEmpty) {
        offlineGroups.add(
          StoryGroup(group.name, entries, entryType: group.entryType),
        );
      }
    }
    if (ungrouped.isNotEmpty) {
      offlineGroups.add(StoryGroup('Cerita Offline Lainnya', ungrouped.values.toList()));
    }
    final entries = _activity == null
        ? widget.cached
        : offlineGroups
                  .where(
                    (group) =>
                        group.name == _activity!.name &&
                        group.entryType == _activity!.entryType,
                  )
                  .firstOrNull
                  ?.entries ??
              const <StoryEntry>[];
    final progress = widget.jobs.values.fold<double>(
      0,
      (sum, job) =>
          sum +
          (job.status == CacheJobStatus.completed
              ? 1
              : job.total == 0
              ? 0
              : job.done / job.total),
    );
    return PopScope(
      canPop: !widget.active || (_activity == null && widget.onBack == null),
      onPopInvokedWithResult: (didPop, result) {
        if (didPop || !widget.active) return;
        if (_activity != null) {
          _leaveActivity();
        } else {
          widget.onBack?.call();
        }
      },
      child: ArchivePageTransition(
        transitionKey: (_activity?.name, _activity?.entryType),
        depth: _activity == null ? 0 : 1,
        child: Column(
          children: [
            ArchivePageHeader(
              key: const Key('cache-header'),
              title: _activity?.name ?? 'Offline & Cache',
              subtitle: _activity == null
                  ? '${widget.cached.length} cerita tersimpan${pending.isEmpty ? '' : ' · ${pending.length} tugas unduhan'}'
                  : '${entries.length} cerita tersimpan',
              leading: _activity == null
                  ? widget.onBack == null
                        ? null
                        : IconButton(
                            tooltip: 'Kembali',
                            onPressed: widget.onBack,
                            icon: const Icon(Icons.arrow_back, size: 22),
                          )
                  : IconButton(
                      tooltip: 'Kembali ke Offline & Cache',
                      onPressed: _leaveActivity,
                      icon: const Icon(Icons.arrow_back, size: 22),
                    ),
              trailing: _activity == null || entries.isEmpty
                  ? null
                  : TextButton(
                      onPressed: widget.deleting
                          ? null
                          : () => setState(() {
                              _managing = !_managing;
                              _selectedOffline.clear();
                            }),
                      child: Text(_managing ? 'Batalkan Pilihan' : 'Kelola Massal'),
                    ),
              bottom: _managing && entries.isNotEmpty
                  ? Wrap(
                      spacing: 12,
                      runSpacing: 8,
                      children: [
                        TextButton(
                          onPressed: widget.deleting
                              ? null
                              : () => setState(() {
                                  if (_selectedOffline.length ==
                                      entries.length) {
                                    _selectedOffline.clear();
                                  } else {
                                    _selectedOffline.addAll(
                                      entries.map((entry) => entry.path),
                                    );
                                  }
                                }),
                          child: Text(
                            _selectedOffline.length == entries.length
                                ? 'Batalkan Semua Pilihan'
                                : 'Pilih Semua',
                          ),
                        ),
                        OutlinedButton.icon(
                          onPressed:
                              widget.deleting ||
                              widget.exporting ||
                              _selectedOffline.isEmpty
                              ? null
                              : () => widget.onDeleteCached(
                                  entries
                                      .where(
                                        (entry) => _selectedOffline.contains(
                                          entry.path,
                                        ),
                                      )
                                      .toList(),
                                ),
                          icon: const Icon(Icons.delete_outline, size: 18),
                          label: Text('Hapus yang Dipilih (${_selectedOffline.length})'),
                        ),
                      ],
                    )
                  : null,
            ),
            Expanded(
              child: CustomScrollView(
                key: PageStorageKey('offline-${_activity?.name ?? 'groups'}'),
                slivers: [
                  if (_activity == null &&
                      (widget.caching || widget.message?.isNotEmpty == true))
                    SliverToBoxAdapter(
                      child: Padding(
                        padding: const EdgeInsets.fromLTRB(20, 20, 20, 0),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: [
                            if (widget.caching) ...[
                              ArchiveProgressIndicator(
                                value: widget.total == 0
                                    ? null
                                    : (progress / widget.total).clamp(0, 1),
                                semanticsLabel: 'Progres Total Cache',
                              ),
                              const SizedBox(height: 8),
                              Text(
                                'Diproses ${widget.done} / ${widget.total} cerita',
                                style: TextStyle(
                                  fontSize: 12,
                                  color: AppColors.of(context).subtext,
                                ),
                              ),
                            ],
                            if (widget.message?.isNotEmpty == true)
                              Padding(
                                padding: const EdgeInsets.only(top: 8),
                                child: SelectableText(
                                  widget.message!,
                                  style: TextStyle(
                                    fontSize: 12,
                                    color: AppColors.of(context).secondary,
                                  ),
                                ),
                              ),
                          ],
                        ),
                      ),
                    ),
                  if (_activity == null && pending.isNotEmpty)
                    SliverPadding(
                      padding: const EdgeInsets.fromLTRB(20, 20, 20, 0),
                      sliver: SliverList.builder(
                        itemCount: pending.length,
                        itemBuilder: (context, index) =>
                            _jobTile(pending[index]),
                      ),
                    ),
                  if (entries.isEmpty && (_activity != null || pending.isEmpty))
                    SliverFillRemaining(
                      hasScrollBody: false,
                      child: ArchiveEmpty(
                        icon: Icons.download_for_offline_outlined,
                        title: widget.loading ? 'Sedang membaca arsip offline' : 'Belum ada arsip offline',
                        message: widget.loading
                            ? 'Sedang membaca catatan cache lokal.'
                            : _activity == null
                            ? 'Masuk ke chapter di Perpustakaan Cerita, pilih cerita yang ingin dibaca offline.'
                            : 'Cache chapter ini sudah dihapus semua.',
                        action: _activity != null
                            ? null
                            : OutlinedButton.icon(
                                onPressed: widget.onBrowse,
                                icon: const Icon(
                                  Icons.library_books_outlined,
                                  size: 18,
                                ),
                                label: const Text('Ke Perpustakaan Cerita'),
                              ),
                      ),
                    )
                  else
                    SliverPadding(
                      padding: const EdgeInsets.all(20),
                      sliver: SliverList.builder(
                        itemCount: _activity == null
                            ? offlineGroups.length
                            : entries.length,
                        itemBuilder: (context, index) => _activity == null
                            ? _groupTile(offlineGroups[index])
                            : _offlineTile(entries[index]),
                      ),
                    ),
                  const SliverToBoxAdapter(
                    child: SafeArea(
                      top: false,
                      left: false,
                      right: false,
                      child: SizedBox.shrink(),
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

  Widget _groupTile(StoryGroup group) => Padding(
    padding: const EdgeInsets.only(bottom: 8),
    child: ArchivePanel(
      padding: EdgeInsets.zero,
      child: ListTile(
        key: ValueKey('offline-${group.name}'),
        contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
        title: Text(group.name, style: const TextStyle(fontSize: 15)),
        subtitle: Text(
          '${group.entries.length} cerita tersimpan',
          style: TextStyle(fontSize: 12, color: AppColors.of(context).subtext),
        ),
        trailing: const Icon(Icons.chevron_right, size: 20),
        onTap: () => setState(() {
          _activity = group;
          _managing = false;
          _selectedOffline.clear();
        }),
      ),
    ),
  );

  Widget _jobTile(CacheJob job) {
    final entry = job.entry;
    final active =
        job.status == CacheJobStatus.waiting ||
        job.status == CacheJobStatus.downloading ||
        job.status == CacheJobStatus.paused;
    final status = switch (job.status) {
      CacheJobStatus.waiting => 'Menunggu',
      CacheJobStatus.paused => 'Dijeda',
      CacheJobStatus.failed => 'Unduhan gagal: ${job.error ?? 'Coba lagi'}',
      _ => job.total == 0 ? 'Mempersiapkan' : '${job.done} / ${job.total}',
    };
    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: ArchivePanel(
        padding: const EdgeInsets.fromLTRB(16, 12, 8, 12),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(
              children: [
                Expanded(
                  child: Text(
                    entry.title,
                    style: const TextStyle(fontSize: 14, height: 1.5),
                  ),
                ),
                if (active)
                  IconButton(
                    tooltip:
                        '${job.control.paused ? 'Lanjutkan' : 'Jeda'} ${entry.title}',
                    onPressed: () => widget.onToggleJob(job),
                    icon: Icon(
                      job.control.paused ? Icons.play_arrow : Icons.pause,
                    ),
                  ),
                if (job.status == CacheJobStatus.failed)
                  IconButton(
                    tooltip: 'Coba lagi tugas yang gagal',
                    onPressed: () => widget.onRetry(job),
                    icon: const Icon(Icons.refresh),
                  ),
                IconButton(
                  tooltip: 'Hapus tugas ${entry.title}',
                  onPressed: () => widget.onRemoveJob(job),
                  icon: const Icon(Icons.close, size: 20),
                ),
              ],
            ),
            const SizedBox(height: 8),
            ArchiveProgressIndicator(
              value: job.total == 0
                  ? (job.status == CacheJobStatus.downloading ? null : 0)
                  : (job.done / job.total).clamp(0, 1),
              semanticsLabel: 'Progres cache ${entry.title}',
            ),
            const SizedBox(height: 8),
            AnimatedDefaultTextStyle(
              duration: ArchiveMotion.duration(
                context,
                ArchiveMotion.stateDuration,
              ),
              style: DefaultTextStyle.of(context).style.copyWith(
                fontSize: 12,
                color: job.status == CacheJobStatus.failed
                    ? AppColors.of(context).danger
                    : AppColors.of(context).subtext,
              ),
              child: Text(status),
            ),
          ],
        ),
      ),
    );
  }

  Widget _offlineTile(StoryEntry entry) => Padding(
    padding: const EdgeInsets.only(bottom: 8),
    child: ArchivePanel(
      padding: const EdgeInsets.fromLTRB(12, 12, 8, 12),
      child: Row(
        children: [
          if (_managing)
            Checkbox(
              value: _selectedOffline.contains(entry.path),
              semanticLabel: 'Pilih cerita offline ${entry.title}',
              onChanged: widget.deleting || widget.exporting
                  ? null
                  : (selected) => setState(() {
                      if (selected == true) {
                        _selectedOffline.add(entry.path);
                      } else {
                        _selectedOffline.remove(entry.path);
                      }
                    }),
            ),
          Expanded(
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 4),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  if (widget.progressPaths.contains(entry.path)) ...[
                    ArchiveTag(
                      'Lanjutkan Menonton',
                      key: ValueKey('continue-${entry.path}'),
                      color: AppColors.of(context).yellow,
                    ),
                    const SizedBox(height: 8),
                  ] else if (widget.completedPaths.contains(entry.path)) ...[
                    ArchiveTag(
                      'Sudah selesai ditonton',
                      key: ValueKey('completed-${entry.path}'),
                      color: AppColors.of(context).green,
                    ),
                    const SizedBox(height: 8),
                  ],
                  Text(
                    entry.title,
                    style: const TextStyle(fontSize: 14, height: 1.5),
                  ),
                ],
              ),
            ),
          ),
          if (!_managing) ...[
            IconButton(
              tooltip: 'Putar ${entry.title}',
              // 下载任务在后台继续执行，已缓存剧情随时可以播放。
              onPressed: widget.deleting ? null : () => widget.onOpen(entry),
              icon: const Icon(Icons.play_arrow),
            ),
            IconButton(
              tooltip: 'Hapus cache ${entry.title}',
              onPressed: widget.deleting || widget.exporting
                  ? null
                  : () => widget.onDeleteCached([entry]),
              icon: const Icon(Icons.delete_outline, size: 20),
            ),
          ],
        ],
      ),
    ),
  );
}
