import 'dart:convert';

import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';

import '../data/api_client.dart';
import '../models.dart';
import '../services/compatibility.dart';
import 'chat_screen.dart';
import 'notifications_screen.dart';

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

  @override
  void initState() {
    super.initState();
    _index = widget.showProfileOnboarding ? 4 : 0;
  }

  JobKeepUser get _user =>
      JobKeepUser(Map<String, dynamic>.from(widget.bootstrap['user'] as Map));

  List<JsonMap> _list(String key) => mapList(widget.bootstrap[key]);

  Future<void> _run(Future<void> Function() action) async {
    try {
      await action();
      await widget.onRefresh();
    } on ApiException catch (error) {
      if (mounted) _message(error.message);
    } catch (_) {
      if (mounted) _message('Não foi possível concluir a operação.');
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

  @override
  Widget build(BuildContext context) {
    final jobs = _list('jobs').map(JobKeepJob.new).toList();
    final savedJobIds = _stringList(widget.bootstrap['savedJobs']).toSet();
    final userData = Map<String, dynamic>.from(widget.bootstrap['user'] as Map);
    final isCompany = _user.isCompany;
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
              onRespond: (candidateId, jobId) => _run(() async {
                await widget.api.put('/jobs/$jobId/company-interest', {
                  'candidateId': candidateId,
                  'action': 'like',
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
          ]
        : [
            CandidateJobsTab(
              user: userData,
              jobs: jobs.where((job) => job.active).toList(),
              interests: _list('interests'),
              savedJobIds: savedJobIds,
              onRefresh: widget.onRefresh,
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
          ];

    return Scaffold(
      appBar: AppBar(
        titleSpacing: 20,
        title: const _BrandTitle(),
        actions: [
          IconButton(
            tooltip: 'Atualizar dados',
            onPressed: _refresh,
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
                child: Text(
                  _user.name.characters.first.toUpperCase(),
                  style: const TextStyle(color: Color(0xFF6036D9)),
                ),
              ),
            ),
          ),
        ],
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
      builder: (_) => JobEditorDialog(job: job),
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
  const _BrandTitle();

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Image.asset(
          'assets/jobkeep-logo.png',
          width: 126,
          height: 30,
          fit: BoxFit.contain,
        ),
      ],
    );
  }
}

class CandidateJobsTab extends StatelessWidget {
  const CandidateJobsTab({
    required this.user,
    required this.jobs,
    required this.interests,
    required this.savedJobIds,
    required this.onRefresh,
    required this.onRespond,
    required this.onToggleSaved,
    super.key,
  });

  final JsonMap user;
  final List<JobKeepJob> jobs;
  final List<JsonMap> interests;
  final Set<String> savedJobIds;
  final Future<void> Function() onRefresh;
  final Future<void> Function(String jobId, String action) onRespond;
  final Future<void> Function(String jobId, bool saved) onToggleSaved;

  @override
  Widget build(BuildContext context) {
    final responded = interests
        .map((item) => stringValue(item['jobId']))
        .toSet();
    final available = jobs.where((job) => !responded.contains(job.id)).toList();

    return RefreshIndicator(
      onRefresh: onRefresh,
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
          if (available.isEmpty)
            const _EmptyCard(
              icon: Icons.search_off_rounded,
              title: 'Você viu todas as vagas',
              message: 'Volte mais tarde para conferir novas oportunidades.',
            )
          else
            ...available.map((job) {
              final score = compatibilityScore(user, job.data);
              return Padding(
                padding: const EdgeInsets.only(bottom: 14),
                child: _JobCard(
                  job: job,
                  compatibility: score,
                  saved: savedJobIds.contains(job.id),
                  onToggleSaved: () =>
                      onToggleSaved(job.id, savedJobIds.contains(job.id)),
                  onLike: () => onRespond(job.id, 'like'),
                  onSkip: () => onRespond(job.id, 'skip'),
                ),
              );
            }),
        ],
      ),
    );
  }
}

class SavedJobsTab extends StatelessWidget {
  const SavedJobsTab({
    required this.jobs,
    required this.savedJobIds,
    required this.onRespond,
    required this.onToggleSaved,
    super.key,
  });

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
              compatibility: 0,
              showCompatibility: false,
              saved: saved,
              onToggleSaved: () => onToggleSaved(job.id, saved),
              onLike: () => onRespond(job.id, 'like'),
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
    this.showCompatibility = true,
  });

  final JobKeepJob job;
  final int compatibility;
  final bool saved;
  final bool showCompatibility;
  final VoidCallback onToggleSaved;
  final VoidCallback onLike;
  final VoidCallback onSkip;

  @override
  Widget build(BuildContext context) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(18),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            if (job.bannerUrl.isNotEmpty) ...[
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
                _CompanyLogo(name: job.company, imageUrl: job.logoUrl),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        job.title,
                        style: const TextStyle(
                          fontSize: 18,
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
                if (showCompatibility)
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
                maxLines: 4,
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
                    onPressed: onLike,
                    icon: const Icon(Icons.favorite_border),
                    label: const Text('Tenho interesse'),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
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
  final Future<void> Function(String candidateId, String jobId) onRespond;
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
                      ] else ...[
                        const SizedBox(height: 10),
                        FilledButton.icon(
                          onPressed: currentId == null
                              ? null
                              : () => onRespond(candidateId, currentId),
                          icon: const Icon(Icons.favorite_border),
                          label: const Text('Demonstrar interesse'),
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
  const ProfileTab({required this.api, required this.user, required this.onSave, this.showOnboarding = false, super.key});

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
  late final TextEditingController _salaryMin;
  late final TextEditingController _salaryMax;
  late final TextEditingController _experience;
  late final TextEditingController _education;
  late final TextEditingController _preferredAreas;
  late String _workMode;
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

  List<String> _strings(dynamic value) => _stringList(value);

  Future<void> _saveCollection(String field, List<dynamic> values) async {
    setState(() => _saving = true);
    try {
      await widget.onSave({field: values});
    } on ApiException catch (error) {
      if (mounted) _showMessage(error.message);
    } catch (_) {
      if (mounted) _showMessage('NÃ£o foi possÃ­vel atualizar esta seÃ§Ã£o.');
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
        content: const Text('Essa aÃ§Ã£o nÃ£o pode ser desfeita.'),
        actions: [
          TextButton(onPressed: () => Navigator.pop(context, false), child: const Text('Cancelar')),
          FilledButton(onPressed: () => Navigator.pop(context, true), child: const Text('Excluir tudo')),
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

  Future<void> _clearResumeFile() async {
    try {
      await widget.onSave({'resume': null});
      if (mounted) _showMessage('Arquivo de currÃ­culo removido.');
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
      _showMessage('Selecione um arquivo PDF vÃ¡lido.');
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
      if (title.isEmpty && location.isEmpty && bio.isEmpty && skills.isEmpty &&
          experiences.isEmpty && education.isEmpty && projects.isEmpty &&
          certifications.isEmpty) {
        throw const ApiException('NÃ£o encontrei informaÃ§Ãµes no currÃ­culo. Os dados atuais foram mantidos.');
      }
      final replacing = widget.user['resume'] is Map;
      final existingSkills = _strings(widget.user['skills']);
      final existingExperiences = mapList(widget.user['experiences']);
      final existingEducation = mapList(widget.user['educationItems']);
      final existingProjects = mapList(widget.user['projects']);
      final existingCertifications = _strings(widget.user['certifications']);
      final body = <String, dynamic>{
        'title': replacing ? title : (title.isEmpty ? _title.text.trim() : title),
        'location': replacing ? location : (location.isEmpty ? _location.text.trim() : location),
        'bio': replacing ? bio : (bio.isEmpty ? _bio.text.trim() : bio),
        'skills': replacing ? skills : {...existingSkills, ...skills}.toList(),
        'experiences': replacing ? experiences : [...existingExperiences, ...experiences],
        'educationItems': replacing ? education : [...existingEducation, ...education],
        'projects': replacing ? projects : [...existingProjects, ...projects],
        'certifications': replacing ? certifications : {...existingCertifications, ...certifications}.toList(),
        if (replacing) ...{'experience': '', 'education': ''},
        'resume': {
          'name': file.name,
          'mimeType': 'application/pdf',
          'size': bytes.length,
          'dataUrl': dataUrl,
        },
      };
      await widget.onSave(body);
      if (mounted) _showMessage(replacing ? 'CurrÃ­culo substituÃ­do e perfil atualizado.' : 'CurrÃ­culo analisado e perfil preenchido.');
    } on ApiException catch (error) {
      if (mounted) _showMessage(error.message);
    } catch (_) {
      if (mounted) _showMessage('NÃ£o foi possÃ­vel analisar o currÃ­culo. Os dados atuais foram mantidos.');
    } finally {
      if (mounted) setState(() => _analyzingResume = false);
    }
  }

  Future<JsonMap?> _editRecord(String field, {JsonMap? initial}) async {
    final fields = switch (field) {
      'experiences' => <String, String>{
          'role': 'Cargo', 'company': 'Empresa', 'location': 'LocalizaÃ§Ã£o',
          'startDate': 'InÃ­cio (YYYY-MM)', 'endDate': 'TÃ©rmino (YYYY-MM ou Atual)',
          'description': 'DescriÃ§Ã£o',
        },
      'educationItems' => <String, String>{
          'course': 'Curso ou formaÃ§Ã£o', 'institution': 'InstituiÃ§Ã£o',
          'level': 'NÃ­vel', 'startDate': 'InÃ­cio (YYYY-MM)', 'endDate': 'ConclusÃ£o (YYYY-MM)',
        },
      _ => <String, String>{
          'title': 'Nome do projeto', 'description': 'DescriÃ§Ã£o',
          'technologies': 'Tecnologias (separadas por vÃ­rgula)', 'url': 'Link',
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
          TextButton(onPressed: () => Navigator.pop(context), child: const Text('Cancelar')),
          FilledButton(
            onPressed: () {
              final value = <String, dynamic>{
                for (final entry in controllers.entries)
                  entry.key: entry.key == 'technologies'
                      ? _stringList(entry.value.text)
                      : entry.value.text.trim(),
                'id': stringValue(initial?['id'], DateTime.now().microsecondsSinceEpoch.toString()),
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
    final edited = await _editRecord(field, initial: index == null ? null : values[index]);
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
        title: Text(index == null ? 'Adicionar certificaÃ§Ã£o' : 'Editar certificaÃ§Ã£o'),
        content: TextField(controller: controller, autofocus: true, decoration: const InputDecoration(labelText: 'Curso ou certificaÃ§Ã£o')),
        actions: [
          TextButton(onPressed: () => Navigator.pop(context), child: const Text('Cancelar')),
          FilledButton(onPressed: () => Navigator.pop(context, controller.text.trim()), child: const Text('Salvar')),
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
      _showMessage('Essa habilidade jÃ¡ estÃ¡ no perfil.');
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
                Expanded(child: Text(title, style: const TextStyle(fontSize: 17, fontWeight: FontWeight.w700))),
                if (count > 0)
                  IconButton(
                    tooltip: 'Excluir tudo',
                    onPressed: _saving ? null : () => _clearCollection(field, title.toLowerCase()),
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
              Text('Adicione $title em seu perfil.', style: TextStyle(color: Theme.of(context).colorScheme.onSurfaceVariant))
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
            IconButton(onPressed: onEdit, icon: const Icon(Icons.edit_outlined), tooltip: 'Editar'),
            IconButton(onPressed: onDelete, icon: const Icon(Icons.delete_outline), tooltip: 'Excluir'),
          ],
        ),
      );

  Widget _resumeCard() {
    final resume = widget.user['resume'];
    final hasResume = resume is Map;
    final filename = hasResume ? stringValue(resume['name'], 'Currículo PDF') : '';
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          const Text('Currículo', style: TextStyle(fontSize: 17, fontWeight: FontWeight.w700)),
          const SizedBox(height: 6),
          Text(hasResume ? filename : 'Envie um PDF para preencher seu perfil automaticamente.'),
          const SizedBox(height: 12),
          SizedBox(width: double.infinity, child: FilledButton.icon(
            onPressed: _analyzingResume ? null : _pickAndAnalyzeResume,
            icon: _analyzingResume
                ? const SizedBox(width: 18, height: 18, child: CircularProgressIndicator(strokeWidth: 2))
                : const Icon(Icons.upload_file_outlined),
            label: Text(_analyzingResume ? 'Analisando currículo...' : hasResume ? 'Trocar currículo e substituir dados' : 'Selecionar currículo PDF'),
          )),
          if (hasResume) Align(alignment: Alignment.centerRight, child: TextButton.icon(
            onPressed: _saving || _analyzingResume ? null : _clearResumeFile,
            icon: const Icon(Icons.delete_outline), label: const Text('Remover PDF'),
          )),
          Text('O arquivo é enviado ao serviço de análise configurado no JobKeep para extrair os dados do perfil.', style: TextStyle(fontSize: 12, color: Theme.of(context).colorScheme.onSurfaceVariant)),
        ]),
      ),
    );
  }

  Widget _skillsSection() {
    final skills = _strings(widget.user['skills']);
    return _careerSection(
      title: 'Habilidades', field: 'skills', onAdd: _addSkill,
      children: [
        if (skills.isNotEmpty) Wrap(spacing: 6, runSpacing: 4, children: [
          for (final skill in skills) InputChip(
            label: Text(skill), onDeleted: _saving ? null : () => _saveCollection('skills', skills.where((item) => item != skill).toList()),
          ),
        ]),
        Row(children: [
          Expanded(child: TextField(controller: _skillInput, decoration: const InputDecoration(hintText: 'Adicionar habilidade'), onSubmitted: (_) => _addSkill())),
          IconButton(onPressed: _saving ? null : _addSkill, icon: const Icon(Icons.add), tooltip: 'Adicionar habilidade'),
        ]),
      ],
    );
  }

  Widget _experiencesSection() {
    final values = mapList(widget.user['experiences']);
    return _careerSection(title: 'Experiência profissional', field: 'experiences', onAdd: () => _editCollectionItem('experiences'), children: [
      for (var i = 0; i < values.length; i++) _recordTile(
        title: [stringValue(values[i]['role']), stringValue(values[i]['company'])].where((s) => s.isNotEmpty).join(' · '),
        subtitle: [stringValue(values[i]['startDate']), stringValue(values[i]['endDate']), stringValue(values[i]['description'])].where((s) => s.isNotEmpty).join(' · '),
        onEdit: () => _editCollectionItem('experiences', index: i),
        onDelete: () => _saveCollection('experiences', [...values]..removeAt(i)),
      ),
    ]);
  }

  Widget _educationSection() {
    final values = mapList(widget.user['educationItems']);
    return _careerSection(title: 'Formação acadêmica', field: 'educationItems', onAdd: () => _editCollectionItem('educationItems'), children: [
      for (var i = 0; i < values.length; i++) _recordTile(
        title: [stringValue(values[i]['course']), stringValue(values[i]['institution'])].where((s) => s.isNotEmpty).join(' · '),
        subtitle: [stringValue(values[i]['level']), stringValue(values[i]['startDate']), stringValue(values[i]['endDate'])].where((s) => s.isNotEmpty).join(' · '),
        onEdit: () => _editCollectionItem('educationItems', index: i),
        onDelete: () => _saveCollection('educationItems', [...values]..removeAt(i)),
      ),
    ]);
  }

  Widget _projectsSection() {
    final values = mapList(widget.user['projects']);
    return _careerSection(title: 'Projetos', field: 'projects', onAdd: () => _editCollectionItem('projects'), children: [
      for (var i = 0; i < values.length; i++) _recordTile(
        title: stringValue(values[i]['title'], 'Projeto'),
        subtitle: [stringValue(values[i]['description']), _strings(values[i]['technologies']).join(', '), stringValue(values[i]['url'])].where((s) => s.isNotEmpty).join(' · '),
        onEdit: () => _editCollectionItem('projects', index: i),
        onDelete: () => _saveCollection('projects', [...values]..removeAt(i)),
      ),
    ]);
  }

  Widget _certificationsSection() {
    final values = _strings(widget.user['certifications']);
    return _careerSection(title: 'Cursos e certificações', field: 'certifications', onAdd: () => _editCertification(), children: [
      for (var i = 0; i < values.length; i++) _recordTile(
        title: values[i], subtitle: '',
        onEdit: () => _editCertification(index: i),
        onDelete: () => _saveCollection('certifications', [...values]..removeAt(i)),
      ),
    ]);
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
                    _company ? 'Conta criada! Apresente sua empresa.' : 'Conta criada! Complete seu perfil.',
                    style: const TextStyle(fontSize: 17, fontWeight: FontWeight.w800),
                  ),
                  const SizedBox(height: 6),
                  Text(_company
                      ? 'Inclua as informações da empresa e personalize suas vagas para atrair talentos.'
                      : 'Um perfil completo ajuda a destacar suas habilidades e receber oportunidades mais alinhadas.'),
                ],
              ),
            ),
          ),
        if (_showOnboarding) const SizedBox(height: 12),
        Card(
          child: Padding(
            padding: const EdgeInsets.all(18),
            child: Column(
              children: [
                CircleAvatar(
                  radius: 34,
                  backgroundColor: const Color(0xFFE9E9FF),
                  child: Text(
                    user.name.characters.first.toUpperCase(),
                    style: const TextStyle(
                      fontSize: 24,
                      color: Color(0xFF6036D9),
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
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
          _resumeCard(),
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
          _ProfileField(controller: _experience, label: 'Experiência (ex.: 3 anos)'),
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
  const JobEditorDialog({this.job, super.key});

  final JobKeepJob? job;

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
      ])
        key: TextEditingController(text: stringValue(data[key])),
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
          entry.key: entry.value.text.trim(),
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
                _jobField('logoUrl', 'Link público da logo (opcional)', required: false),
                _jobField('bannerUrl', 'Link público do banner (opcional)', required: false),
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

class _CompanyLogo extends StatelessWidget {
  const _CompanyLogo({required this.name, required this.imageUrl});

  final String name;
  final String imageUrl;

  @override
  Widget build(BuildContext context) => ClipRRect(
    borderRadius: BorderRadius.circular(12),
    child: SizedBox(
      width: 42,
      height: 42,
      child: imageUrl.isEmpty
          ? Container(
              color: const Color(0xFFF1EDFF),
              alignment: Alignment.center,
              child: Text(name.isEmpty ? 'E' : name.characters.first.toUpperCase(), style: const TextStyle(color: Color(0xFF6036D9), fontWeight: FontWeight.w800)),
            )
          : Image.network(
              imageUrl,
              fit: BoxFit.cover,
              errorBuilder: (_, _, _) => Container(
                color: const Color(0xFFF1EDFF),
                alignment: Alignment.center,
                child: Text(name.isEmpty ? 'E' : name.characters.first.toUpperCase(), style: const TextStyle(color: Color(0xFF6036D9), fontWeight: FontWeight.w800)),
              ),
            ),
    ),
  );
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
