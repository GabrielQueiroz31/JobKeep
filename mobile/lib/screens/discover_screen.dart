import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../data/api_client.dart';
import '../models.dart';
import '../services/compatibility.dart';

typedef SwipeResponse =
    Future<JobKeepMatch?> Function(
      String jobId,
      String? candidateId,
      String action,
    );

class SwipeDiscoveryTab extends StatefulWidget {
  const SwipeDiscoveryTab({
    required this.isCompany,
    required this.user,
    required this.jobs,
    required this.users,
    required this.interests,
    required this.companyInterests,
    required this.selectedJobId,
    required this.onJobSelected,
    required this.onRespond,
    required this.onChat,
    super.key,
  });

  final bool isCompany;
  final JsonMap user;
  final List<JobKeepJob> jobs;
  final List<JsonMap> users;
  final List<JsonMap> interests;
  final List<JsonMap> companyInterests;
  final String? selectedJobId;
  final ValueChanged<String?> onJobSelected;
  final SwipeResponse onRespond;
  final void Function(JobKeepMatch match, String name, String title) onChat;

  @override
  State<SwipeDiscoveryTab> createState() => _SwipeDiscoveryTabState();
}

class _DiscoveryCard {
  const _DiscoveryCard({required this.job, this.candidate});

  final JobKeepJob job;
  final JsonMap? candidate;

  String get id => candidate == null ? job.id : '${candidate!['id']}-${job.id}';
}

class _SwipeDiscoveryTabState extends State<SwipeDiscoveryTab> {
  static const _swipeThreshold = 105.0;
  double _dragOffset = 0;
  bool _submitting = false;

  List<JobKeepJob> get _companyJobs => widget.jobs
      .where(
        (job) => job.companyId == stringValue(widget.user['id']) && job.active,
      )
      .toList();

  JobKeepJob? get _selectedJob {
    final ownJobs = _companyJobs;
    return ownJobs.where((job) => job.id == widget.selectedJobId).firstOrNull ??
        ownJobs.firstOrNull;
  }

  List<_DiscoveryCard> get _cards {
    if (!widget.isCompany) {
      final userId = stringValue(widget.user['id']);
      final responded = widget.interests
          .where((item) => item['userId'] == userId)
          .map((item) => stringValue(item['jobId']))
          .toSet();
      final cards = widget.jobs
          .where(
            (job) =>
                job.active &&
                job.companyId != userId &&
                !responded.contains(job.id),
          )
          .map((job) => _DiscoveryCard(job: job))
          .toList();
      cards.sort(
        (first, second) => compatibilityScore(
          widget.user,
          second.job.data,
        ).compareTo(compatibilityScore(widget.user, first.job.data)),
      );
      return cards;
    }

    final job = _selectedJob;
    if (job == null) return const [];
    final decidedCandidates = widget.companyInterests
        .where((item) => item['jobId'] == job.id)
        .map((item) => stringValue(item['candidateId']))
        .toSet();
    final candidateMap = {
      for (final user in widget.users) stringValue(user['id']): user,
    };
    final cards = widget.interests
        .where(
          (item) =>
              item['jobId'] == job.id &&
              item['action'] == 'like' &&
              !decidedCandidates.contains(stringValue(item['userId'])),
        )
        .map((item) => candidateMap[stringValue(item['userId'])])
        .whereType<JsonMap>()
        .where((candidate) => candidate['active'] != false)
        .map((candidate) => _DiscoveryCard(job: job, candidate: candidate))
        .toList();
    cards.sort(
      (first, second) => compatibilityScore(
        second.candidate!,
        job.data,
      ).compareTo(compatibilityScore(first.candidate!, job.data)),
    );
    return cards;
  }

  Future<void> _decide(String action) async {
    if (_submitting) return;
    final cards = _cards;
    if (cards.isEmpty) return;
    final item = cards.first;
    setState(() {
      _submitting = true;
      _dragOffset = action == 'like' ? 500 : -500;
    });
    await Future<void>.delayed(const Duration(milliseconds: 180));
    try {
      final match = await widget.onRespond(
        item.job.id,
        item.candidate == null ? null : stringValue(item.candidate!['id']),
        action,
      );
      if (mounted) {
        setState(() {
          _dragOffset = 0;
          _submitting = false;
        });
      }
      if (match != null && mounted) await _showMatch(match, item);
    } catch (error) {
      if (mounted) {
        setState(() {
          _dragOffset = 0;
          _submitting = false;
        });
        ScaffoldMessenger.of(context)
          ..hideCurrentSnackBar()
          ..showSnackBar(
            SnackBar(
              content: Text(
                error is ApiException
                    ? error.message
                    : 'Não foi possível registrar sua decisão. Tente novamente.',
              ),
            ),
          );
      }
    }
  }

  Future<void> _showMatch(JobKeepMatch match, _DiscoveryCard item) async {
    final counterpart = item.candidate == null
        ? item.job.company
        : stringValue(item.candidate!['name'], 'Novo talento');
    final openChat = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        icon: const Icon(
          Icons.favorite_rounded,
          color: Color(0xFF7C3AED),
          size: 38,
        ),
        title: const Text('É um Match!'),
        content: Text(
          'Você e $counterpart demonstraram interesse em ${item.job.title}.',
          textAlign: TextAlign.center,
        ),
        actionsAlignment: MainAxisAlignment.center,
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Continuar'),
          ),
          FilledButton.icon(
            onPressed: () => Navigator.pop(context, true),
            icon: const Icon(Icons.chat_bubble_outline),
            label: const Text('Abrir chat'),
          ),
        ],
      ),
    );
    if (openChat == true && mounted) {
      widget.onChat(match, counterpart, item.job.title);
    }
  }

  @override
  Widget build(BuildContext context) {
    final cards = _cards;
    final selectedJob = _selectedJob;
    final ownJobs = _companyJobs;
    final current = cards.firstOrNull;

    return Padding(
      padding: const EdgeInsets.fromLTRB(18, 18, 18, 10),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          if (widget.isCompany) ...[
            DropdownButtonFormField<String>(
              initialValue: selectedJob?.id,
              decoration: const InputDecoration(labelText: 'Vaga'),
              items: ownJobs
                  .map(
                    (job) => DropdownMenuItem(
                      value: job.id,
                      child: Text(job.title, overflow: TextOverflow.ellipsis),
                    ),
                  )
                  .toList(),
              onChanged: ownJobs.isEmpty ? null : widget.onJobSelected,
            ),
            const SizedBox(height: 12),
          ],
          Text(
            widget.isCompany ? 'Descobrir talentos' : 'Descobrir vagas',
            style: Theme.of(
              context,
            ).textTheme.headlineSmall?.copyWith(fontWeight: FontWeight.w800),
          ),
          const SizedBox(height: 4),
          Text(
            widget.isCompany
                ? 'Deslize para avaliar quem demonstrou interesse.'
                : 'Deslize para curtir uma oportunidade ou passar.',
            style: const TextStyle(color: Color(0xFF65738A)),
          ),
          const SizedBox(height: 12),
          if (current == null)
            Expanded(child: _emptyState(ownJobs))
          else ...[
            Align(
              alignment: Alignment.centerLeft,
              child: Text(
                '${cards.length} ${widget.isCompany ? 'candidato(s)' : 'vaga(s)'} na fila',
                style: const TextStyle(color: Color(0xFF8290A5), fontSize: 13),
              ),
            ),
            const SizedBox(height: 8),
            Expanded(
              child: LayoutBuilder(
                builder: (context, constraints) {
                  final cardWidth = math.min(constraints.maxWidth, 480.0);
                  return Center(
                    child: SizedBox(
                      width: cardWidth,
                      height: constraints.maxHeight,
                      child: Stack(
                        alignment: Alignment.center,
                        children: [
                          if (cards.length > 2)
                            _backCard(scale: .92, bottom: 4),
                          if (cards.length > 1)
                            _backCard(scale: .96, bottom: 2),
                          _topCard(current, constraints.maxWidth),
                        ],
                      ),
                    ),
                  );
                },
              ),
            ),
            const SizedBox(height: 12),
            Row(
              children: [
                Expanded(
                  child: OutlinedButton.icon(
                    onPressed: _submitting ? null : () => _decide('skip'),
                    icon: const Icon(Icons.close_rounded),
                    label: const Text('Passar'),
                    style: OutlinedButton.styleFrom(
                      foregroundColor: const Color(0xFFD34B65),
                      minimumSize: const Size.fromHeight(48),
                    ),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: FilledButton.icon(
                    onPressed: _submitting ? null : () => _decide('like'),
                    icon: const Icon(Icons.favorite_rounded),
                    label: Text(_submitting ? 'Salvando...' : 'Curtir'),
                    style: FilledButton.styleFrom(
                      backgroundColor: const Color(0xFF20A778),
                      minimumSize: const Size.fromHeight(48),
                    ),
                  ),
                ),
              ],
            ),
          ],
          const SizedBox(height: 4),
          const Text(
            'Matches exigem interesse mútuo e compatibilidade mínima de 50%.',
            textAlign: TextAlign.center,
            style: TextStyle(color: Color(0xFF8290A5), fontSize: 11),
          ),
        ],
      ),
    );
  }

  Widget _emptyState(List<JobKeepJob> ownJobs) {
    final noCompanyJobs = widget.isCompany && ownJobs.isEmpty;
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(
              noCompanyJobs ? Icons.work_outline : Icons.search_off_rounded,
              size: 42,
              color: const Color(0xFF7C3AED),
            ),
            const SizedBox(height: 12),
            Text(
              noCompanyJobs
                  ? 'Publique uma vaga para começar'
                  : widget.isCompany
                  ? 'Não há novos interessados nesta vaga'
                  : 'Você viu todas as oportunidades por enquanto',
              textAlign: TextAlign.center,
              style: const TextStyle(fontWeight: FontWeight.w700),
            ),
            const SizedBox(height: 6),
            Text(
              noCompanyJobs
                  ? 'Depois, você poderá avaliar os profissionais interessados.'
                  : 'Novos perfis aparecerão aqui quando estiverem disponíveis.',
              textAlign: TextAlign.center,
              style: const TextStyle(color: Color(0xFF65738A)),
            ),
          ],
        ),
      ),
    );
  }

  Widget _backCard({required double scale, required double bottom}) {
    return Positioned(
      left: 8,
      right: 8,
      top: 8,
      bottom: bottom,
      child: Transform.scale(
        scale: scale,
        alignment: Alignment.topCenter,
        child: const Card(child: SizedBox.expand()),
      ),
    );
  }

  Widget _topCard(_DiscoveryCard item, double availableWidth) {
    final candidate = item.candidate;
    final score = candidate == null
        ? compatibilityScore(widget.user, item.job.data)
        : compatibilityScore(candidate, item.job.data);
    final dragProgress = (_dragOffset.abs() / _swipeThreshold).clamp(0.0, 1.0);
    final isLike = _dragOffset > 0;

    return Transform.translate(
      offset: Offset(_dragOffset, 0),
      child: Transform.rotate(
        angle: _dragOffset / math.max(availableWidth, 1) * .22,
        child: GestureDetector(
          key: const ValueKey('discovery-top-card'),
          onHorizontalDragUpdate: _submitting
              ? null
              : (details) => setState(() => _dragOffset += details.delta.dx),
          onHorizontalDragEnd: _submitting
              ? null
              : (_) {
                  if (_dragOffset >= _swipeThreshold) {
                    _decide('like');
                  } else if (_dragOffset <= -_swipeThreshold) {
                    _decide('skip');
                  } else {
                    setState(() => _dragOffset = 0);
                  }
                },
          child: Card(
            clipBehavior: Clip.antiAlias,
            child: Stack(
              children: [
                Positioned.fill(
                  child: SingleChildScrollView(
                    padding: const EdgeInsets.fromLTRB(20, 26, 20, 70),
                    child: candidate == null
                        ? _jobDetails(item.job)
                        : _candidateDetails(candidate, item.job),
                  ),
                ),
                if (_dragOffset.abs() > 8)
                  Positioned(
                    top: 18,
                    left: isLike ? 18 : null,
                    right: isLike ? null : 18,
                    child: Opacity(
                      opacity: dragProgress,
                      child: Transform.rotate(
                        angle: isLike ? -.16 : .16,
                        child: _swipeBadge(
                          isLike ? 'CURTIR' : 'PASSAR',
                          isLike
                              ? const Color(0xFF20A778)
                              : const Color(0xFFD34B65),
                          isLike ? Icons.favorite_rounded : Icons.close_rounded,
                        ),
                      ),
                    ),
                  ),
                Positioned(
                  right: 14,
                  bottom: 14,
                  child: Chip(
                    avatar: const Icon(
                      Icons.auto_awesome,
                      size: 16,
                      color: Color(0xFF6036D9),
                    ),
                    label: Text('$score% compatível'),
                    backgroundColor: const Color(0xFFF1EDFF),
                    side: BorderSide.none,
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _jobDetails(JobKeepJob job) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.center,
      children: [
        _avatar(job.company, icon: Icons.business_rounded),
        Text(
          job.company,
          textAlign: TextAlign.center,
          style: const TextStyle(color: Color(0xFF8290A5), fontSize: 13),
        ),
        const SizedBox(height: 6),
        Text(
          job.title,
          textAlign: TextAlign.center,
          style: const TextStyle(fontSize: 22, fontWeight: FontWeight.w800),
        ),
        const SizedBox(height: 5),
        Text(
          '${job.area} · ${job.level}',
          textAlign: TextAlign.center,
          style: const TextStyle(color: Color(0xFF65738A)),
        ),
        const SizedBox(height: 16),
        Wrap(
          alignment: WrapAlignment.center,
          spacing: 12,
          runSpacing: 8,
          children: [
            if (job.location.isNotEmpty)
              _meta(Icons.location_on_outlined, job.location),
            if (job.mode.isNotEmpty) _meta(Icons.laptop_outlined, job.mode),
          ],
        ),
        const SizedBox(height: 12),
        Text(
          job.salaryLabel,
          style: const TextStyle(
            color: Color(0xFF28785F),
            fontWeight: FontWeight.w700,
          ),
        ),
        if (job.description.isNotEmpty) ...[
          const SizedBox(height: 14),
          Text(job.description, textAlign: TextAlign.center),
        ],
        if (job.requirements.isNotEmpty) ...[
          const SizedBox(height: 12),
          Text(
            'Requisitos: ${job.requirements}',
            textAlign: TextAlign.center,
            style: const TextStyle(color: Color(0xFF65738A)),
          ),
        ],
      ],
    );
  }

  Widget _candidateDetails(JsonMap candidate, JobKeepJob job) {
    final person = JobKeepUser(candidate);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.center,
      children: [
        _avatar(person.name),
        const Text(
          'PROFISSIONAL INTERESSADO',
          style: TextStyle(
            color: Color(0xFF8290A5),
            fontSize: 11,
            letterSpacing: 1,
            fontWeight: FontWeight.w700,
          ),
        ),
        const SizedBox(height: 7),
        Text(
          person.name,
          textAlign: TextAlign.center,
          style: const TextStyle(fontSize: 22, fontWeight: FontWeight.w800),
        ),
        const SizedBox(height: 4),
        Text(
          person.title.isEmpty ? 'Profissional' : person.title,
          textAlign: TextAlign.center,
          style: const TextStyle(color: Color(0xFF65738A)),
        ),
        const SizedBox(height: 14),
        if (person.location.isNotEmpty)
          _meta(Icons.location_on_outlined, person.location),
        const SizedBox(height: 8),
        _meta(Icons.work_outline, job.title),
        if (person.bio.isNotEmpty) ...[
          const SizedBox(height: 14),
          Text(person.bio, textAlign: TextAlign.center),
        ],
        if (person.skills.isNotEmpty) ...[
          const SizedBox(height: 14),
          Wrap(
            alignment: WrapAlignment.center,
            spacing: 7,
            runSpacing: 7,
            children: person.skills
                .take(8)
                .map(
                  (skill) => Chip(
                    label: Text(skill),
                    visualDensity: VisualDensity.compact,
                    backgroundColor: const Color(0xFFF1EDFF),
                    side: BorderSide.none,
                  ),
                )
                .toList(),
          ),
        ],
      ],
    );
  }

  Widget _avatar(String name, {IconData? icon}) {
    final initials = name
        .trim()
        .split(RegExp(r'\s+'))
        .where((part) => part.isNotEmpty)
        .take(2)
        .map((part) => part.characters.first.toUpperCase())
        .join();
    return Container(
      width: 76,
      height: 76,
      margin: const EdgeInsets.only(bottom: 14),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(24),
        gradient: const LinearGradient(
          colors: [Color(0xFFDBEAFE), Color(0xFFEDE9FE)],
        ),
      ),
      alignment: Alignment.center,
      child: icon == null
          ? Text(
              initials,
              style: const TextStyle(
                color: Color(0xFF5545D5),
                fontSize: 24,
                fontWeight: FontWeight.w800,
              ),
            )
          : Icon(icon, size: 34, color: const Color(0xFF5545D5)),
    );
  }

  Widget _meta(IconData icon, String text) => Row(
    mainAxisSize: MainAxisSize.min,
    children: [
      Icon(icon, size: 16, color: const Color(0xFF65738A)),
      const SizedBox(width: 4),
      Flexible(child: Text(text, style: const TextStyle(fontSize: 13))),
    ],
  );

  Widget _swipeBadge(String label, Color color, IconData icon) => Container(
    padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 7),
    decoration: BoxDecoration(
      border: Border.all(color: color, width: 2),
      borderRadius: BorderRadius.circular(8),
    ),
    child: Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Icon(icon, size: 17, color: color),
        const SizedBox(width: 4),
        Text(
          label,
          style: TextStyle(
            color: color,
            fontWeight: FontWeight.w800,
            letterSpacing: 1,
          ),
        ),
      ],
    ),
  );
}
