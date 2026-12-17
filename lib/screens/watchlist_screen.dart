import 'package:flutter/material.dart';

import '../models/watchlist_entry.dart';
import '../services/watchlist_database.dart';

class WatchlistScreen extends StatefulWidget {
  const WatchlistScreen({super.key});

  @override
  State<WatchlistScreen> createState() => _WatchlistScreenState();
}

class _WatchlistScreenState extends State<WatchlistScreen> {
  final _database = WatchlistDatabase.instance;
  final _search = TextEditingController();
  late Future<List<WatchlistEntry>> _entries;
  String _activeSearch = '';
  bool _deleting = false;

  @override
  void initState() {
    super.initState();
    _entries = _database.list();
  }

  @override
  void dispose() {
    _search.dispose();
    super.dispose();
  }

  void _applySearch() {
    _activeSearch = _search.text.trim();
    _reload();
  }

  void _reload() {
    setState(() => _entries = _database.list(search: _activeSearch));
  }

  Future<void> _edit([WatchlistEntry? entry]) async {
    final saved = await showDialog<bool>(
      context: context,
      barrierDismissible: false,
      builder: (_) => _WatchlistEditor(database: _database, entry: entry),
    );
    if (mounted && saved == true) _reload();
  }

  Future<void> _delete(WatchlistEntry entry) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Excluir filme da lista?'),
        content: Text(entry.title),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext, false),
            child: const Text('Cancelar'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(dialogContext, true),
            child: const Text('Excluir'),
          ),
        ],
      ),
    );
    if (!mounted || confirmed != true) return;
    setState(() => _deleting = true);
    try {
      await _database.delete(entry.id!);
      if (mounted) _reload();
    } catch (_) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Não foi possível excluir o filme.')),
        );
      }
    } finally {
      if (mounted) setState(() => _deleting = false);
    }
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(title: const Text('Lista para assistir')),
    floatingActionButton: FloatingActionButton.extended(
      onPressed: _deleting ? null : () => _edit(),
      icon: const Icon(Icons.add),
      label: const Text('Novo filme'),
    ),
    body: SafeArea(
      child: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 760),
          child: Column(
            children: [
              Padding(
                padding: const EdgeInsets.fromLTRB(16, 8, 16, 12),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text('Filmes salvos neste dispositivo.'),
                    const SizedBox(height: 12),
                    TextField(
                      controller: _search,
                      textInputAction: TextInputAction.search,
                      onSubmitted: (_) => _applySearch(),
                      decoration: InputDecoration(
                        labelText: 'Buscar por título',
                        border: const OutlineInputBorder(),
                        suffixIcon: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            IconButton(
                              tooltip: 'Limpar filtro',
                              icon: const Icon(Icons.clear),
                              onPressed: () {
                                _search.clear();
                                _applySearch();
                              },
                            ),
                            IconButton(
                              tooltip: 'Buscar na lista',
                              icon: const Icon(Icons.search),
                              onPressed: _applySearch,
                            ),
                          ],
                        ),
                      ),
                    ),
                  ],
                ),
              ),
              Expanded(
                child: FutureBuilder<List<WatchlistEntry>>(
                  future: _entries,
                  builder: (context, snapshot) {
                    if (snapshot.connectionState != ConnectionState.done) {
                      return const Center(child: CircularProgressIndicator());
                    }
                    if (snapshot.hasError) {
                      return Center(
                        child: Padding(
                          padding: const EdgeInsets.all(16),
                          child: Column(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              const Text(
                                'Não foi possível abrir a lista local.',
                              ),
                              TextButton(
                                onPressed: _reload,
                                child: const Text('Tentar novamente'),
                              ),
                            ],
                          ),
                        ),
                      );
                    }
                    final entries = snapshot.requireData;
                    if (entries.isEmpty) {
                      return Center(
                        child: Text(
                          _activeSearch.isEmpty
                              ? 'Adicione o primeiro filme da sua lista.'
                              : 'Nenhum filme encontrado para esse título.',
                        ),
                      );
                    }
                    return ListView.builder(
                      padding: const EdgeInsets.fromLTRB(16, 0, 16, 88),
                      itemCount: entries.length,
                      itemBuilder: (context, index) {
                        final entry = entries[index];
                        final status = entry.watched
                            ? 'Assistido'
                            : 'Para assistir';
                        return Card(
                          child: ListTile(
                            leading: Icon(
                              entry.watched
                                  ? Icons.check_circle_outline
                                  : Icons.bookmark_border,
                            ),
                            title: Text(entry.title),
                            subtitle: Text(
                              [
                                if (entry.year != null) entry.year.toString(),
                                status,
                                if (entry.notes.isNotEmpty) entry.notes,
                              ].join('\n'),
                            ),
                            trailing: Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                IconButton(
                                  tooltip: 'Editar filme',
                                  icon: const Icon(Icons.edit_outlined),
                                  onPressed: _deleting
                                      ? null
                                      : () => _edit(entry),
                                ),
                                IconButton(
                                  tooltip: 'Excluir filme',
                                  icon: const Icon(Icons.delete_outline),
                                  onPressed: _deleting
                                      ? null
                                      : () => _delete(entry),
                                ),
                              ],
                            ),
                          ),
                        );
                      },
                    );
                  },
                ),
              ),
            ],
          ),
        ),
      ),
    ),
  );
}

class _WatchlistEditor extends StatefulWidget {
  const _WatchlistEditor({required this.database, this.entry});

  final WatchlistDatabase database;
  final WatchlistEntry? entry;

  @override
  State<_WatchlistEditor> createState() => _WatchlistEditorState();
}

class _WatchlistEditorState extends State<_WatchlistEditor> {
  final _form = GlobalKey<FormState>();
  late final _title = TextEditingController(text: widget.entry?.title);
  late final _year = TextEditingController(
    text: widget.entry?.year?.toString(),
  );
  late final _notes = TextEditingController(text: widget.entry?.notes);
  late bool _watched = widget.entry?.watched ?? false;
  bool _saving = false;
  String? _error;

  @override
  void dispose() {
    _title.dispose();
    _year.dispose();
    _notes.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    if (_saving || !_form.currentState!.validate()) return;
    setState(() {
      _saving = true;
      _error = null;
    });
    final entry = WatchlistEntry(
      id: widget.entry?.id,
      title: _title.text.trim(),
      year: int.tryParse(_year.text.trim()),
      watched: _watched,
      notes: _notes.text.trim(),
    );
    try {
      if (entry.id == null) {
        await widget.database.insert(entry);
      } else {
        await widget.database.update(entry);
      }
      if (mounted) Navigator.pop(context, true);
    } catch (_) {
      if (!mounted) return;
      setState(() {
        _saving = false;
        _error = 'Não foi possível salvar. Tente novamente.';
      });
    }
  }

  @override
  Widget build(BuildContext context) => PopScope(
    canPop: !_saving,
    child: AlertDialog(
      scrollable: true,
      title: Text(widget.entry == null ? 'Novo filme' : 'Editar filme'),
      content: SizedBox(
        width: 360,
        child: Form(
          key: _form,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              TextFormField(
                controller: _title,
                enabled: !_saving,
                maxLength: 120,
                decoration: const InputDecoration(labelText: 'Título'),
                validator: (value) =>
                    (value ?? '').trim().isEmpty ? 'Informe o título.' : null,
              ),
              TextFormField(
                controller: _year,
                enabled: !_saving,
                keyboardType: TextInputType.number,
                decoration: const InputDecoration(labelText: 'Ano (opcional)'),
                validator: (value) {
                  final text = (value ?? '').trim();
                  if (text.isEmpty) return null;
                  final year = int.tryParse(text);
                  if (year == null || year < 1 || year > 9999) {
                    return 'Informe um ano entre 1 e 9999.';
                  }
                  return null;
                },
              ),
              TextFormField(
                controller: _notes,
                enabled: !_saving,
                maxLength: 500,
                maxLines: 3,
                decoration: const InputDecoration(
                  labelText: 'Anotações (opcional)',
                ),
              ),
              CheckboxListTile(
                contentPadding: EdgeInsets.zero,
                title: const Text('Já assisti'),
                value: _watched,
                onChanged: _saving
                    ? null
                    : (value) {
                        setState(() => _watched = value ?? false);
                      },
              ),
              if (_error != null)
                Text(
                  _error!,
                  style: TextStyle(color: Theme.of(context).colorScheme.error),
                ),
            ],
          ),
        ),
      ),
      actions: [
        TextButton(
          onPressed: _saving ? null : () => Navigator.pop(context),
          child: const Text('Cancelar'),
        ),
        FilledButton(
          onPressed: _saving ? null : _save,
          child: Text(_saving ? 'Salvando…' : 'Salvar'),
        ),
      ],
    ),
  );
}
