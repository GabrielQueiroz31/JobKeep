import 'dart:async';
import 'dart:convert';

import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../data/api_client.dart';
import '../models.dart';
import '../services/compatibility.dart';
import 'chat_screen.dart';
import 'notifications_screen.dart';

const _companyFontOptions = [
  'Arial, sans-serif',
  'Verdana, sans-serif',
  'Tahoma, sans-serif',
  '"Segoe UI", sans-serif',
  'system-ui, sans-serif',
  'Georgia, serif',
  '"Times New Roman", serif',
  '"Courier New", monospace',
];

class HomeShell extends StatefulWidget {
  const HomeShell({
    required this.api,
    required this.bootstrap,
    this.showProfileOnboarding = false,
    required this.onRefresh,
    required this.onLogout,
    super.key,
  });

  final ApiClient api;
  final JsonMap bootstrap;
  final bool showProfileOnboarding;
  final Future<void> Function() onRefresh;
  final Future<void> Function() onLogout;

  @override
  State<HomeShell> createState() => _HomeShellState();
}

class _HomeShellState extends State<HomeShell> {
  late int _index;
  String? _selectedJobId;
  String? _shownMatchNoticeId;
  bool _operationInProgress = false;

  @override
  void initState() {
    super.initState();
    _index = widget.showProfileOnboarding ? 4 : 0;
    WidgetsBinding.instance.addPostFrameCallback((_) => _showPendingMatch());
  }

  @override
  void didUpdateWidget(covariant HomeShell oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (!identical(oldWidget.bootstrap, widget.bootstrap)) {
      WidgetsBinding.instance.addPostFrameCallback((_) => _showPendingMatch());
    }
  }

  JobKeepUser get _user =>
      JobKeepUser(Map<String, dynamic>.from(widget.bootstrap['user'] as Map));

  List<JsonMap> _list(String key) => mapList(widget.bootstrap[key]);

  Future<void> _showPendingMatch() async {
    if (!mounted) return;
    final notices = _list('notifications')
        .where(
          (item) =>
              item['type'] == 'match' &&
              item['read'] != true &&
              stringValue(item['matchId']).isNotEmpty,
        )
        .toList();
    final notice = notices.isEmpty ? null : notices.first;
    if (notice == null || notice['id'] == _shownMatchNoticeId) return;
    final matches = _list(
      'matches',
    ).where((item) => item['id'] == notice['matchId']).toList();
    final matchData = matches.isEmpty ? null : matches.first;
    if (matchData == null) return;
    _shownMatchNoticeId = stringValue(notice['id']);
    final match = JobKeepMatch(matchData);
    final jobs = _list(
      'jobs',
    ).where((item) => item['id'] == match.jobId).toList();
    final jobData = jobs.isEmpty ? null : jobs.first;
    final candidates = _list(
      'users',
    ).where((item) => item['id'] == match.candidateId).toList();
    final candidateData = candidates.isEmpty ? null : candidates.first;
    final job = jobData == null ? null : JobKeepJob(jobData);
    final otherName = _user.isCompany
        ? stringValue(candidateData?['name'], 'Novo talento')
        : stringValue(jobData?['company'], 'Empresa');
    final title = job?.title ?? 'esta oportunidade';
    final openChat = await showDialog<bool>(
      context: context,
      barrierDismissible: false,
      builder: (dialogContext) => AlertDialog(
        icon: const Icon(
          Icons.favorite_rounded,
          color: Color(0xFF6036D9),
          size: 36,
        ),
        title: const Text('É um Match!'),
        content: Text(
          'Você e $otherName demonstraram interesse para $title. Já podem conversar!',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext, false),
            child: const Text('Agora não'),
          ),
          FilledButton.icon(
            onPressed: () => Navigator.pop(dialogContext, true),
            icon: const Icon(Icons.chat_bubble_outline),
            label: const Text('Abrir conversa'),
          ),
        ],
      ),
    );
    if (!mounted) return;
    try {
      await widget.api.patch('/notifications/${notice['id']}/read');
      await widget.onRefresh();
    } on ApiException catch (error) {
      if (mounted) _message(error.message);
    }
    if (openChat == true && mounted) _showChat(match, otherName, title);
  }

  Future<void> _run(Future<void> Function() action) async {
    if (_operationInProgress) return;
    setState(() => _operationInProgress = true);
    try {
      await action();
      if (mounted) unawaited(widget.onRefresh().catchError((_) {}));
    } on ApiException catch (error) {
      if (mounted) _message(error.message);
    } catch (_) {
      if (mounted) _message('Não foi possível concluir a operação.');
    } finally {
      if (mounted) setState(() => _operationInProgress = false);
    }
  }

  void _message(String message) {
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(content: Text(message)));
  }

  Future<void> _refresh() async {
    try {
      await widget.onRefresh();
    } on ApiException catch (error) {
      if (mounted) _message(error.message);
    } catch (_) {
      if (mounted) _message('Não foi possível atualizar os dados.');
    }
  }

  void _showChat(JobKeepMatch match, String name, String title) {
    Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => ChatScreen(
          api: widget.api,
          match: match,
          userId: _user.id,
          otherName: name,
          jobTitle: title,
        ),
      ),
    );
  }

  void _openMatch(String matchId) {
    final matches = _list(
      'matches',
    ).where((item) => item['id'] == matchId).toList();
    if (matches.isEmpty) {
      _message(
        'Não foi possível encontrar esta conversa. Atualize os dados e tente novamente.',
      );
      return;
    }
    final match = JobKeepMatch(matches.first);
    final jobs = _list(
      'jobs',
    ).where((item) => item['id'] == match.jobId).toList();
    final jobData = jobs.isEmpty ? null : jobs.first;
    final candidates = _list(
      'users',
    ).where((item) => item['id'] == match.candidateId).toList();
    final candidate = candidates.isEmpty ? null : candidates.first;
    final otherName = _user.isCompany
        ? stringValue(candidate?['name'], 'Novo talento')
        : stringValue(jobData?['company'], 'Empresa');
    final title = jobData == null
        ? 'esta oportunidade'
        : JobKeepJob(jobData).title;
    _showChat(match, otherName, title);
  }

  @override
  Widget build(BuildContext context) {
    final jobs = _list('jobs').map(JobKeepJob.new).toList();
    final savedJobIds = _stringList(widget.bootstrap['savedJobs']).toSet();
    final userData = Map<String, dynamic>.from(widget.bootstrap['user'] as Map);
    final isCompany = _user.isCompany;
    final isAdmin = _user.role == 'admin';
    final pages = isCompany
        ? [
            CompanyJobsTab(
              user: _user,
              jobs: jobs,
              onEdit: _editJob,
              onDelete: _deleteJob,
              onCandidates: (jobId) => setState(() {
                _selectedJobId = jobId;
                _index = 1;
              }),
            ),
            CompanyCandidatesTab(
              user: _user,
              jobs: jobs,
              users: _list('users'),
              interests: _list('interests'),
              companyInterests: _list('companyInterests'),
              applications: _list('applications'),
              matches: _list('matches'),
              selectedJobId: _selectedJobId,
              onJobSelected: (id) => setState(() => _selectedJobId = id),
              onRespond: (candidateId, jobId, action) => _run(() async {
                await widget.api.put('/jobs/$jobId/company-interest', {
                  'candidateId': candidateId,
                  'action': action,
                });
              }),
              onApplicationStatus: (id, status) => _run(() async {
                await widget.api.patch('/applications/$id', {'status': status});
              }),
              onChat: _showChat,
            ),
            MatchesTab(
              user: _user,
              jobs: jobs,
              users: _list('users'),
              matches: _list('matches'),
              onChat: _showChat,
            ),
            ApplicationsTab(
              user: _user,
              jobs: jobs,
              applications: _list('applications'),
            ),
            ProfileTab(
              api: widget.api,
              user: userData,
              showOnboarding: widget.showProfileOnboarding,
              onSave: (body) async {
                await widget.api.patch('/me', body);
                await widget.onRefresh();
              },
            ),
            SettingsTab(
              api: widget.api,
              user: userData,
              onLogout: widget.onLogout,
            ),
          ]
        : isAdmin
        ? [
            AdminTab(
              users: _list('users'),
              jobs: jobs,
              matchCount:
                  intValue(widget.bootstrap['matchCount']) ??
                  _list('matches').length,
              currentUserId: _user.id,
              onSetActive: (id, active) => _run(() async {
                await widget.api.patch('/admin/users/$id/active', {
                  'active': active,
                });
              }),
              onDeleteUser: (id) => _run(() async {
                await widget.api.delete('/admin/users/$id');
              }),
              onDeleteJob: (id) => _run(() async {
                await widget.api.delete('/admin/jobs/$id');
              }),
              onRestoreDemo: () => _run(() async {
                await widget.api.post('/admin/demo/restore');
              }),
            ),
            SettingsTab(
              api: widget.api,
              user: userData,
              onLogout: widget.onLogout,
            ),
          ]
        : [
            CandidateJobsTab(
              user: userData,
              jobs: jobs.where((job) => job.active).toList(),
              interests: _list('interests'),
              savedJobIds: savedJobIds,
              onRefresh: widget.onRefresh,
              onCompleteProfile: () => setState(() => _index = 4),
              onRespond: (jobId, action) => _run(() async {
                await widget.api.put('/jobs/$jobId/interest', {
                  'action': action,
                });
              }),
              onToggleSaved: (jobId, saved) => _run(() async {
                if (saved) {
                  await widget.api.delete('/jobs/$jobId/saved');
                } else {
                  await widget.api.put('/jobs/$jobId/saved');
                }
              }),
            ),
            SavedJobsTab(
              user: userData,
              jobs: jobs.where((job) => savedJobIds.contains(job.id)).toList(),
              savedJobIds: savedJobIds,
              onRespond: (jobId, action) => _run(() async {
                await widget.api.put('/jobs/$jobId/interest', {
                  'action': action,
                });
              }),
              onToggleSaved: (jobId, saved) => _run(() async {
                if (saved) {
                  await widget.api.delete('/jobs/$jobId/saved');
                } else {
                  await widget.api.put('/jobs/$jobId/saved');
                }
              }),
            ),
            ApplicationsTab(
              user: _user,
              jobs: jobs,
              applications: _list('applications'),
            ),
            MatchesTab(
              user: _user,
              jobs: jobs,
              users: _list('users'),
              matches: _list('matches'),
              onChat: _showChat,
            ),
            ProfileTab(
              api: widget.api,
              user: userData,
              showOnboarding: widget.showProfileOnboarding,
              onSave: (body) async {
                await widget.api.patch('/me', body);
                await widget.onRefresh();
              },
            ),
            SettingsTab(
              api: widget.api,
              user: userData,
              onLogout: widget.onLogout,
            ),
          ];

    final destinations = isCompany
        ? const [
            NavigationDestination(
              icon: Icon(Icons.work_outline),
              label: 'Vagas',
            ),
            NavigationDestination(
              icon: Icon(Icons.people_outline),
              label: 'Candidatos',
            ),
            NavigationDestination(
              icon: Icon(Icons.favorite_border),
              label: 'Matches',
            ),
            NavigationDestination(
              icon: Icon(Icons.assignment_outlined),
              label: 'Candidaturas',
            ),
            NavigationDestination(
              icon: Icon(Icons.person_outline),
              label: 'Perfil',
            ),
            NavigationDestination(
              icon: Icon(Icons.settings_outlined),
              label: 'Configurações',
            ),
          ]
        : isAdmin
        ? const [
            NavigationDestination(
              icon: Icon(Icons.admin_panel_settings_outlined),
              label: 'Admin',
            ),
            NavigationDestination(
              icon: Icon(Icons.settings_outlined),
              label: 'Configurações',
            ),
          ]
        : const [
            NavigationDestination(
              icon: Icon(Icons.explore_outlined),
              label: 'Explorar',
            ),
            NavigationDestination(
              icon: Icon(Icons.bookmark_border_rounded),
              label: 'Salvas',
            ),
            NavigationDestination(
              icon: Icon(Icons.assignment_outlined),
              label: 'Candidaturas',
            ),
            NavigationDestination(
              icon: Icon(Icons.favorite_border),
              label: 'Matches',
            ),
            NavigationDestination(
              icon: Icon(Icons.person_outline),
              label: 'Perfil',
            ),
            NavigationDestination(
              icon: Icon(Icons.settings_outlined),
              label: 'Configurações',
            ),
          ];

    return Scaffold(
      appBar: AppBar(
        titleSpacing: 20,
        title: _BrandTitle(onTap: () => setState(() => _index = 0)),
        actions: [
          IconButton(
            tooltip: 'Atualizar dados',
            onPressed: _operationInProgress ? null : _refresh,
            icon: const Icon(Icons.refresh),
          ),
          Builder(
            builder: (context) {
              final unread = _list(
                'notifications',
              ).where((item) => item['read'] != true).length;
              return IconButton(
                tooltip: 'Notificações',
                onPressed: () => Navigator.of(context).push(
                  MaterialPageRoute<void>(
                    builder: (_) => NotificationsScreen(
                      api: widget.api,
                      initialNotifications: _list('notifications'),
                      onChanged: _refresh,
                      onOpenMatch: _openMatch,
                    ),
                  ),
                ),
                icon: Badge(
                  isLabelVisible: unread > 0,
                  label: Text(unread > 99 ? '99+' : '$unread'),
                  child: const Icon(Icons.notifications_none_rounded),
                ),
              );
            },
          ),
          PopupMenuButton<String>(
            tooltip: 'Conta',
            onSelected: (value) {
              if (value == 'logout') widget.onLogout();
            },
            itemBuilder: (_) => [
              PopupMenuItem(
                enabled: false,
                child: Text(_user.name, overflow: TextOverflow.ellipsis),
              ),
              const PopupMenuItem(
                value: 'logout',
                child: Text('Sair da conta'),
              ),
            ],
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16),
              child: CircleAvatar(
                radius: 17,
                backgroundColor: const Color(0xFFE9E9FF),
                backgroundImage: _user.profilePhotoUrl.startsWith('data:image/')
                    ? MemoryImage(
                        base64Decode(_user.profilePhotoUrl.split(',').last),
                      )
                    : null,
                child: _user.profilePhotoUrl.isEmpty
                    ? Text(
                        _user.name.characters.first.toUpperCase(),
                        style: const TextStyle(color: Color(0xFF6036D9)),
                      )
                    : null,
              ),
            ),
          ),
        ],
        bottom: _operationInProgress
            ? const PreferredSize(
                preferredSize: Size.fromHeight(2),
                child: LinearProgressIndicator(minHeight: 2),
              )
            : null,
      ),
      body: IndexedStack(index: _index, children: pages),
      bottomNavigationBar: NavigationBar(
        selectedIndex: _index,
        destinations: destinations,
        onDestinationSelected: (index) => setState(() => _index = index),
      ),
    );
  }

  Future<void> _editJob([JobKeepJob? job]) async {
    final result = await showDialog<JsonMap>(
      context: context,
      builder: (_) => JobEditorDialog(
        job: job,
        defaultBannerColor: stringValue(
          _user.data['companyBannerColor'],
          '#4f46e5',
        ),
      ),
    );
    if (result == null) return;
    await _run(() async {
      if (job == null) {
        await widget.api.post('/jobs', result);
      } else {
        await widget.api.put('/jobs/${job.id}', result);
      }
    });
  }

  Future<void> _deleteJob(JobKeepJob job) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Excluir vaga?'),
        content: Text('A vaga “${job.title}” será removida.'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Cancelar'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(context, true),
            child: const Text('Excluir'),
          ),
        ],
      ),
    );
    if (confirmed == true) {
      await _run(() async {
        await widget.api.delete('/jobs/${job.id}');
      });
    }
  }
}

class _BrandTitle extends StatelessWidget {
  const _BrandTitle({required this.onTap});

  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(8),
      child: Image.asset(
        'assets/jobkeep-logo.png',
        width: 126,
        height: 30,
        fit: BoxFit.contain,
      ),
    );
  }
}

class CandidateJobsTab extends StatefulWidget {
  const CandidateJobsTab({
    required this.user,
    required this.jobs,
    required this.interests,
    required this.savedJobIds,
    required this.onRefresh,
    required this.onCompleteProfile,
    required this.onRespond,
    required this.onToggleSaved,
    super.key,
  });

  final JsonMap user;
  final List<JobKeepJob> jobs;
  final List<JsonMap> interests;
  final Set<String> savedJobIds;
  final Future<void> Function() onRefresh;
  final VoidCallback onCompleteProfile;
  final Future<void> Function(String jobId, String action) onRespond;
  final Future<void> Function(String jobId, bool saved) onToggleSaved;

  @override
  State<CandidateJobsTab> createState() => _CandidateJobsTabState();
}

class _CandidateJobsTabState extends State<CandidateJobsTab> {
  Offset _dragOffset = Offset.zero;
  bool _responding = false;
  bool _isSettling = false;
  String? _activeJobId;
  final _search = TextEditingController();
  String _modeFilter = 'Todas';
  String _areaFilter = 'Todas';
  bool _showResponses = false;

  @override
  void dispose() {
    _search.dispose();
    super.dispose();
  }

  Future<void> _respond(String jobId, String action) async {
    if (_responding) return;
    if (action == 'like') {
      final selectedJob = widget.jobs
          .where((job) => job.id == jobId)
          .firstOrNull;
      final score = selectedJob == null
          ? 0
          : compatibilityScore(widget.user, selectedJob.data);
      if (score < minimumInterestCompatibilityScore) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              'Esta vaga tem $score% de compatibilidade. É necessário atingir pelo menos $minimumInterestCompatibilityScore% para demonstrar interesse.',
            ),
          ),
        );
        return;
      }
    }
    final direction = action == 'like' ? 1.0 : -1.0;
    final width = MediaQuery.sizeOf(context).width;
    setState(() {
      _responding = true;
      _isSettling = true;
      _dragOffset = Offset(width * 1.25 * direction, 0);
    });
    try {
      await Future<void>.delayed(const Duration(milliseconds: 220));
      if (!mounted) return;
      await widget.onRespond(jobId, action);
      if (mounted) {
        setState(() {
          _activeJobId = jobId;
          _dragOffset = Offset.zero;
          _isSettling = false;
        });
      }
    } catch (_) {
      if (mounted) {
        setState(() {
          _dragOffset = Offset.zero;
          _isSettling = false;
        });
      }
    } finally {
      if (mounted) setState(() => _responding = false);
    }
  }

  void _dragUpdate(DragUpdateDetails details) {
    if (!_responding) {
      setState(
        () => _dragOffset = Offset(_dragOffset.dx + details.delta.dx, 0),
      );
    }
  }

  Future<void> _dragEnd(DragEndDetails details, JobKeepJob job) async {
    if (_responding) return;
    const threshold = 90.0;
    final velocity = details.primaryVelocity ?? 0;
    if (_dragOffset.dx.abs() >= threshold || velocity.abs() >= 700) {
      final direction = _dragOffset.dx.abs() >= threshold
          ? _dragOffset.dx.sign
          : velocity.sign;
      await _respond(job.id, direction > 0 ? 'like' : 'skip');
    } else {
      setState(() {
        _isSettling = true;
        _dragOffset = Offset.zero;
      });
      await Future<void>.delayed(const Duration(milliseconds: 180));
      if (mounted) setState(() => _isSettling = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final responded = widget.interests
        .map((item) => stringValue(item['jobId']))
        .toSet();
    final available =
        widget.jobs
            .where(
              (job) =>
                  (_showResponses
                      ? responded.contains(job.id)
                      : !responded.contains(job.id)) &&
                  job.id != _activeJobId,
            )
            .where(
              (job) =>
                  _search.text.isEmpty ||
                  '${job.title} ${job.company} ${job.area} ${job.location}'
                      .toLowerCase()
                      .contains(_search.text.toLowerCase()),
            )
            .where((job) => _modeFilter == 'Todas' || job.mode == _modeFilter)
            .where((job) => _areaFilter == 'Todas' || job.area == _areaFilter)
            .toList()
          ..sort(
            (a, b) => compatibilityScore(
              widget.user,
              b.data,
            ).compareTo(compatibilityScore(widget.user, a.data)),
          );

    return RefreshIndicator(
      onRefresh: widget.onRefresh,
      child: ListView(
        padding: const EdgeInsets.fromLTRB(20, 22, 20, 28),
        children: [
          Text(
            'O próximo passo começa aqui.',
            style: Theme.of(
              context,
            ).textTheme.headlineSmall?.copyWith(fontWeight: FontWeight.w800),
          ),
          const SizedBox(height: 6),
          Text(
            'Oportunidades escolhidas para combinar com você.',
            style: TextStyle(
              color: Theme.of(context).colorScheme.onSurfaceVariant,
            ),
          ),
          const SizedBox(height: 20),
          TextField(
            controller: _search,
            decoration: const InputDecoration(
              prefixIcon: Icon(Icons.search),
              hintText: 'Cargo, empresa ou palavra-chave',
            ),
            onChanged: (_) => setState(() {}),
          ),
          const SizedBox(height: 8),
          Row(
            children: [
              Expanded(
                child: DropdownButtonFormField<String>(
                  initialValue: _modeFilter,
                  decoration: const InputDecoration(labelText: 'Modalidade'),
                  items: const ['Todas', 'Remoto', 'Híbrido', 'Presencial']
                      .map((x) => DropdownMenuItem(value: x, child: Text(x)))
                      .toList(),
                  onChanged: (x) => setState(() => _modeFilter = x ?? 'Todas'),
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: DropdownButtonFormField<String>(
                  initialValue: widget.jobs.any((j) => j.area == _areaFilter)
                      ? _areaFilter
                      : 'Todas',
                  decoration: const InputDecoration(labelText: 'Área'),
                  items:
                      [
                            'Todas',
                            ...widget.jobs
                                .map((j) => j.area)
                                .where((x) => x.isNotEmpty)
                                .toSet(),
                          ]
                          .map(
                            (x) => DropdownMenuItem(
                              value: x,
                              child: Text(x, overflow: TextOverflow.ellipsis),
                            ),
                          )
                          .toList(),
                  onChanged: (x) => setState(() => _areaFilter = x ?? 'Todas'),
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          SegmentedButton<bool>(
            segments: const [
              ButtonSegment(value: false, label: Text('Explorar')),
              ButtonSegment(value: true, label: Text('Minhas respostas')),
            ],
            selected: {_showResponses},
            onSelectionChanged: (s) => setState(() {
              _showResponses = s.first;
              _activeJobId = null;
            }),
          ),
          const SizedBox(height: 12),
          const Card(
            color: Color(0xFFF1EDFF),
            child: Padding(
              padding: EdgeInsets.all(14),
              child: Text(
                'Para demonstrar interesse, cada vaga precisa ter pelo menos 50% de compatibilidade. Toque em “Tenho interesse” para ver a compatibilidade da vaga.',
              ),
            ),
          ),
          const SizedBox(height: 8),
          if (_showResponses)
            ...widget.interests
                .where((i) => responded.contains(stringValue(i['jobId'])))
                .map((i) {
                  final j = widget.jobs
                      .where((x) => x.id == stringValue(i['jobId']))
                      .firstOrNull;
                  if (j == null) return const SizedBox.shrink();
                  return Card(
                    child: ListTile(
                      leading: Icon(
                        stringValue(i['action']) == 'like'
                            ? Icons.favorite
                            : Icons.close,
                        color: stringValue(i['action']) == 'like'
                            ? Colors.green
                            : Colors.red,
                      ),
                      title: Text(j.title),
                      subtitle: Text(
                        '${j.company} · ${stringValue(i['action']) == 'like' ? 'Interesse enviado' : 'Recusada'}',
                      ),
                    ),
                  );
                })
          else if (available.isEmpty)
            const _EmptyCard(
              icon: Icons.search_off_rounded,
              title: 'Você viu todas as vagas',
              message: 'Volte mais tarde para conferir novas oportunidades.',
            )
          else ...[
            Text(
              'Deslize o cartão para escolher. Sua compatibilidade aparece em cada vaga.',
              style: TextStyle(
                color: Theme.of(context).colorScheme.onSurfaceVariant,
              ),
            ),
            const SizedBox(height: 12),
            GestureDetector(
              onHorizontalDragUpdate: _dragUpdate,
              onHorizontalDragEnd: (details) =>
                  _dragEnd(details, available.first),
              child: Stack(
                clipBehavior: Clip.none,
                children: [
                  if (available.length > 1)
                    Transform.translate(
                      offset: const Offset(0, 12),
                      child: Transform.scale(
                        scale: .96,
                        child: IgnorePointer(
                          child: _JobCard(
                            key: ValueKey('next-${available[1].id}'),
                            job: available[1],
                            compatibility: compatibilityScore(
                              widget.user,
                              available[1].data,
                            ),
                            saved: widget.savedJobIds.contains(available[1].id),
                            cardStyle: true,
                            canShowInterest:
                                compatibilityScore(
                                  widget.user,
                                  available[1].data,
                                ) >=
                                minimumInterestCompatibilityScore,
                            onToggleSaved: () {},
                            onLike: () {},
                            onSkip: () {},
                          ),
                        ),
                      ),
                    ),
                  AnimatedContainer(
                    duration: _isSettling
                        ? const Duration(milliseconds: 220)
                        : Duration.zero,
                    curve: Curves.easeOutCubic,
                    transform: Matrix4.identity()
                      ..translateByDouble(_dragOffset.dx, 0, 0, 1)
                      ..rotateZ((_dragOffset.dx / 900).clamp(-.14, .14)),
                    transformAlignment: Alignment.center,
                    child: _JobCard(
                      key: ValueKey(available.first.id),
                      job: available.first,
                      compatibility: compatibilityScore(
                        widget.user,
                        available.first.data,
                      ),
                      saved: widget.savedJobIds.contains(available.first.id),
                      cardStyle: true,
                      canShowInterest:
                          compatibilityScore(
                            widget.user,
                            available.first.data,
                          ) >=
                          minimumInterestCompatibilityScore,
                      onToggleSaved: () => widget.onToggleSaved(
                        available.first.id,
                        widget.savedJobIds.contains(available.first.id),
                      ),
                      onLike: () => _respond(available.first.id, 'like'),
                      onSkip: () => _respond(available.first.id, 'skip'),
                    ),
                  ),
                  if (_dragOffset.dx.abs() > 8)
                    Positioned(
                      top: 28,
                      left: _dragOffset.dx > 0 ? 22 : null,
                      right: _dragOffset.dx < 0 ? 22 : null,
                      child: IgnorePointer(
                        child: AnimatedOpacity(
                          duration: const Duration(milliseconds: 70),
                          opacity: (_dragOffset.dx.abs() / 110).clamp(0, .92),
                          child: Transform.rotate(
                            angle: _dragOffset.dx > 0 ? -.16 : .16,
                            child: Container(
                              padding: const EdgeInsets.all(9),
                              decoration: BoxDecoration(
                                color: Colors.white.withValues(alpha: .94),
                                border: Border.all(
                                  color: _dragOffset.dx > 0
                                      ? const Color(0xFF25B77A)
                                      : const Color(0xFFE84C68),
                                  width: 3,
                                ),
                                borderRadius: BorderRadius.circular(14),
                                boxShadow: const [
                                  BoxShadow(
                                    color: Color(0x22000000),
                                    blurRadius: 8,
                                    offset: Offset(0, 3),
                                  ),
                                ],
                              ),
                              child: Icon(
                                _dragOffset.dx > 0
                                    ? Icons.favorite_rounded
                                    : Icons.close_rounded,
                                size: 40,
                                color: _dragOffset.dx > 0
                                    ? const Color(0xFF25B77A)
                                    : const Color(0xFFE84C68),
                              ),
                            ),
                          ),
                        ),
                      ),
                    ),
                ],
              ),
            ),
            const SizedBox(height: 14),
            Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                _SwipeActionButton(
                  icon: Icons.close_rounded,
                  color: const Color(0xFFE84C68),
                  label: 'Recusar',
                  onPressed: () => _respond(available.first.id, 'skip'),
                ),
                const SizedBox(width: 22),
                _SwipeActionButton(
                  icon: Icons.star_rounded,
                  color: const Color(0xFF36A5E8),
                  label: 'Salvar',
                  onPressed: () => widget.onToggleSaved(
                    available.first.id,
                    widget.savedJobIds.contains(available.first.id),
                  ),
                ),
                const SizedBox(width: 22),
                _SwipeActionButton(
                  icon: Icons.favorite_rounded,
                  color: const Color(0xFF35C98A),
                  label: 'Interesse',
                  onPressed: () => _respond(available.first.id, 'like'),
                ),
              ],
            ),
            if (available.length > 1)
              Padding(
                padding: const EdgeInsets.only(top: 8),
                child: Text(
                  '${available.length} oportunidades · ordenadas por compatibilidade',
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    color: Theme.of(context).colorScheme.onSurfaceVariant,
                  ),
                ),
              ),
            TextButton.icon(
              onPressed: () =>
                  _showJobDetails(context, widget.user, available.first),
              icon: const Icon(Icons.info_outline),
              label: const Text('Ver detalhes e compatibilidade'),
            ),
          ],
        ],
      ),
    );
  }
}

class _CompatibilityBreakdown extends StatelessWidget {
  const _CompatibilityBreakdown({
    required this.factors,
    this.initiallyExpanded = false,
  });

  final List<CompatibilityFactorScore> factors;
  final bool initiallyExpanded;

  @override
  Widget build(BuildContext context) => ExpansionTile(
    initiallyExpanded: initiallyExpanded,
    tilePadding: EdgeInsets.zero,
    childrenPadding: const EdgeInsets.only(bottom: 8),
    title: const Text('Pesos por critério'),
    children: factors
        .map(
          (factor) => Padding(
            padding: const EdgeInsets.only(bottom: 12),
            child: Column(
              children: [
                Row(
                  children: [
                    Expanded(child: Text(factor.label)),
                    Text('Peso ${factor.weight}%'),
                    const SizedBox(width: 14),
                    SizedBox(
                      width: 44,
                      child: Text(
                        factor.score == null ? 'N/D' : '${factor.score}%',
                        textAlign: TextAlign.end,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 5),
                LinearProgressIndicator(
                  value: (factor.score ?? 0) / 100,
                  minHeight: 5,
                  borderRadius: BorderRadius.circular(5),
                ),
              ],
            ),
          ),
        )
        .toList(),
  );
}

void _showJobDetails(BuildContext context, JsonMap user, JobKeepJob job) {
  final score = compatibilityScore(user, job.data);
  showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    builder: (context) => SafeArea(
      child: Padding(
        padding: const EdgeInsets.fromLTRB(22, 20, 22, 30),
        child: SingleChildScrollView(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(
                job.title,
                style: Theme.of(context).textTheme.headlineSmall?.copyWith(
                  fontWeight: FontWeight.w800,
                ),
              ),
              Text('${job.company} · ${job.area} · ${job.level}'),
              const SizedBox(height: 12),
              if (score < minimumInterestCompatibilityScore)
                Card(
                  color: const Color(0xFFF1EDFF),
                  child: Padding(
                    padding: const EdgeInsets.all(14),
                    child: Text(
                      'Esta vaga tem $score% de compatibilidade. É necessário atingir pelo menos $minimumInterestCompatibilityScore% para demonstrar interesse.',
                    ),
                  ),
                ),
              if (score < minimumInterestCompatibilityScore)
                const SizedBox(height: 12),
              Text(
                '$score% compatível',
                style: const TextStyle(
                  color: Color(0xFF6036D9),
                  fontWeight: FontWeight.bold,
                ),
              ),
              Text(
                'Pesos-base por critério. N/D não entra na nota. Cobertura avaliada: ${compatibilityCoverage(user, job.data)}%.',
                style: Theme.of(context).textTheme.bodySmall,
              ),
              _CompatibilityBreakdown(
                factors: compatibilityFactors(user, job.data),
                initiallyExpanded: true,
              ),
              const SizedBox(height: 12),
              Text(job.description),
              const SizedBox(height: 16),
              Text(
                'Requisitos e competências',
                style: Theme.of(context).textTheme.titleMedium,
              ),
              Text(
                job.requirements.isEmpty ? 'Não informados' : job.requirements,
              ),
              if (job.education.isNotEmpty) Text('Formação: ${job.education}'),
              if (stringValue(job.data['experienceYears']).isNotEmpty)
                Text('Experiência: ${job.data['experienceYears']} anos'),
              const SizedBox(height: 12),
              Text('${job.location} · ${job.mode} · ${job.salaryLabel}'),
            ],
          ),
        ),
      ),
    ),
  );
}

class SavedJobsTab extends StatelessWidget {
  const SavedJobsTab({
    required this.user,
    required this.jobs,
    required this.savedJobIds,
    required this.onRespond,
    required this.onToggleSaved,
    super.key,
  });

  final JsonMap user;
  final List<JobKeepJob> jobs;
  final Set<String> savedJobIds;
  final Future<void> Function(String jobId, String action) onRespond;
  final Future<void> Function(String jobId, bool saved) onToggleSaved;

  @override
  Widget build(BuildContext context) => ListView(
    padding: const EdgeInsets.fromLTRB(20, 22, 20, 28),
    children: [
      Text(
        'Vagas salvas',
        style: Theme.of(
          context,
        ).textTheme.headlineSmall?.copyWith(fontWeight: FontWeight.w800),
      ),
      const SizedBox(height: 6),
      const Text(
        'Guarde oportunidades para consultar quando quiser.',
        style: TextStyle(color: Color(0xFF65738A)),
      ),
      const SizedBox(height: 12),
      const Card(
        color: Color(0xFFF1EDFF),
        child: Padding(
          padding: EdgeInsets.all(14),
          child: Text(
            'Para demonstrar interesse, cada vaga precisa ter pelo menos 50% de compatibilidade.',
          ),
        ),
      ),
      const SizedBox(height: 18),
      if (jobs.isEmpty)
        const _EmptyCard(
          icon: Icons.bookmark_border_rounded,
          title: 'Nenhuma vaga salva',
          message: 'Toque no marcador de uma oportunidade para guardá-la aqui.',
        )
      else
        ...jobs.map((job) {
          final saved = savedJobIds.contains(job.id);
          return Padding(
            padding: const EdgeInsets.only(bottom: 14),
            child: _JobCard(
              job: job,
              compatibility: compatibilityScore(user, job.data),
              saved: saved,
              onToggleSaved: () => onToggleSaved(job.id, saved),
              onLike: () => onRespond(job.id, 'like'),
              canShowInterest:
                  compatibilityScore(user, job.data) >=
                  minimumInterestCompatibilityScore,
              onSkip: () => onRespond(job.id, 'skip'),
            ),
          );
        }),
    ],
  );
}

class _JobCard extends StatelessWidget {
  const _JobCard({
    required this.job,
    required this.compatibility,
    required this.saved,
    required this.onToggleSaved,
    required this.onLike,
    required this.onSkip,
    this.cardStyle = false,
    this.canShowInterest = true,
    super.key,
  });

  final JobKeepJob job;
  final int compatibility;
  final bool saved;
  final bool cardStyle;
  final bool canShowInterest;
  final VoidCallback onToggleSaved;
  final VoidCallback onLike;
  final VoidCallback onSkip;

  @override
  Widget build(BuildContext context) {
    final bannerColor = _colorFromHex(job.bannerColor);
    return Card(
      clipBehavior: Clip.antiAlias,
      elevation: cardStyle ? 8 : 1,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(cardStyle ? 28 : 16),
      ),
      child: Padding(
        padding: EdgeInsets.all(cardStyle ? 12 : 18),
        child: DefaultTextStyle.merge(
          style: TextStyle(
            fontFamily: _fontFamilyFromCss(job.companyFontFamily),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              if (cardStyle) ...[
                _JobHero(
                  job: job,
                  color: bannerColor,
                  saved: saved,
                  onToggleSaved: onToggleSaved,
                ),
                const SizedBox(height: 16),
              ] else if (job.bannerUrl.isNotEmpty) ...[
                ClipRRect(
                  borderRadius: BorderRadius.circular(12),
                  child: Image.network(
                    job.bannerUrl,
                    width: double.infinity,
                    height: 110,
                    fit: BoxFit.cover,
                    errorBuilder: (_, _, _) => const SizedBox.shrink(),
                  ),
                ),
                const SizedBox(height: 12),
              ],
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  if (!cardStyle) ...[
                    _CompanyLogo(name: job.company, imageUrl: job.logoUrl),
                    const SizedBox(width: 12),
                  ],
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          job.title,
                          style: TextStyle(
                            fontSize: cardStyle ? 23 : 18,
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                        const SizedBox(height: 4),
                        Text(
                          job.company,
                          style: const TextStyle(color: Color(0xFF65738A)),
                        ),
                      ],
                    ),
                  ),
                  if (!cardStyle)
                    IconButton(
                      tooltip: saved ? 'Remover dos salvos' : 'Salvar vaga',
                      onPressed: onToggleSaved,
                      icon: Icon(
                        saved
                            ? Icons.bookmark_rounded
                            : Icons.bookmark_border_rounded,
                        color: saved ? const Color(0xFF6036D9) : null,
                      ),
                    ),
                  if (!cardStyle)
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 9,
                        vertical: 6,
                      ),
                      decoration: BoxDecoration(
                        color: const Color(0xFFF1EDFF),
                        borderRadius: BorderRadius.circular(20),
                      ),
                      child: Text(
                        '$compatibility%',
                        style: const TextStyle(
                          color: Color(0xFF6036D9),
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                    ),
                ],
              ),
              if (cardStyle) ...[
                const SizedBox(height: 12),
                Row(
                  children: [
                    Expanded(
                      child: ClipRRect(
                        borderRadius: BorderRadius.circular(8),
                        child: LinearProgressIndicator(
                          value: compatibility / 100,
                          minHeight: 7,
                          backgroundColor: const Color(0xFFE9E8F1),
                          color: const Color(0xFF6036D9),
                        ),
                      ),
                    ),
                    const SizedBox(width: 10),
                    Text(
                      '$compatibility% compatível',
                      style: const TextStyle(
                        color: Color(0xFF6036D9),
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                  ],
                ),
              ],
              const SizedBox(height: 14),
              Wrap(
                spacing: 12,
                runSpacing: 8,
                children: [
                  _Meta(icon: Icons.location_on_outlined, text: job.location),
                  _Meta(icon: Icons.laptop_outlined, text: job.mode),
                  _Meta(icon: Icons.payments_outlined, text: job.salaryLabel),
                ].where((item) => item.text.trim().isNotEmpty).toList(),
              ),
              if (job.description.isNotEmpty) ...[
                const SizedBox(height: 14),
                Text(
                  job.description,
                  maxLines: cardStyle ? 3 : 4,
                  overflow: TextOverflow.ellipsis,
                ),
              ],
              if (job.requirements.isNotEmpty) ...[
                const SizedBox(height: 12),
                Text(
                  'Requisitos: ${job.requirements}',
                  style: const TextStyle(color: Color(0xFF65738A)),
                ),
              ],
              if (!cardStyle) ...[
                const SizedBox(height: 16),
                Row(
                  children: [
                    Expanded(
                      child: OutlinedButton.icon(
                        onPressed: onSkip,
                        icon: const Icon(Icons.close_rounded),
                        label: const Text('Passar'),
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: FilledButton.icon(
                        onPressed: canShowInterest
                            ? onLike
                            : () => ScaffoldMessenger.of(context).showSnackBar(
                                SnackBar(
                                  content: Text(
                                    'Esta vaga tem $compatibility% de compatibilidade. É necessário atingir pelo menos $minimumInterestCompatibilityScore% para demonstrar interesse.',
                                  ),
                                ),
                              ),
                        icon: const Icon(Icons.favorite_border),
                        label: const Text('Tenho interesse'),
                      ),
                    ),
                  ],
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }
}

class _JobHero extends StatelessWidget {
  const _JobHero({
    required this.job,
    required this.color,
    required this.saved,
    required this.onToggleSaved,
  });

  final JobKeepJob job;
  final Color color;
  final bool saved;
  final VoidCallback onToggleSaved;

  @override
  Widget build(BuildContext context) {
    const foreground = Colors.white;
    return ClipRRect(
      borderRadius: BorderRadius.circular(20),
      child: SizedBox(
        height: 220,
        width: double.infinity,
        child: Stack(
          fit: StackFit.expand,
          children: [
            ColoredBox(color: color),
            if (job.bannerUrl.isNotEmpty)
              Image.network(
                job.bannerUrl,
                fit: BoxFit.cover,
                errorBuilder: (_, _, _) => _HeroArtwork(job: job, color: color),
              )
            else
              _HeroArtwork(job: job, color: color),
            DecoratedBox(
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  begin: Alignment.topCenter,
                  end: Alignment.bottomCenter,
                  colors: [
                    Colors.black.withValues(alpha: .04),
                    Colors.black.withValues(alpha: .72),
                  ],
                ),
              ),
            ),
            Positioned(
              top: 14,
              right: 14,
              child: DecoratedBox(
                decoration: BoxDecoration(
                  color: Colors.white.withValues(alpha: .94),
                  borderRadius: BorderRadius.circular(20),
                ),
                child: Padding(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 11,
                    vertical: 7,
                  ),
                  child: Text(
                    '${job.area}${job.level.isEmpty ? '' : ' · ${job.level}'}',
                    style: const TextStyle(
                      fontSize: 11,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
              ),
            ),
            Positioned(
              left: 16,
              bottom: 16,
              right: 56,
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.end,
                children: [
                  _CompanyLogo(name: job.company, imageUrl: job.logoUrl),
                  const SizedBox(width: 11),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Text(
                          job.title,
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(
                            color: foreground,
                            fontSize: 20,
                            fontWeight: FontWeight.w900,
                          ),
                        ),
                        const SizedBox(height: 3),
                        Text(
                          job.company,
                          style: TextStyle(
                            color: foreground.withValues(alpha: .88),
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
            Positioned(
              right: 14,
              bottom: 14,
              child: IconButton.filledTonal(
                tooltip: 'Salvar vaga',
                onPressed: onToggleSaved,
                icon: Icon(
                  saved
                      ? Icons.bookmark_rounded
                      : Icons.bookmark_border_rounded,
                ),
                style: IconButton.styleFrom(
                  backgroundColor: Colors.white.withValues(alpha: .92),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _HeroArtwork extends StatelessWidget {
  const _HeroArtwork({required this.job, required this.color});

  final JobKeepJob job;
  final Color color;

  @override
  Widget build(BuildContext context) => Stack(
    children: [
      Positioned(
        right: -35,
        top: -70,
        child: _ArtworkCircle(
          color: Colors.white.withValues(alpha: .14),
          size: 230,
        ),
      ),
      Positioned(
        left: 70,
        bottom: -145,
        child: _ArtworkCircle(
          color: Colors.black.withValues(alpha: .11),
          size: 260,
        ),
      ),
      Center(
        child: job.logoUrl.isEmpty
            ? const Icon(
                Icons.work_outline_rounded,
                size: 86,
                color: Color(0xD9FFFFFF),
              )
            : _CompanyLogo(name: job.company, imageUrl: job.logoUrl, size: 88),
      ),
    ],
  );
}

class _ArtworkCircle extends StatelessWidget {
  const _ArtworkCircle({required this.color, required this.size});

  final Color color;
  final double size;

  @override
  Widget build(BuildContext context) => Container(
    width: size,
    height: size,
    decoration: BoxDecoration(shape: BoxShape.circle, color: color),
  );
}

Color _colorFromHex(String value) {
  final normalized = value.replaceFirst('#', '');
  final parsed = int.tryParse(normalized, radix: 16);
  return parsed == null ? const Color(0xFF4F46E5) : Color(0xFF000000 | parsed);
}

String? _fontFamilyFromCss(String cssFamily) {
  if (cssFamily.trim().isEmpty) return null;
  return cssFamily
      .split(',')
      .first
      .trim()
      .replaceAll('"', '')
      .replaceAll("'", '');
}

class SettingsTab extends StatelessWidget {
  const SettingsTab({
    required this.api,
    required this.user,
    required this.onLogout,
    super.key,
  });

  final ApiClient api;
  final JsonMap user;
  final Future<void> Function() onLogout;

  Future<void> _export(BuildContext context) async {
    await Clipboard.setData(
      ClipboardData(text: const JsonEncoder.withIndent('  ').convert(user)),
    );
    if (context.mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text(
            'Dados do perfil copiados para a área de transferência.',
          ),
        ),
      );
    }
  }

  Future<void> _deleteAccount(BuildContext context) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Excluir minha conta?'),
        content: const Text(
          'Sua conta e os dados associados serão removidos. Essa ação não pode ser desfeita.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Cancelar'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(context, true),
            child: const Text('Excluir conta'),
          ),
        ],
      ),
    );
    if (confirmed != true || !context.mounted) return;
    try {
      await api.delete('/me');
      await onLogout();
    } on ApiException catch (error) {
      if (context.mounted) {
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(SnackBar(content: Text(error.message)));
      }
    }
  }

  @override
  Widget build(BuildContext context) => ListView(
    padding: const EdgeInsets.fromLTRB(20, 22, 20, 28),
    children: [
      Text(
        'Configurações',
        style: Theme.of(
          context,
        ).textTheme.headlineSmall?.copyWith(fontWeight: FontWeight.w800),
      ),
      const SizedBox(height: 6),
      const Text('Gerencie seus dados e sua conta.'),
      const SizedBox(height: 18),
      Card(
        child: ListTile(
          leading: const Icon(Icons.download_outlined),
          title: const Text('Exportar perfil'),
          subtitle: const Text('Copie os dados do seu perfil em JSON.'),
          trailing: const Icon(Icons.chevron_right),
          onTap: () => _export(context),
        ),
      ),
      const SizedBox(height: 10),
      Card(
        color: Theme.of(context).colorScheme.errorContainer,
        child: ListTile(
          leading: Icon(
            Icons.delete_outline,
            color: Theme.of(context).colorScheme.error,
          ),
          title: const Text('Excluir minha conta'),
          subtitle: const Text('Remove seu acesso e os dados associados.'),
          onTap: () => _deleteAccount(context),
        ),
      ),
    ],
  );
}

class AdminTab extends StatelessWidget {
  const AdminTab({
    required this.users,
    required this.jobs,
    required this.matchCount,
    required this.currentUserId,
    required this.onSetActive,
    required this.onDeleteUser,
    required this.onDeleteJob,
    required this.onRestoreDemo,
    super.key,
  });

  final List<JsonMap> users;
  final List<JobKeepJob> jobs;
  final int matchCount;
  final String currentUserId;
  final Future<void> Function(String id, bool active) onSetActive;
  final Future<void> Function(String id) onDeleteUser;
  final Future<void> Function(String id) onDeleteJob;
  final Future<void> Function() onRestoreDemo;

  Future<bool> _confirm(
    BuildContext context,
    String title,
    String message,
  ) async =>
      await showDialog<bool>(
        context: context,
        builder: (context) => AlertDialog(
          title: Text(title),
          content: Text(message),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context, false),
              child: const Text('Cancelar'),
            ),
            FilledButton(
              onPressed: () => Navigator.pop(context, true),
              child: const Text('Confirmar'),
            ),
          ],
        ),
      ) ??
      false;

  @override
  Widget build(BuildContext context) => ListView(
    padding: const EdgeInsets.fromLTRB(20, 22, 20, 28),
    children: [
      Text(
        'Painel administrativo',
        style: Theme.of(
          context,
        ).textTheme.headlineSmall?.copyWith(fontWeight: FontWeight.w800),
      ),
      const SizedBox(height: 6),
      const Text('Gerencie usuários e oportunidades cadastrados.'),
      const SizedBox(height: 16),
      Row(
        children: [
          Expanded(
            child: _AdminCount(
              label: 'Usuários',
              count: users.length,
              icon: Icons.people_outline,
            ),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: _AdminCount(
              label: 'Vagas',
              count: jobs.length,
              icon: Icons.work_outline,
            ),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: _AdminCount(
              label: 'Matches',
              count: matchCount,
              icon: Icons.favorite_outline,
            ),
          ),
        ],
      ),
      const SizedBox(height: 14),
      OutlinedButton.icon(
        onPressed: () async {
          if (await _confirm(
            context,
            'Restaurar demonstração?',
            'As alterações nos registros de demonstração serão apagadas.',
          )) {
            await onRestoreDemo();
          }
        },
        icon: const Icon(Icons.restart_alt),
        label: const Text('Restaurar demonstração'),
      ),
      const SizedBox(height: 18),
      const Text(
        'Usuários',
        style: TextStyle(fontSize: 18, fontWeight: FontWeight.w800),
      ),
      const SizedBox(height: 8),
      ...users.map((person) {
        final id = stringValue(person['id']);
        final active = person['active'] != false;
        final role = switch (stringValue(person['role'])) {
          'candidate' => 'Candidato',
          'company' => 'Empresa',
          _ => 'Admin',
        };
        return Card(
          child: ListTile(
            title: Text(stringValue(person['name'], 'Conta')),
            subtitle: Text(
              '${stringValue(person['email'])} · $role · ${active ? 'Ativa' : 'Desativada'}',
            ),
            isThreeLine: true,
            trailing: PopupMenuButton<String>(
              onSelected: (action) async {
                if (action == 'active') {
                  await onSetActive(id, !active);
                } else if (action == 'delete') {
                  final confirmed = await _confirm(
                    context,
                    'Excluir conta?',
                    'Excluir ${stringValue(person['email'])}?',
                  );
                  if (!context.mounted || !confirmed) return;
                  await onDeleteUser(id);
                }
              },
              itemBuilder: (_) => [
                if (id != currentUserId)
                  PopupMenuItem(
                    value: 'active',
                    child: Text(active ? 'Desativar' : 'Ativar'),
                  ),
                if (id != currentUserId)
                  const PopupMenuItem(value: 'delete', child: Text('Excluir')),
              ],
            ),
          ),
        );
      }),
      const SizedBox(height: 16),
      const Text(
        'Vagas cadastradas',
        style: TextStyle(fontSize: 18, fontWeight: FontWeight.w800),
      ),
      const SizedBox(height: 8),
      ...jobs.map(
        (job) => Card(
          child: ListTile(
            title: Text(job.title),
            subtitle: Text('${job.company} · ${job.area}'),
            trailing: IconButton(
              tooltip: 'Excluir vaga',
              icon: const Icon(Icons.delete_outline),
              onPressed: () async {
                if (await _confirm(
                  context,
                  'Excluir vaga?',
                  'A vaga “${job.title}” será removida.',
                )) {
                  await onDeleteJob(job.id);
                }
              },
            ),
          ),
        ),
      ),
    ],
  );
}

class _AdminCount extends StatelessWidget {
  const _AdminCount({
    required this.label,
    required this.count,
    required this.icon,
  });

  final String label;
  final int count;
  final IconData icon;

  @override
  Widget build(BuildContext context) => Card(
    child: Padding(
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(icon, color: Theme.of(context).colorScheme.primary),
          const SizedBox(height: 8),
          Text(label),
          Text('$count', style: Theme.of(context).textTheme.headlineSmall),
        ],
      ),
    ),
  );
}

class _SwipeActionButton extends StatelessWidget {
  const _SwipeActionButton({
    required this.icon,
    required this.color,
    required this.label,
    required this.onPressed,
  });

  final IconData icon;
  final Color color;
  final String label;
  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) => Column(
    mainAxisSize: MainAxisSize.min,
    children: [
      Material(
        color: Colors.white,
        shape: const CircleBorder(),
        elevation: 3,
        child: IconButton(
          onPressed: onPressed,
          icon: Icon(icon, color: color, size: 25),
          iconSize: 25,
          tooltip: label,
          style: IconButton.styleFrom(fixedSize: const Size(54, 54)),
        ),
      ),
      const SizedBox(height: 5),
      Text(label, style: const TextStyle(fontSize: 12)),
    ],
  );
}

class CompanyJobsTab extends StatelessWidget {
  const CompanyJobsTab({
    required this.user,
    required this.jobs,
    required this.onEdit,
    required this.onDelete,
    required this.onCandidates,
    super.key,
  });

  final JobKeepUser user;
  final List<JobKeepJob> jobs;
  final Future<void> Function([JobKeepJob? job]) onEdit;
  final Future<void> Function(JobKeepJob job) onDelete;
  final void Function(String jobId) onCandidates;

  @override
  Widget build(BuildContext context) {
    final ownJobs = jobs.where((job) => job.companyId == user.id).toList();
    return ListView(
      padding: const EdgeInsets.fromLTRB(20, 22, 20, 28),
      children: [
        Row(
          children: [
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Suas vagas',
                    style: Theme.of(context).textTheme.headlineSmall?.copyWith(
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                  const SizedBox(height: 5),
                  Text(
                    'Publique oportunidades e acompanhe os candidatos.',
                    style: TextStyle(
                      color: Theme.of(context).colorScheme.onSurfaceVariant,
                    ),
                  ),
                ],
              ),
            ),
            IconButton.filled(
              tooltip: 'Criar vaga',
              onPressed: () => onEdit(),
              icon: const Icon(Icons.add),
            ),
          ],
        ),
        const SizedBox(height: 20),
        if (ownJobs.isEmpty)
          const _EmptyCard(
            icon: Icons.work_outline,
            title: 'Nenhuma vaga publicada',
            message:
                'Crie sua primeira vaga para começar a encontrar talentos.',
          )
        else
          ...ownJobs.map(
            (job) => Padding(
              padding: const EdgeInsets.only(bottom: 12),
              child: Card(
                child: Padding(
                  padding: const EdgeInsets.all(16),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Expanded(
                            child: Text(
                              job.title,
                              style: const TextStyle(
                                fontSize: 17,
                                fontWeight: FontWeight.w800,
                              ),
                            ),
                          ),
                          PopupMenuButton<String>(
                            onSelected: (value) {
                              if (value == 'edit') onEdit(job);
                              if (value == 'delete') onDelete(job);
                            },
                            itemBuilder: (_) => const [
                              PopupMenuItem(
                                value: 'edit',
                                child: Text('Editar'),
                              ),
                              PopupMenuItem(
                                value: 'delete',
                                child: Text('Excluir'),
                              ),
                            ],
                          ),
                        ],
                      ),
                      Text(
                        '${job.area} · ${job.location} · ${job.mode}',
                        style: const TextStyle(color: Color(0xFF65738A)),
                      ),
                      const SizedBox(height: 7),
                      Text(
                        job.salaryLabel,
                        style: const TextStyle(fontWeight: FontWeight.w600),
                      ),
                      const SizedBox(height: 10),
                      Align(
                        alignment: Alignment.centerLeft,
                        child: TextButton.icon(
                          onPressed: () => onCandidates(job.id),
                          icon: const Icon(Icons.people_outline),
                          label: const Text('Ver candidatos interessados'),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
      ],
    );
  }
}

class CompanyCandidatesTab extends StatelessWidget {
  const CompanyCandidatesTab({
    required this.user,
    required this.jobs,
    required this.users,
    required this.interests,
    required this.companyInterests,
    required this.applications,
    required this.matches,
    required this.selectedJobId,
    required this.onJobSelected,
    required this.onRespond,
    required this.onApplicationStatus,
    required this.onChat,
    super.key,
  });

  final JobKeepUser user;
  final List<JobKeepJob> jobs;
  final List<JsonMap> users;
  final List<JsonMap> interests;
  final List<JsonMap> companyInterests;
  final List<JsonMap> applications;
  final List<JsonMap> matches;
  final String? selectedJobId;
  final ValueChanged<String?> onJobSelected;
  final Future<void> Function(String candidateId, String jobId, String action)
  onRespond;
  final Future<void> Function(String applicationId, String status)
  onApplicationStatus;
  final void Function(JobKeepMatch match, String name, String title) onChat;

  @override
  Widget build(BuildContext context) {
    final ownJobs = jobs.where((job) => job.companyId == user.id).toList();
    final currentId = ownJobs.any((job) => job.id == selectedJobId)
        ? selectedJobId!
        : ownJobs.firstOrNull?.id;
    final selected = ownJobs.where((job) => job.id == currentId).firstOrNull;
    final interested = interests
        .where((item) => item['jobId'] == currentId && item['action'] == 'like')
        .toList();

    return ListView(
      padding: const EdgeInsets.fromLTRB(20, 22, 20, 28),
      children: [
        Text(
          'Candidatos interessados',
          style: Theme.of(
            context,
          ).textTheme.headlineSmall?.copyWith(fontWeight: FontWeight.w800),
        ),
        const SizedBox(height: 6),
        Text(
          'Quando houver interesse mútuo, a conversa fica disponível.',
          style: TextStyle(
            color: Theme.of(context).colorScheme.onSurfaceVariant,
          ),
        ),
        const SizedBox(height: 18),
        if (ownJobs.isNotEmpty)
          DropdownButtonFormField<String>(
            initialValue: currentId,
            decoration: const InputDecoration(labelText: 'Vaga'),
            items: ownJobs
                .map(
                  (job) => DropdownMenuItem(
                    value: job.id,
                    child: Text(job.title, overflow: TextOverflow.ellipsis),
                  ),
                )
                .toList(),
            onChanged: onJobSelected,
          ),
        const SizedBox(height: 16),
        if (ownJobs.isEmpty)
          const _EmptyCard(
            icon: Icons.work_outline,
            title: 'Publique uma vaga',
            message: 'Depois você poderá acompanhar as pessoas interessadas.',
          )
        else if (interested.isEmpty)
          const _EmptyCard(
            icon: Icons.people_outline,
            title: 'Ainda não há interessados',
            message:
                'Os candidatos que demonstrarem interesse aparecerão aqui.',
          )
        else
          ...interested.map((interest) {
            final candidateId = stringValue(interest['userId']);
            final candidate = users
                .where((item) => item['id'] == candidateId)
                .firstOrNull;
            if (candidate == null) return const SizedBox.shrink();
            final person = JobKeepUser(candidate);
            final companyAction = companyInterests
                .where(
                  (item) =>
                      item['candidateId'] == candidateId &&
                      item['jobId'] == currentId,
                )
                .firstOrNull;
            final application = applications
                .where(
                  (item) =>
                      item['candidateId'] == candidateId &&
                      item['jobId'] == currentId,
                )
                .firstOrNull;
            final matchData = matches
                .where(
                  (item) =>
                      item['candidateId'] == candidateId &&
                      item['jobId'] == currentId,
                )
                .firstOrNull;
            final score = selected == null
                ? 50
                : compatibilityScore(candidate, selected.data);
            return Padding(
              padding: const EdgeInsets.only(bottom: 12),
              child: Card(
                child: Padding(
                  padding: const EdgeInsets.all(16),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        person.name,
                        style: const TextStyle(
                          fontSize: 17,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                      Text(
                        person.title.isEmpty ? 'Profissional' : person.title,
                        style: const TextStyle(color: Color(0xFF65738A)),
                      ),
                      const SizedBox(height: 8),
                      Text(
                        '$score% compatível',
                        style: const TextStyle(
                          color: Color(0xFF6036D9),
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                      if (selected != null)
                        _CompatibilityBreakdown(
                          factors: compatibilityFactors(
                            candidate,
                            selected.data,
                          ),
                        ),
                      if (person.location.isNotEmpty) Text(person.location),
                      if (application != null) ...[
                        const SizedBox(height: 10),
                        DropdownButtonFormField<String>(
                          initialValue: stringValue(
                            application['status'],
                            'Enviada',
                          ),
                          decoration: const InputDecoration(
                            labelText: 'Etapa da candidatura',
                          ),
                          items:
                              const [
                                    'Enviada',
                                    'Em análise',
                                    'Em andamento',
                                    'Aprovada',
                                    'Rejeitada',
                                  ]
                                  .map(
                                    (status) => DropdownMenuItem(
                                      value: status,
                                      child: Text(status),
                                    ),
                                  )
                                  .toList(),
                          onChanged: (status) {
                            if (status != null) {
                              onApplicationStatus(
                                stringValue(application['id']),
                                status,
                              );
                            }
                          },
                        ),
                      ],
                      if (person.bio.isNotEmpty) ...[
                        const SizedBox(height: 8),
                        Text(
                          person.bio,
                          maxLines: 3,
                          overflow: TextOverflow.ellipsis,
                        ),
                      ],
                      if (matchData != null) ...[
                        const SizedBox(height: 12),
                        FilledButton.icon(
                          onPressed: () => onChat(
                            JobKeepMatch(matchData),
                            person.name,
                            selected?.title ?? 'Vaga',
                          ),
                          icon: const Icon(Icons.chat_bubble_outline),
                          label: const Text('Abrir chat'),
                        ),
                      ] else if (companyAction?['action'] == 'like') ...[
                        const SizedBox(height: 8),
                        Text(
                          score < 50
                              ? 'Interesse mútuo. O chat é liberado a partir de 50% de compatibilidade.'
                              : 'Interesse registrado. Atualize para sincronizar o match.',
                          style: const TextStyle(color: Color(0xFF6036D9)),
                        ),
                      ] else if (companyAction?['action'] == 'skip') ...[
                        const SizedBox(height: 8),
                        const Text('Perfil recusado para esta vaga.'),
                        const SizedBox(height: 8),
                        OutlinedButton.icon(
                          onPressed: currentId == null
                              ? null
                              : () => onRespond(candidateId, currentId, 'like'),
                          icon: const Icon(Icons.favorite_border),
                          label: const Text('Reconsiderar perfil'),
                        ),
                      ] else ...[
                        const SizedBox(height: 10),
                        Row(
                          children: [
                            Expanded(
                              child: OutlinedButton.icon(
                                onPressed: currentId == null
                                    ? null
                                    : () => onRespond(
                                        candidateId,
                                        currentId,
                                        'skip',
                                      ),
                                icon: const Icon(Icons.close),
                                label: const Text('Recusar'),
                              ),
                            ),
                            const SizedBox(width: 10),
                            Expanded(
                              child: FilledButton.icon(
                                onPressed: currentId == null
                                    ? null
                                    : () => onRespond(
                                        candidateId,
                                        currentId,
                                        'like',
                                      ),
                                icon: const Icon(Icons.favorite_border),
                                label: const Text('Interesse'),
                              ),
                            ),
                          ],
                        ),
                      ],
                    ],
                  ),
                ),
              ),
            );
          }),
      ],
    );
  }
}

class ApplicationsTab extends StatelessWidget {
  const ApplicationsTab({
    required this.user,
    required this.jobs,
    required this.applications,
    super.key,
  });

  final JobKeepUser user;
  final List<JobKeepJob> jobs;
  final List<JsonMap> applications;

  @override
  Widget build(BuildContext context) {
    final mine = applications
        .where((item) => item['candidateId'] == user.id)
        .toList();
    return ListView(
      padding: const EdgeInsets.fromLTRB(20, 22, 20, 28),
      children: [
        Text(
          'Minhas candidaturas',
          style: Theme.of(
            context,
          ).textTheme.headlineSmall?.copyWith(fontWeight: FontWeight.w800),
        ),
        const SizedBox(height: 6),
        Text(
          'Acompanhe as etapas das oportunidades em que demonstrou interesse.',
          style: TextStyle(
            color: Theme.of(context).colorScheme.onSurfaceVariant,
          ),
        ),
        const SizedBox(height: 18),
        if (mine.isEmpty)
          const _EmptyCard(
            icon: Icons.assignment_outlined,
            title: 'Nenhuma candidatura ainda',
            message:
                'Quando você demonstrar interesse em uma vaga, ela aparecerá aqui.',
          ),
        ...mine.map((application) {
          final job = jobs
              .where((item) => item.id == application['jobId'])
              .firstOrNull;
          final status = stringValue(application['status'], 'Enviada');
          return Padding(
            padding: const EdgeInsets.only(bottom: 12),
            child: Card(
              child: ListTile(
                contentPadding: const EdgeInsets.all(16),
                leading: const _IconTile(icon: Icons.assignment_outlined),
                title: Text(
                  job?.title ?? 'Oportunidade',
                  style: const TextStyle(fontWeight: FontWeight.w800),
                ),
                subtitle: Text(job?.company ?? 'Empresa'),
                trailing: Container(
                  constraints: const BoxConstraints(maxWidth: 115),
                  padding: const EdgeInsets.symmetric(
                    horizontal: 10,
                    vertical: 7,
                  ),
                  decoration: BoxDecoration(
                    color: const Color(0xFFF1EDFF),
                    borderRadius: BorderRadius.circular(20),
                  ),
                  child: Text(
                    status,
                    textAlign: TextAlign.center,
                    style: const TextStyle(
                      color: Color(0xFF6036D9),
                      fontSize: 12,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
              ),
            ),
          );
        }),
      ],
    );
  }
}

class MatchesTab extends StatelessWidget {
  const MatchesTab({
    required this.user,
    required this.jobs,
    required this.users,
    required this.matches,
    required this.onChat,
    super.key,
  });

  final JobKeepUser user;
  final List<JobKeepJob> jobs;
  final List<JsonMap> users;
  final List<JsonMap> matches;
  final void Function(JobKeepMatch match, String name, String title) onChat;

  @override
  Widget build(BuildContext context) {
    final mine = matches
        .where(
          (item) =>
              item['candidateId'] == user.id || item['companyId'] == user.id,
        )
        .toList();
    return ListView(
      padding: const EdgeInsets.fromLTRB(20, 22, 20, 28),
      children: [
        Text(
          'Matches e conversas',
          style: Theme.of(
            context,
          ).textTheme.headlineSmall?.copyWith(fontWeight: FontWeight.w800),
        ),
        const SizedBox(height: 6),
        Text(
          'As conversas são liberadas depois do interesse mútuo.',
          style: TextStyle(
            color: Theme.of(context).colorScheme.onSurfaceVariant,
          ),
        ),
        const SizedBox(height: 18),
        if (mine.isEmpty)
          const _EmptyCard(
            icon: Icons.chat_bubble_outline,
            title: 'Seus matches aparecerão aqui',
            message:
                'Demonstre interesse e aguarde a resposta da outra pessoa.',
          ),
        ...mine.map((item) {
          final match = JobKeepMatch(item);
          final counterpartId = user.id == match.candidateId
              ? match.companyId
              : match.candidateId;
          final counterpart = users
              .where((entry) => entry['id'] == counterpartId)
              .firstOrNull;
          final other = counterpart == null
              ? 'Conexão JobKeep'
              : JobKeepUser(counterpart).name;
          final job = jobs
              .where((entry) => entry.id == match.jobId)
              .firstOrNull;
          final title = job?.title ?? 'Oportunidade';
          return Padding(
            padding: const EdgeInsets.only(bottom: 12),
            child: Card(
              child: ListTile(
                contentPadding: const EdgeInsets.symmetric(
                  horizontal: 16,
                  vertical: 10,
                ),
                leading: const _IconTile(icon: Icons.favorite_outline),
                title: Text(
                  other,
                  style: const TextStyle(fontWeight: FontWeight.w800),
                ),
                subtitle: Text(title),
                trailing: IconButton.filled(
                  tooltip: 'Abrir chat',
                  onPressed: () => onChat(match, other, title),
                  icon: const Icon(Icons.chat_bubble_outline),
                ),
              ),
            ),
          );
        }),
      ],
    );
  }
}

class ProfileTab extends StatefulWidget {
  const ProfileTab({
    required this.api,
    required this.user,
    required this.onSave,
    this.showOnboarding = false,
    super.key,
  });

  final ApiClient api;
  final JsonMap user;
  final Future<void> Function(JsonMap body) onSave;
  final bool showOnboarding;

  @override
  State<ProfileTab> createState() => _ProfileTabState();
}

class _ProfileTabState extends State<ProfileTab> {
  late final TextEditingController _name;
  late final TextEditingController _title;
  late final TextEditingController _location;
  late final TextEditingController _bio;
  final TextEditingController _skillInput = TextEditingController();
  late final TextEditingController _companyName;
  late final TextEditingController _website;
  late final TextEditingController _industry;
  late final TextEditingController _phone;
  late final TextEditingController _size;
  late final TextEditingController _companyBannerColor;
  late final TextEditingController _companyFontFamily;
  late final TextEditingController _salaryMin;
  late final TextEditingController _salaryMax;
  late final TextEditingController _experience;
  late final TextEditingController _education;
  late final TextEditingController _preferredAreas;
  late String _workMode;
  late String _companyLogoDataUrl;
  late String _profilePhotoDataUrl;
  bool _saving = false;
  bool _analyzingResume = false;
  late bool _showOnboarding;

  bool get _company => widget.user['role'] == 'company';

  @override
  void initState() {
    super.initState();
    _showOnboarding = widget.showOnboarding;
    _name = TextEditingController(text: stringValue(widget.user['name']));
    _title = TextEditingController(text: stringValue(widget.user['title']));
    _location = TextEditingController(
      text: stringValue(widget.user['location']),
    );
    _bio = TextEditingController(text: stringValue(widget.user['bio']));
    _companyName = TextEditingController(
      text: stringValue(widget.user['companyName']),
    );
    _website = TextEditingController(text: stringValue(widget.user['website']));
    _industry = TextEditingController(
      text: stringValue(widget.user['industry']),
    );
    _phone = TextEditingController(text: stringValue(widget.user['phone']));
    _size = TextEditingController(text: stringValue(widget.user['size']));
    _companyBannerColor = TextEditingController(
      text: stringValue(widget.user['companyBannerColor'], '#4f46e5'),
    );
    _companyFontFamily = TextEditingController(
      text: stringValue(
        widget.user['companyFontFamily'],
        'system-ui, sans-serif',
      ),
    );
    _companyLogoDataUrl = stringValue(widget.user['companyLogoUrl']);
    _profilePhotoDataUrl = stringValue(widget.user['profilePhotoUrl']);
    _salaryMin = TextEditingController(
      text: stringValue(widget.user['salaryMin']),
    );
    _salaryMax = TextEditingController(
      text: stringValue(widget.user['salaryMax']),
    );
    _experience = TextEditingController(
      text: stringValue(widget.user['experience']),
    );
    _education = TextEditingController(
      text: stringValue(widget.user['education']),
    );
    _preferredAreas = TextEditingController(
      text: _stringList(widget.user['preferredAreas']).join(', '),
    );
    const modes = {'Remoto', 'Híbrido', 'Presencial', 'Indiferente'};
    final savedMode = stringValue(widget.user['workMode'], 'Indiferente');
    _workMode = modes.contains(savedMode) ? savedMode : 'Indiferente';
  }

  @override
  void didUpdateWidget(covariant ProfileTab oldWidget) {
    super.didUpdateWidget(oldWidget);
    _name.text = stringValue(widget.user['name']);
    _title.text = stringValue(widget.user['title']);
    _location.text = stringValue(widget.user['location']);
    _bio.text = stringValue(widget.user['bio']);
    _companyName.text = stringValue(widget.user['companyName']);
    _website.text = stringValue(widget.user['website']);
    _industry.text = stringValue(widget.user['industry']);
    _phone.text = stringValue(widget.user['phone']);
    _size.text = stringValue(widget.user['size']);
    _companyBannerColor.text = stringValue(
      widget.user['companyBannerColor'],
      '#4f46e5',
    );
    _companyFontFamily.text = stringValue(
      widget.user['companyFontFamily'],
      'system-ui, sans-serif',
    );
    _companyLogoDataUrl = stringValue(widget.user['companyLogoUrl']);
    _profilePhotoDataUrl = stringValue(widget.user['profilePhotoUrl']);
    _salaryMin.text = stringValue(widget.user['salaryMin']);
    _salaryMax.text = stringValue(widget.user['salaryMax']);
    _experience.text = stringValue(widget.user['experience']);
    _education.text = stringValue(widget.user['education']);
    _preferredAreas.text = _stringList(
      widget.user['preferredAreas'],
    ).join(', ');
    const modes = {'Remoto', 'Híbrido', 'Presencial', 'Indiferente'};
    final savedMode = stringValue(widget.user['workMode'], 'Indiferente');
    _workMode = modes.contains(savedMode) ? savedMode : 'Indiferente';
  }

  @override
  void dispose() {
    _name.dispose();
    _title.dispose();
    _location.dispose();
    _bio.dispose();
    _skillInput.dispose();
    _companyName.dispose();
    _website.dispose();
    _industry.dispose();
    _phone.dispose();
    _size.dispose();
    _companyBannerColor.dispose();
    _companyFontFamily.dispose();
    _salaryMin.dispose();
    _salaryMax.dispose();
    _experience.dispose();
    _education.dispose();
    _preferredAreas.dispose();
    super.dispose();
  }

  int? _parseBrlInput(String text) {
    final digits = text.replaceAll(RegExp(r'[^0-9]'), '');
    return digits.isEmpty ? null : int.tryParse(digits);
  }

  Future<void> _save() async {
    final minimum = _parseBrlInput(_salaryMin.text);
    final maximum = _parseBrlInput(_salaryMax.text);
    if (!_company &&
        ((_salaryMin.text.trim().isNotEmpty && minimum == null) ||
            (_salaryMax.text.trim().isNotEmpty && maximum == null) ||
            (minimum == null) != (maximum == null) ||
            (minimum != null && maximum != null && minimum > maximum))) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Informe uma faixa salarial válida.')),
      );
      return;
    }
    if (_company &&
        !RegExp(
          r'^#[0-9a-fA-F]{6}$',
        ).hasMatch(_companyBannerColor.text.trim())) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Informe uma cor válida no formato #RRGGBB.'),
        ),
      );
      return;
    }
    setState(() => _saving = true);
    final body = <String, dynamic>{
      'name': _name.text.trim(),
      'location': _location.text.trim(),
      'bio': _bio.text.trim(),
      if (_company) ...{
        'companyName': _companyName.text.trim(),
        'website': _website.text.trim(),
        'industry': _industry.text.trim(),
        'phone': _phone.text.trim(),
        'size': _size.text.trim(),
        'companyLogoUrl': _companyLogoDataUrl,
        'companyBannerColor': _companyBannerColor.text.trim(),
        'companyFontFamily': _companyFontFamily.text,
      },
      if (!_company) ...{
        'title': _title.text.trim(),
        'experience': _experience.text.trim(),
        'education': _education.text.trim(),
        'salaryMin': minimum,
        'salaryMax': maximum,
        'salary': minimum == null || maximum == null
            ? ''
            : 'R\$ $minimum - $maximum',
        'workMode': _workMode,
        'preferredAreas': _stringList(_preferredAreas.text),
      },
    };
    try {
      await widget.onSave(body);
      if (mounted) {
        setState(() => _showOnboarding = false);
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(const SnackBar(content: Text('Perfil atualizado.')));
      }
    } on ApiException catch (error) {
      if (mounted) {
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(SnackBar(content: Text(error.message)));
      }
    } catch (_) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Não foi possível salvar o perfil.')),
        );
      }
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  Future<void> _pickCompanyLogo() async {
    final selection = await FilePicker.pickFiles(
      type: FileType.image,
      withData: true,
    );
    if (selection == null || selection.files.isEmpty) return;
    final file = selection.files.single;
    final bytes = file.bytes;
    final mime = switch (file.extension?.toLowerCase()) {
      'png' => 'image/png',
      'jpg' || 'jpeg' => 'image/jpeg',
      'webp' => 'image/webp',
      _ => '',
    };
    if (bytes == null || mime.isEmpty || bytes.length > 1024 * 1024) {
      _showMessage('Escolha uma imagem PNG, JPG ou WebP de até 1 MB.');
      return;
    }
    setState(
      () => _companyLogoDataUrl = 'data:$mime;base64,${base64Encode(bytes)}',
    );
  }

  List<String> _strings(dynamic value) => _stringList(value);

  Future<void> _saveCollection(String field, List<dynamic> values) async {
    setState(() => _saving = true);
    try {
      await widget.onSave({field: values});
    } on ApiException catch (error) {
      if (mounted) _showMessage(error.message);
    } catch (_) {
      if (mounted) _showMessage('Não foi possível atualizar esta seção.');
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  void _showMessage(String message) {
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(content: Text(message)));
  }

  Future<void> _clearCollection(String field, String label) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text('Excluir todos: $label?'),
        content: const Text('Essa ação não pode ser desfeita.'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Cancelar'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(context, true),
            child: const Text('Excluir tudo'),
          ),
        ],
      ),
    );
    if (confirmed != true) return;
    final body = <String, dynamic>{field: <dynamic>[]};
    if (field == 'experiences') body['experience'] = '';
    if (field == 'educationItems') body['education'] = '';
    await _saveProfileData(body);
  }

  Future<void> _saveProfileData(JsonMap body) async {
    setState(() => _saving = true);
    try {
      await widget.onSave(body);
    } on ApiException catch (error) {
      if (mounted) _showMessage(error.message);
    } catch (_) {
      if (mounted) _showMessage('Não foi possível atualizar o perfil.');
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  Future<void> _pickProfilePhoto() async {
    final selection = await FilePicker.pickFiles(
      type: FileType.image,
      withData: true,
    );
    if (selection == null || selection.files.isEmpty) return;
    final file = selection.files.single;
    final bytes = file.bytes;
    const mimeTypes = {
      'png': 'image/png',
      'jpg': 'image/jpeg',
      'jpeg': 'image/jpeg',
      'webp': 'image/webp',
    };
    final mimeType = mimeTypes[(file.extension ?? '').toLowerCase()];
    if (bytes == null || mimeType == null || bytes.length > 1024 * 1024) {
      _showMessage('Escolha uma foto PNG, JPG ou WebP de até 1 MB.');
      return;
    }
    final dataUrl = 'data:$mimeType;base64,${base64Encode(bytes)}';
    setState(() => _profilePhotoDataUrl = dataUrl);
    await _saveProfileData({'profilePhotoUrl': dataUrl});
  }

  Future<void> _removeProfilePhoto() async {
    setState(() => _profilePhotoDataUrl = '');
    await _saveProfileData({'profilePhotoUrl': null});
  }

  Future<void> _clearResumeFile() async {
    try {
      await widget.onSave({'resume': null});
      if (mounted) _showMessage('Arquivo de currículo removido.');
    } on ApiException catch (error) {
      if (mounted) _showMessage(error.message);
    }
  }

  Future<void> _pickAndAnalyzeResume() async {
    if (_analyzingResume) return;
    final selection = await FilePicker.pickFiles(
      // Some Android document providers (including emulator shared folders)
      // report imported PDFs with a generic MIME type. Let the user browse
      // them; the filename and API still validate that the selected file is PDF.
      type: FileType.any,
      withData: true,
    );
    if (selection == null || selection.files.isEmpty) return;
    final file = selection.files.single;
    final bytes = file.bytes;
    if (bytes == null || !file.name.toLowerCase().endsWith('.pdf')) {
      _showMessage('Selecione um arquivo PDF válido.');
      return;
    }
    if (bytes.length > 1500000) {
      _showMessage('O currículo deve ter no máximo 1,5 MB.');
      return;
    }
    setState(() => _analyzingResume = true);
    try {
      final dataUrl = 'data:application/pdf;base64,${base64Encode(bytes)}';
      final draft = await widget.api.post('/me/resume/analyze', {
        'filename': file.name,
        'dataUrl': dataUrl,
      });
      final skills = _strings(draft['skills']);
      final experiences = mapList(draft['experiences']);
      final education = mapList(draft['educationItems']);
      final projects = mapList(draft['projects']);
      final certifications = _strings(draft['certifications']);
      final title = stringValue(draft['title']);
      final location = stringValue(draft['location']);
      final bio = stringValue(draft['bio']);
      if (title.isEmpty &&
          location.isEmpty &&
          bio.isEmpty &&
          skills.isEmpty &&
          experiences.isEmpty &&
          education.isEmpty &&
          projects.isEmpty &&
          certifications.isEmpty) {
        throw const ApiException(
          'Não encontrei informações no currículo. Os dados atuais foram mantidos.',
        );
      }
      final replacing = widget.user['resume'] is Map;
      final existingSkills = _strings(widget.user['skills']);
      final existingExperiences = mapList(widget.user['experiences']);
      final existingEducation = mapList(widget.user['educationItems']);
      final existingProjects = mapList(widget.user['projects']);
      final existingCertifications = _strings(widget.user['certifications']);
      final body = <String, dynamic>{
        'title': replacing
            ? title
            : (title.isEmpty ? _title.text.trim() : title),
        'location': replacing
            ? location
            : (location.isEmpty ? _location.text.trim() : location),
        'bio': replacing ? bio : (bio.isEmpty ? _bio.text.trim() : bio),
        'skills': replacing ? skills : {...existingSkills, ...skills}.toList(),
        'experiences': replacing
            ? experiences
            : [...existingExperiences, ...experiences],
        'educationItems': replacing
            ? education
            : [...existingEducation, ...education],
        'projects': replacing ? projects : [...existingProjects, ...projects],
        'certifications': replacing
            ? certifications
            : {...existingCertifications, ...certifications}.toList(),
        if (replacing) ...{'experience': '', 'education': ''},
        'resume': {
          'name': file.name,
          'mimeType': 'application/pdf',
          'size': bytes.length,
          'dataUrl': dataUrl,
        },
      };
      await widget.onSave(body);
      if (mounted) {
        _showMessage(
          replacing
              ? 'Currículo substituído e perfil atualizado.'
              : 'Currículo analisado e perfil preenchido.',
        );
      }
    } on ApiException catch (error) {
      if (mounted) _showMessage(error.message);
    } catch (_) {
      if (mounted) {
        _showMessage(
          'Não foi possível analisar o currículo. Os dados atuais foram mantidos.',
        );
      }
    } finally {
      if (mounted) setState(() => _analyzingResume = false);
    }
  }

  Future<JsonMap?> _editRecord(String field, {JsonMap? initial}) async {
    final fields = switch (field) {
      'experiences' => <String, String>{
        'role': 'Cargo',
        'company': 'Empresa',
        'location': 'Localização',
        'startDate': 'Início (YYYY-MM)',
        'endDate': 'Término (YYYY-MM ou Atual)',
        'description': 'Descrição',
      },
      'educationItems' => <String, String>{
        'course': 'Curso ou formação',
        'institution': 'Instituição',
        'level': 'Nível',
        'startDate': 'Início (YYYY-MM)',
        'endDate': 'Conclusão (YYYY-MM)',
      },
      _ => <String, String>{
        'title': 'Nome do projeto',
        'description': 'Descrição',
        'technologies': 'Tecnologias (separadas por vírgula)',
        'url': 'Link',
      },
    };
    final controllers = <String, TextEditingController>{
      for (final key in fields.keys)
        key: TextEditingController(
          text: key == 'technologies'
              ? _strings(initial?[key]).join(', ')
              : stringValue(initial?[key]),
        ),
    };
    final result = await showDialog<JsonMap>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(initial == null ? 'Adicionar item' : 'Editar item'),
        content: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              for (final entry in fields.entries)
                Padding(
                  padding: const EdgeInsets.only(bottom: 12),
                  child: TextField(
                    controller: controllers[entry.key],
                    maxLines: entry.key == 'description' ? 3 : 1,
                    decoration: InputDecoration(labelText: entry.value),
                  ),
                ),
            ],
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Cancelar'),
          ),
          FilledButton(
            onPressed: () {
              if (controllers.containsKey('startDate')) {
                final startDate = controllers['startDate']!.text.trim();
                final parsedStart = RegExp(
                  r'^(\d{4})-(\d{2})$',
                ).firstMatch(startDate);
                if (startDate.isNotEmpty) {
                  final year = int.tryParse(parsedStart?.group(1) ?? '');
                  final month = int.tryParse(parsedStart?.group(2) ?? '');
                  final now = DateTime.now();
                  if (year == null ||
                      month == null ||
                      month < 1 ||
                      month > 12 ||
                      year > now.year ||
                      (year == now.year && month > now.month)) {
                    ScaffoldMessenger.of(context).showSnackBar(
                      const SnackBar(
                        content: Text(
                          'A data de inÃ­cio deve ser um mÃªs jÃ¡ iniciado.',
                        ),
                      ),
                    );
                    return;
                  }
                }
              }
              final value = <String, dynamic>{
                for (final entry in controllers.entries)
                  entry.key: entry.key == 'technologies'
                      ? _stringList(entry.value.text)
                      : entry.value.text.trim(),
                'id': stringValue(
                  initial?['id'],
                  DateTime.now().microsecondsSinceEpoch.toString(),
                ),
              };
              Navigator.pop(context, value);
            },
            child: const Text('Salvar'),
          ),
        ],
      ),
    );
    for (final controller in controllers.values) {
      controller.dispose();
    }
    return result;
  }

  Future<void> _editCollectionItem(String field, {int? index}) async {
    final values = field == 'experiences'
        ? mapList(widget.user['experiences'])
        : field == 'educationItems'
        ? mapList(widget.user['educationItems'])
        : mapList(widget.user['projects']);
    final edited = await _editRecord(
      field,
      initial: index == null ? null : values[index],
    );
    if (edited == null) return;
    if (index == null) {
      values.add(edited);
    } else {
      values[index] = edited;
    }
    await _saveCollection(field, values);
  }

  Future<void> _editCertification({int? index}) async {
    final controller = TextEditingController(
      text: index == null ? '' : _strings(widget.user['certifications'])[index],
    );
    final result = await showDialog<String>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(
          index == null ? 'Adicionar certificação' : 'Editar certificação',
        ),
        content: TextField(
          controller: controller,
          autofocus: true,
          decoration: const InputDecoration(labelText: 'Curso ou certificação'),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Cancelar'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(context, controller.text.trim()),
            child: const Text('Salvar'),
          ),
        ],
      ),
    );
    controller.dispose();
    if (result == null || result.isEmpty) return;
    final values = _strings(widget.user['certifications']);
    if (index == null) {
      values.add(result);
    } else {
      values[index] = result;
    }
    await _saveCollection('certifications', values.toSet().toList());
  }

  Future<void> _addSkill() async {
    final value = _skillInput.text.trim();
    if (value.isEmpty) return;
    final values = _strings(widget.user['skills']);
    if (values.any((item) => item.toLowerCase() == value.toLowerCase())) {
      _showMessage('Essa habilidade já está no perfil.');
      return;
    }
    values.add(value);
    await _saveCollection('skills', values);
    _skillInput.clear();
  }

  Widget _careerSection({
    required String title,
    required String field,
    required List<Widget> children,
    required VoidCallback onAdd,
  }) {
    final count = field == 'skills' || field == 'certifications'
        ? _strings(widget.user[field]).length
        : mapList(widget.user[field]).length;
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Expanded(
                  child: Text(
                    title,
                    style: const TextStyle(
                      fontSize: 17,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
                if (count > 0)
                  IconButton(
                    tooltip: 'Excluir tudo',
                    onPressed: _saving
                        ? null
                        : () => _clearCollection(field, title.toLowerCase()),
                    icon: const Icon(Icons.delete_sweep_outlined),
                  ),
                IconButton(
                  tooltip: 'Adicionar',
                  onPressed: _saving ? null : onAdd,
                  icon: const Icon(Icons.add_circle_outline),
                ),
              ],
            ),
            if (children.isEmpty)
              Text(
                'Adicione $title em seu perfil.',
                style: TextStyle(
                  color: Theme.of(context).colorScheme.onSurfaceVariant,
                ),
              )
            else
              ...children,
          ],
        ),
      ),
    );
  }

  Widget _recordTile({
    required String title,
    required String subtitle,
    required VoidCallback onEdit,
    required VoidCallback onDelete,
  }) => ListTile(
    contentPadding: EdgeInsets.zero,
    title: Text(title),
    subtitle: subtitle.isEmpty ? null : Text(subtitle),
    trailing: Wrap(
      children: [
        IconButton(
          onPressed: onEdit,
          icon: const Icon(Icons.edit_outlined),
          tooltip: 'Editar',
        ),
        IconButton(
          onPressed: onDelete,
          icon: const Icon(Icons.delete_outline),
          tooltip: 'Excluir',
        ),
      ],
    ),
  );

  Widget _profileCompletionCard() {
    final completion = profileCompletion(widget.user);
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                const Text('Perfil profissional'),
                Text(
                  '$completion%',
                  style: const TextStyle(
                    fontWeight: FontWeight.w800,
                    color: Color(0xFF6036D9),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 9),
            ClipRRect(
              borderRadius: BorderRadius.circular(8),
              child: LinearProgressIndicator(
                value: completion / 100,
                minHeight: 8,
                backgroundColor: const Color(0xFFE9E8F1),
                color: const Color(0xFF6036D9),
              ),
            ),
            const SizedBox(height: 8),
            Text(
              'Complete suas informações para melhorar a compatibilidade com as vagas.',
            ),
          ],
        ),
      ),
    );
  }

  Widget _companyProfileCompletionCard() {
    final missing = missingCompanyProfileFields(widget.user);
    final completion = companyProfileCompletion(widget.user);
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                const Text('Perfil empresarial'),
                Text(
                  '$completion%',
                  style: const TextStyle(
                    fontWeight: FontWeight.w800,
                    color: Color(0xFF6036D9),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 9),
            ClipRRect(
              borderRadius: BorderRadius.circular(8),
              child: LinearProgressIndicator(
                value: completion / 100,
                minHeight: 8,
                backgroundColor: const Color(0xFFE9E8F1),
                color: const Color(0xFF6036D9),
              ),
            ),
            const SizedBox(height: 8),
            Text(
              missing.isEmpty
                  ? 'Perfil completo! Todos os dados principais da empresa est\u00e3o preenchidos.'
                  : 'Falta preencher: ${missing.join(', ')}.',
              style: TextStyle(
                color: Theme.of(context).colorScheme.onSurfaceVariant,
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _resumeCard() {
    final resume = widget.user['resume'];
    final hasResume = resume is Map;
    final filename = hasResume
        ? stringValue(resume['name'], 'Currículo PDF')
        : '';
    return Card(
      color: const Color(0xFFF6F7FF),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const CircleAvatar(
                  backgroundColor: Color(0xFFE9E9FF),
                  foregroundColor: Color(0xFF6036D9),
                  child: Icon(Icons.description_outlined),
                ),
                const SizedBox(width: 12),
                const Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'COMECE POR AQUI',
                        style: TextStyle(
                          fontSize: 11,
                          letterSpacing: 1,
                          fontWeight: FontWeight.w800,
                          color: Color(0xFF6036D9),
                        ),
                      ),
                      SizedBox(height: 4),
                      Text(
                        'Complete seu perfil com seu currículo',
                        style: TextStyle(
                          fontSize: 17,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                      SizedBox(height: 6),
                      Text(
                        'Envie seu PDF e a IA do JobKeep extrai as informações para preencher seu perfil. Depois, revise e edite os dados.',
                      ),
                    ],
                  ),
                ),
              ],
            ),
            if (hasResume) ...[
              const SizedBox(height: 12),
              ListTile(
                contentPadding: EdgeInsets.zero,
                leading: const Icon(
                  Icons.picture_as_pdf_outlined,
                  color: Color(0xFF6036D9),
                ),
                title: Text(
                  filename,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
                subtitle: const Text('Currículo enviado'),
              ),
            ],
            const SizedBox(height: 12),
            SizedBox(
              width: double.infinity,
              child: FilledButton.icon(
                onPressed: _analyzingResume ? null : _pickAndAnalyzeResume,
                icon: _analyzingResume
                    ? const SizedBox(
                        width: 18,
                        height: 18,
                        child: CircularProgressIndicator(strokeWidth: 2),
                      )
                    : const Icon(Icons.upload_file_outlined),
                label: Text(
                  _analyzingResume
                      ? 'Analisando currículo...'
                      : hasResume
                      ? 'Enviar outro currículo PDF'
                      : 'Enviar currículo PDF',
                ),
              ),
            ),
            if (hasResume)
              Align(
                alignment: Alignment.centerRight,
                child: TextButton.icon(
                  onPressed: _saving || _analyzingResume
                      ? null
                      : _clearResumeFile,
                  icon: const Icon(Icons.delete_outline),
                  label: const Text('Remover PDF'),
                ),
              ),
            Text(
              'PDF de até 1,5 MB. As informações preenchidas continuam editáveis.',
              style: TextStyle(
                fontSize: 12,
                color: Theme.of(context).colorScheme.onSurfaceVariant,
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _skillsSection() {
    final skills = _strings(widget.user['skills']);
    return _careerSection(
      title: 'Habilidades',
      field: 'skills',
      onAdd: _addSkill,
      children: [
        if (skills.isNotEmpty)
          Wrap(
            spacing: 6,
            runSpacing: 4,
            children: [
              for (final skill in skills)
                InputChip(
                  label: Text(skill),
                  onDeleted: _saving
                      ? null
                      : () => _saveCollection(
                          'skills',
                          skills.where((item) => item != skill).toList(),
                        ),
                ),
            ],
          ),
        Row(
          children: [
            Expanded(
              child: TextField(
                controller: _skillInput,
                decoration: const InputDecoration(
                  hintText: 'Adicionar habilidade',
                ),
                onSubmitted: (_) => _addSkill(),
              ),
            ),
            IconButton(
              onPressed: _saving ? null : _addSkill,
              icon: const Icon(Icons.add),
              tooltip: 'Adicionar habilidade',
            ),
          ],
        ),
      ],
    );
  }

  Widget _experiencesSection() {
    final values = mapList(widget.user['experiences']);
    return _careerSection(
      title: 'Experiência profissional',
      field: 'experiences',
      onAdd: () => _editCollectionItem('experiences'),
      children: [
        for (var i = 0; i < values.length; i++)
          _recordTile(
            title: [
              stringValue(values[i]['role']),
              stringValue(values[i]['company']),
            ].where((s) => s.isNotEmpty).join(' · '),
            subtitle: [
              stringValue(values[i]['startDate']),
              stringValue(values[i]['endDate']),
              stringValue(values[i]['description']),
            ].where((s) => s.isNotEmpty).join(' · '),
            onEdit: () => _editCollectionItem('experiences', index: i),
            onDelete: () =>
                _saveCollection('experiences', [...values]..removeAt(i)),
          ),
      ],
    );
  }

  Widget _educationSection() {
    final values = mapList(widget.user['educationItems']);
    return _careerSection(
      title: 'Formação acadêmica',
      field: 'educationItems',
      onAdd: () => _editCollectionItem('educationItems'),
      children: [
        for (var i = 0; i < values.length; i++)
          _recordTile(
            title: [
              stringValue(values[i]['course']),
              stringValue(values[i]['institution']),
            ].where((s) => s.isNotEmpty).join(' · '),
            subtitle: [
              stringValue(values[i]['level']),
              stringValue(values[i]['startDate']),
              stringValue(values[i]['endDate']),
            ].where((s) => s.isNotEmpty).join(' · '),
            onEdit: () => _editCollectionItem('educationItems', index: i),
            onDelete: () =>
                _saveCollection('educationItems', [...values]..removeAt(i)),
          ),
      ],
    );
  }

  Widget _projectsSection() {
    final values = mapList(widget.user['projects']);
    return _careerSection(
      title: 'Projetos',
      field: 'projects',
      onAdd: () => _editCollectionItem('projects'),
      children: [
        for (var i = 0; i < values.length; i++)
          _recordTile(
            title: stringValue(values[i]['title'], 'Projeto'),
            subtitle: [
              stringValue(values[i]['description']),
              _strings(values[i]['technologies']).join(', '),
              stringValue(values[i]['url']),
            ].where((s) => s.isNotEmpty).join(' · '),
            onEdit: () => _editCollectionItem('projects', index: i),
            onDelete: () =>
                _saveCollection('projects', [...values]..removeAt(i)),
          ),
      ],
    );
  }

  Widget _certificationsSection() {
    final values = _strings(widget.user['certifications']);
    return _careerSection(
      title: 'Cursos e certificações',
      field: 'certifications',
      onAdd: () => _editCertification(),
      children: [
        for (var i = 0; i < values.length; i++)
          _recordTile(
            title: values[i],
            subtitle: '',
            onEdit: () => _editCertification(index: i),
            onDelete: () =>
                _saveCollection('certifications', [...values]..removeAt(i)),
          ),
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    final user = JobKeepUser(widget.user);
    return ListView(
      padding: const EdgeInsets.fromLTRB(20, 22, 20, 30),
      children: [
        Text(
          'Seu perfil',
          style: Theme.of(
            context,
          ).textTheme.headlineSmall?.copyWith(fontWeight: FontWeight.w800),
        ),
        const SizedBox(height: 6),
        Text(
          'Mantenha suas informações atualizadas.',
          style: TextStyle(
            color: Theme.of(context).colorScheme.onSurfaceVariant,
          ),
        ),
        const SizedBox(height: 18),
        if (_showOnboarding)
          Card(
            color: const Color(0xFFF1EDFF),
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    _company
                        ? 'Conta criada! Apresente sua empresa.'
                        : 'Conta criada! Complete seu perfil.',
                    style: const TextStyle(
                      fontSize: 17,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                  const SizedBox(height: 6),
                  Text(
                    _company
                        ? 'Inclua as informações da empresa e personalize suas vagas para atrair talentos.'
                        : 'Um perfil completo ajuda a destacar suas habilidades e receber oportunidades mais alinhadas.',
                  ),
                ],
              ),
            ),
          ),
        if (_showOnboarding) const SizedBox(height: 12),
        if (_company) ...[
          _companyProfileCompletionCard(),
          const SizedBox(height: 12),
        ] else ...[
          _resumeCard(),
          const SizedBox(height: 12),
          _profileCompletionCard(),
          const SizedBox(height: 12),
        ],
        Card(
          child: Padding(
            padding: const EdgeInsets.all(18),
            child: Column(
              children: [
                CircleAvatar(
                  radius: 34,
                  backgroundColor: const Color(0xFFE9E9FF),
                  backgroundImage:
                      (_company ? _companyLogoDataUrl : _profilePhotoDataUrl)
                          .startsWith('data:image/')
                      ? MemoryImage(
                          base64Decode(
                            (_company
                                    ? _companyLogoDataUrl
                                    : _profilePhotoDataUrl)
                                .split(',')
                                .last,
                          ),
                        )
                      : null,
                  child:
                      (_company ? _companyLogoDataUrl : _profilePhotoDataUrl)
                          .isEmpty
                      ? Text(
                          user.name.characters.first.toUpperCase(),
                          style: const TextStyle(
                            fontSize: 24,
                            color: Color(0xFF6036D9),
                            fontWeight: FontWeight.w700,
                          ),
                        )
                      : null,
                ),
                if (!_company) ...[
                  const SizedBox(height: 4),
                  Wrap(
                    alignment: WrapAlignment.center,
                    spacing: 6,
                    children: [
                      TextButton.icon(
                        onPressed: _saving ? null : _pickProfilePhoto,
                        icon: const Icon(Icons.add_a_photo_outlined, size: 17),
                        label: Text(
                          _profilePhotoDataUrl.isEmpty
                              ? 'Adicionar foto'
                              : 'Trocar foto',
                        ),
                      ),
                      if (_profilePhotoDataUrl.isNotEmpty)
                        TextButton.icon(
                          onPressed: _saving ? null : _removeProfilePhoto,
                          icon: const Icon(Icons.delete_outline, size: 17),
                          label: const Text('Remover'),
                        ),
                    ],
                  ),
                  const Text(
                    'PNG, JPG ou WebP · até 1 MB',
                    style: TextStyle(fontSize: 12, color: Color(0xFF65738A)),
                  ),
                ],
                const SizedBox(height: 10),
                Text(
                  user.name,
                  style: const TextStyle(
                    fontSize: 18,
                    fontWeight: FontWeight.w800,
                  ),
                ),
                Text(
                  user.email,
                  style: const TextStyle(color: Color(0xFF65738A)),
                ),
              ],
            ),
          ),
        ),
        const SizedBox(height: 14),
        _ProfileField(controller: _name, label: 'Nome'),
        const SizedBox(height: 12),
        if (_company) ...[
          _ProfileField(controller: _companyName, label: 'Nome da empresa'),
          const SizedBox(height: 12),
          _ProfileField(controller: _industry, label: 'Área de atuação'),
          const SizedBox(height: 12),
          _ProfileField(controller: _website, label: 'Site'),
          const SizedBox(height: 12),
          _ProfileField(controller: _phone, label: 'Telefone'),
          const SizedBox(height: 12),
          _ProfileField(controller: _size, label: 'Tamanho da empresa'),
          const SizedBox(height: 12),
          Card(
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text(
                    'Identidade visual compartilhada',
                    style: TextStyle(fontWeight: FontWeight.w800),
                  ),
                  const SizedBox(height: 10),
                  Row(
                    children: [
                      CircleAvatar(
                        radius: 28,
                        backgroundColor: const Color(0xFFF1EDFF),
                        backgroundImage:
                            _companyLogoDataUrl.startsWith('data:image/')
                            ? MemoryImage(
                                base64Decode(
                                  _companyLogoDataUrl.split(',').last,
                                ),
                              )
                            : null,
                        child: _companyLogoDataUrl.isEmpty
                            ? Text(
                                _companyName.text.isEmpty
                                    ? 'E'
                                    : _companyName.text.characters.first
                                          .toUpperCase(),
                              )
                            : null,
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            OutlinedButton.icon(
                              onPressed: _pickCompanyLogo,
                              icon: const Icon(Icons.upload_outlined),
                              label: Text(
                                _companyLogoDataUrl.isEmpty
                                    ? 'Enviar logo'
                                    : 'Trocar logo',
                              ),
                            ),
                            const Text(
                              'PNG, JPG ou WebP · até 1 MB',
                              style: TextStyle(fontSize: 12),
                            ),
                          ],
                        ),
                      ),
                      if (_companyLogoDataUrl.isNotEmpty)
                        IconButton(
                          tooltip: 'Remover logo',
                          onPressed: () =>
                              setState(() => _companyLogoDataUrl = ''),
                          icon: const Icon(Icons.delete_outline),
                        ),
                    ],
                  ),
                  const SizedBox(height: 10),
                  _ProfileField(
                    controller: _companyBannerColor,
                    label: 'Cor padrão do banner (#RRGGBB)',
                  ),
                  const SizedBox(height: 10),
                  DropdownButtonFormField<String>(
                    initialValue:
                        _companyFontOptions.contains(_companyFontFamily.text)
                        ? _companyFontFamily.text
                        : _companyFontOptions.last,
                    decoration: const InputDecoration(
                      labelText: 'Fonte da empresa',
                    ),
                    items: _companyFontOptions
                        .map(
                          (font) => DropdownMenuItem(
                            value: font,
                            child: Text(font, overflow: TextOverflow.ellipsis),
                          ),
                        )
                        .toList(),
                    onChanged: (value) {
                      if (value != null) {
                        setState(() => _companyFontFamily.text = value);
                      }
                    },
                  ),
                  const SizedBox(height: 6),
                  Text(
                    'Essas definições são usadas nas vagas web e mobile.',
                    style: TextStyle(
                      color: Theme.of(context).colorScheme.onSurfaceVariant,
                      fontSize: 12,
                    ),
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 12),
        ] else ...[
          _ProfileField(controller: _title, label: 'Cargo profissional'),
          const SizedBox(height: 12),
          Row(
            children: [
              Expanded(
                child: TextField(
                  controller: _salaryMin,
                  keyboardType: TextInputType.number,
                  decoration: const InputDecoration(
                    labelText: 'Pretensão mínima (R\$)',
                  ),
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: TextField(
                  controller: _salaryMax,
                  keyboardType: TextInputType.number,
                  decoration: const InputDecoration(
                    labelText: 'Pretensão máxima (R\$)',
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          DropdownButtonFormField<String>(
            initialValue: _workMode,
            decoration: const InputDecoration(
              labelText: 'Modalidade preferida',
            ),
            items: const ['Indiferente', 'Remoto', 'Híbrido', 'Presencial']
                .map((mode) => DropdownMenuItem(value: mode, child: Text(mode)))
                .toList(),
            onChanged: (value) {
              if (value != null) setState(() => _workMode = value);
            },
          ),
          const SizedBox(height: 12),
          _ProfileField(
            controller: _preferredAreas,
            label: 'Áreas de interesse (separe por vírgula)',
          ),
          const SizedBox(height: 12),
          _skillsSection(),
          const SizedBox(height: 12),
          _experiencesSection(),
          const SizedBox(height: 12),
          _educationSection(),
          const SizedBox(height: 12),
          _projectsSection(),
          const SizedBox(height: 12),
          _certificationsSection(),
          const SizedBox(height: 12),
          _ProfileField(
            controller: _experience,
            label: 'Experiência (ex.: 3 anos)',
          ),
          const SizedBox(height: 12),
          _ProfileField(controller: _education, label: 'Formação resumida'),
          const SizedBox(height: 12),
        ],
        _ProfileField(controller: _location, label: 'Localização'),
        const SizedBox(height: 12),
        _ProfileField(controller: _bio, label: 'Sobre', maxLines: 4),
        const SizedBox(height: 18),
        FilledButton.icon(
          onPressed: _saving ? null : _save,
          icon: _saving
              ? const SizedBox(
                  width: 18,
                  height: 18,
                  child: CircularProgressIndicator(strokeWidth: 2),
                )
              : const Icon(Icons.save_outlined),
          label: const Text('Salvar perfil'),
        ),
      ],
    );
  }
}

class _ProfileField extends StatelessWidget {
  const _ProfileField({
    required this.controller,
    required this.label,
    this.maxLines = 1,
  });

  final TextEditingController controller;
  final String label;
  final int maxLines;

  @override
  Widget build(BuildContext context) => TextField(
    controller: controller,
    maxLines: maxLines,
    decoration: InputDecoration(
      labelText: label,
      alignLabelWithHint: maxLines > 1,
    ),
  );
}

class JobEditorDialog extends StatefulWidget {
  const JobEditorDialog({
    this.job,
    this.defaultBannerColor = '#4f46e5',
    super.key,
  });

  final JobKeepJob? job;
  final String defaultBannerColor;

  @override
  State<JobEditorDialog> createState() => _JobEditorDialogState();
}

class _JobEditorDialogState extends State<JobEditorDialog> {
  final _form = GlobalKey<FormState>();
  late final Map<String, TextEditingController> _fields;
  late String _mode;
  late String _level;
  late bool _salaryConfidential;

  @override
  void initState() {
    super.initState();
    final data = widget.job?.data ?? const <String, dynamic>{};
    _fields = {
      for (final key in [
        'title',
        'area',
        'location',
        'salaryMin',
        'salaryMax',
        'education',
        'experienceYears',
        'description',
        'requirements',
        'logoUrl',
        'bannerUrl',
        'bannerColor',
      ])
        key: TextEditingController(
          text: key == 'bannerColor'
              ? stringValue(data[key], widget.defaultBannerColor)
              : stringValue(data[key]),
        ),
    };
    _mode = stringValue(data['mode'], 'Remoto');
    _level = stringValue(data['level'], 'Júnior');
    _salaryConfidential = data['salaryConfidential'] == true;
  }

  @override
  void dispose() {
    for (final controller in _fields.values) {
      controller.dispose();
    }
    super.dispose();
  }

  int? _parseBrlInput(String text) {
    final digits = text.replaceAll(RegExp(r'[^0-9]'), '');
    return digits.isEmpty ? null : int.tryParse(digits);
  }

  void _save() {
    if (!_form.currentState!.validate()) return;
    final min = _parseBrlInput(_fields['salaryMin']!.text);
    final max = _parseBrlInput(_fields['salaryMax']!.text);
    if ((min == null) != (max == null) ||
        (min != null && max != null && min > max)) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Informe uma faixa salarial válida.')),
      );
      return;
    }
    Navigator.pop(context, <String, dynamic>{
      for (final entry in _fields.entries)
        if (!['salaryMin', 'salaryMax', 'experienceYears'].contains(entry.key))
          entry.key:
              entry.key == 'bannerColor' && entry.value.text.trim().isEmpty
              ? widget.defaultBannerColor
              : entry.value.text.trim(),
      'salaryMin': min,
      'salaryMax': max,
      'salary': min == null || max == null ? '' : 'R\$ $min - $max',
      'salaryConfidential': _salaryConfidential,
      'mode': _mode,
      'level': _level,
      'experienceYears': int.tryParse(_fields['experienceYears']!.text),
    });
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: Text(widget.job == null ? 'Nova vaga' : 'Editar vaga'),
      content: SizedBox(
        width: 440,
        child: Form(
          key: _form,
          child: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                _jobField('title', 'Cargo'),
                _jobField('area', 'Área profissional'),
                _jobField('location', 'Localização'),
                DropdownButtonFormField<String>(
                  initialValue: _mode,
                  decoration: const InputDecoration(labelText: 'Modalidade'),
                  items: const ['Remoto', 'Híbrido', 'Presencial']
                      .map(
                        (value) =>
                            DropdownMenuItem(value: value, child: Text(value)),
                      )
                      .toList(),
                  onChanged: (value) {
                    if (value != null) setState(() => _mode = value);
                  },
                ),
                const SizedBox(height: 10),
                DropdownButtonFormField<String>(
                  initialValue: _level,
                  decoration: const InputDecoration(labelText: 'Nível'),
                  items:
                      const [
                            'Estágio',
                            'Júnior',
                            'Pleno',
                            'Sênior',
                            'Especialista',
                          ]
                          .map(
                            (value) => DropdownMenuItem(
                              value: value,
                              child: Text(value),
                            ),
                          )
                          .toList(),
                  onChanged: (value) {
                    if (value != null) setState(() => _level = value);
                  },
                ),
                const SizedBox(height: 10),
                Row(
                  children: [
                    Expanded(
                      child: _jobField(
                        'salaryMin',
                        'Salário mínimo',
                        numeric: true,
                        required: false,
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: _jobField(
                        'salaryMax',
                        'Salário máximo',
                        numeric: true,
                        required: false,
                      ),
                    ),
                  ],
                ),
                _jobField('education', 'Formação exigida', required: false),
                CheckboxListTile(
                  contentPadding: EdgeInsets.zero,
                  value: _salaryConfidential,
                  onChanged: (value) =>
                      setState(() => _salaryConfidential = value ?? false),
                  title: const Text('Manter faixa salarial confidencial'),
                  controlAffinity: ListTileControlAffinity.leading,
                ),
                _jobField(
                  'experienceYears',
                  'Experiência mínima em anos',
                  numeric: true,
                  required: false,
                ),
                _jobField('description', 'Descrição', maxLines: 3),
                _jobField(
                  'requirements',
                  'Requisitos (separados por vírgula)',
                  maxLines: 3,
                ),
                const SizedBox(height: 14),
                Align(
                  alignment: Alignment.centerLeft,
                  child: Text(
                    'Personalize a aparência da vaga',
                    style: TextStyle(
                      fontWeight: FontWeight.w700,
                      color: Theme.of(context).colorScheme.primary,
                    ),
                  ),
                ),
                _jobField(
                  'logoUrl',
                  'Link público da logo (opcional)',
                  required: false,
                ),
                _jobField(
                  'bannerUrl',
                  'Link público do banner (opcional)',
                  required: false,
                ),
                _jobField(
                  'bannerColor',
                  'Cor do banner (#RRGGBB)',
                  required: false,
                ),
                const Padding(
                  padding: EdgeInsets.only(top: 8),
                  child: Text(
                    'Use links públicos de imagem. A logo e a capa aparecem para os candidatos.',
                    style: TextStyle(fontSize: 12, color: Color(0xFF65738A)),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context),
          child: const Text('Cancelar'),
        ),
        FilledButton(onPressed: _save, child: const Text('Salvar vaga')),
      ],
    );
  }

  Widget _jobField(
    String key,
    String label, {
    bool numeric = false,
    bool required = true,
    int maxLines = 1,
  }) {
    return Padding(
      padding: const EdgeInsets.only(top: 10),
      child: TextFormField(
        controller: _fields[key],
        keyboardType: numeric ? TextInputType.number : TextInputType.text,
        maxLines: maxLines,
        validator: (value) =>
            required && (value == null || value.trim().isEmpty)
            ? 'Preencha este campo.'
            : null,
        decoration: InputDecoration(
          labelText: label,
          alignLabelWithHint: maxLines > 1,
        ),
      ),
    );
  }
}

class _Meta extends StatelessWidget {
  const _Meta({required this.icon, required this.text});

  final IconData icon;
  final String text;

  @override
  Widget build(BuildContext context) => Row(
    mainAxisSize: MainAxisSize.min,
    children: [
      Icon(icon, size: 16, color: const Color(0xFF8290A5)),
      const SizedBox(width: 4),
      Text(
        text,
        style: const TextStyle(color: Color(0xFF65738A), fontSize: 12),
      ),
    ],
  );
}

class _CompanyLogo extends StatefulWidget {
  const _CompanyLogo({
    required this.name,
    required this.imageUrl,
    this.size = 42,
  });

  final String name;
  final String imageUrl;
  final double size;

  @override
  State<_CompanyLogo> createState() => _CompanyLogoState();
}

class _CompanyLogoState extends State<_CompanyLogo> {
  ImageProvider<Object>? _imageProvider;

  @override
  void initState() {
    super.initState();
    _imageProvider = _createImageProvider(widget.imageUrl);
  }

  @override
  void didUpdateWidget(covariant _CompanyLogo oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.imageUrl != widget.imageUrl) {
      _imageProvider = _createImageProvider(widget.imageUrl);
    }
  }

  ImageProvider<Object>? _createImageProvider(String source) {
    if (source.startsWith('data:image/')) {
      final separator = source.indexOf(',');
      if (separator < 0) return null;
      try {
        return MemoryImage(base64Decode(source.substring(separator + 1)));
      } on FormatException {
        return null;
      }
    }
    return source.isEmpty ? null : NetworkImage(source);
  }

  @override
  Widget build(BuildContext context) {
    Widget fallback() => Container(
      color: const Color(0xFFF1EDFF),
      alignment: Alignment.center,
      child: Text(
        widget.name.isEmpty ? 'E' : widget.name.characters.first.toUpperCase(),
        style: const TextStyle(
          color: Color(0xFF6036D9),
          fontWeight: FontWeight.w800,
        ),
      ),
    );

    final provider = _imageProvider;
    final image = provider == null
        ? fallback()
        : Image(
            image: provider,
            fit: BoxFit.cover,
            errorBuilder: (_, _, _) => fallback(),
          );

    return ClipRRect(
      borderRadius: BorderRadius.circular(12),
      child: SizedBox(width: widget.size, height: widget.size, child: image),
    );
  }
}

class _IconTile extends StatelessWidget {
  const _IconTile({required this.icon});

  final IconData icon;

  @override
  Widget build(BuildContext context) => Container(
    width: 42,
    height: 42,
    decoration: BoxDecoration(
      color: const Color(0xFFF1EDFF),
      borderRadius: BorderRadius.circular(14),
    ),
    child: Icon(icon, color: const Color(0xFF6036D9)),
  );
}

class _EmptyCard extends StatelessWidget {
  const _EmptyCard({
    required this.icon,
    required this.title,
    required this.message,
  });

  final IconData icon;
  final String title;
  final String message;

  @override
  Widget build(BuildContext context) => Card(
    child: Padding(
      padding: const EdgeInsets.all(24),
      child: Column(
        children: [
          _IconTile(icon: icon),
          const SizedBox(height: 12),
          Text(title, style: const TextStyle(fontWeight: FontWeight.w800)),
          const SizedBox(height: 6),
          Text(
            message,
            textAlign: TextAlign.center,
            style: const TextStyle(color: Color(0xFF65738A)),
          ),
        ],
      ),
    ),
  );
}

List<String> _stringList(dynamic value) {
  if (value is List) return value.map((item) => item.toString()).toList();
  if (value is String) {
    return value
        .split(RegExp(r'[,;\n]'))
        .map((item) => item.trim())
        .where((item) => item.isNotEmpty)
        .toList();
  }
  return const [];
}

extension _FirstOrNull<T> on Iterable<T> {
  T? get firstOrNull {
    final iterator = this.iterator;
    return iterator.moveNext() ? iterator.current : null;
  }
}
