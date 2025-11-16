import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  runApp(const ComputadoresApp());
}

class ComputadoresApp extends StatelessWidget {
  const ComputadoresApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Computadores',
      theme: ThemeData(
        useMaterial3: true,
        colorScheme: ColorScheme.fromSeed(seedColor: Colors.deepPurple),
      ),
      home: const RmEntryScreen(),
      debugShowCheckedModeBanner: false,
    );
  }
}

/// --------------------- Model ---------------------
class Computador {
  final String id;
  final String rm;
  final String imagem;
  final String titulo;
  final String descricao;
  final int memoria;

  Computador({
    required this.id,
    required this.rm,
    required this.imagem,
    required this.titulo,
    required this.descricao,
    required this.memoria,
  });

  factory Computador.fromJson(Map<String, dynamic> json) {
    // cobre tanto `id` quanto `_id`
    return Computador(
      id: json['id']?.toString() ?? json['_id']?.toString() ?? '',
      rm: json['rm']?.toString() ?? '',
      imagem: json['imagem']?.toString() ?? '',
      titulo: json['titulo']?.toString() ?? '',
      descricao: json['descricao']?.toString() ?? '',
      memoria: (json['memoria'] ?? 0) as int,
    );
  }

  Map<String, dynamic> toJson() {
    return {'rm': rm, 'imagem': imagem, 'titulo': titulo, 'descricao': descricao, 'memoria': memoria};
  }
}

/// --------------------- RM Entry Screen ---------------------
class RmEntryScreen extends StatefulWidget {
  const RmEntryScreen({super.key});

  @override
  State<RmEntryScreen> createState() => _RmEntryScreenState();
}

class _RmEntryScreenState extends State<RmEntryScreen> {
  final TextEditingController _rmController = TextEditingController();
  bool _loading = true;

  @override
  void initState() {
    super.initState();
    _loadSavedRm();
  }

  Future<void> _loadSavedRm() async {
    setState(() => _loading = true);
    final sp = await SharedPreferences.getInstance();
    final saved = sp.getString('rm') ?? '';
    _rmController.text = saved;
    setState(() => _loading = false);
  }

  Future<void> _saveAndContinue() async {
    final rm = _rmController.text.trim();
    if (rm.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Por favor, informe o RM')));
      return;
    }
    final sp = await SharedPreferences.getInstance();
    await sp.setString('rm', rm);

    // navegar para a lista, passando o rm como parâmetro
    Navigator.of(context).pushReplacement(
      MaterialPageRoute(builder: (_) => ComputadorListScreen(rm: rm)),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Informe seu RM'), centerTitle: true),
      body: _loading
          ? const Center(child: CircularProgressIndicator())
          : Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                children: [
                  TextField(
                    controller: _rmController,
                    keyboardType: TextInputType.text,
                    decoration: const InputDecoration(
                      labelText: 'RM',
                      border: OutlineInputBorder(),
                      hintText: 'Ex: 123456',
                    ),
                  ),
                  const SizedBox(height: 16),
                  ElevatedButton.icon(
                    onPressed: _saveAndContinue,
                    icon: const Icon(Icons.arrow_forward),
                    label: const Text('Continuar'),
                  ),
                ],
              ),
            ),
    );
  }
}

/// --------------------- Perfume List Screen ---------------------
class ComputadorListScreen extends StatefulWidget {
  final String rm;
  const ComputadorListScreen({super.key, required this.rm});

  @override
  State<ComputadorListScreen> createState() => _ComputadorListScreenState();
}

class _ComputadorListScreenState extends State<ComputadorListScreen> {
  static const String baseUrl =
      'https://generic-items-api-a785ff596d21.herokuapp.com';
  List<Computador> computadores = [];
  bool isLoading = false;

  @override
  void initState() {
    super.initState();
    fetchComputadores();
  }

  Future<void> fetchComputadores() async {
    setState(() => isLoading = true);
    try {
      final url = Uri.parse('$baseUrl/api/computadores/${widget.rm}');
      final res = await http.get(url);
      if (res.statusCode == 200) {
        final body = jsonDecode(res.body);
        if (body is List) {
          computadores = body.map((e) => Computador.fromJson(e)).toList();
        } else {
          computadores = [];
        }
      } else {
        computadores = [];
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Erro ao buscar: ${res.statusCode}')),
        );
      }
    } catch (e) {
      computadores = [];
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('Erro de rede: $e')));
    } finally {
      setState(() => isLoading = false);
    }
  }

  Future<void> deleteComputador(String id) async {
    setState(() => isLoading = true);
    try {
      final url = Uri.parse('$baseUrl/api/computadores/${widget.rm}/$id');
      final res = await http.delete(url);
      if (res.statusCode == 200) {
        ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Excluído com sucesso')));
        await fetchComputadores();
      } else {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Erro ao excluir: ${res.statusCode}')),
        );
      }
    } catch (e) {
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('Erro de rede: $e')));
    } finally {
      setState(() => isLoading = false);
    }
  }

  void openAddForm() async {
    final result = await Navigator.of(context).push<bool>(
      MaterialPageRoute(builder: (_) => PerfumeFormScreen(rm: widget.rm)),
    );

    // se salvou (retornou true), recarrega a lista
    if (result == true) {
      fetchComputadores();
    }
  }

  Future<void> _changeRm() async {
    // permite mudar RM: limpa o saved RM e volta para a tela de entrada
    final sp = await SharedPreferences.getInstance();
    await sp.remove('rm');
    Navigator.of(context).pushReplacement(MaterialPageRoute(builder: (_) => const RmEntryScreen()));
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text('Computadores — RM: ${widget.rm}'),
        actions: [
          IconButton(
            tooltip: 'Mudar RM',
            onPressed: _changeRm,
            icon: const Icon(Icons.switch_account),
          ),
          IconButton(
            tooltip: 'Atualizar',
            onPressed: fetchComputadores,
            icon: const Icon(Icons.refresh),
          ),
        ],
      ),
      floatingActionButton: FloatingActionButton(
        onPressed: openAddForm,
        child: const Icon(Icons.add),
      ),
      body: isLoading
          ? const Center(child: CircularProgressIndicator())
          : computadores.isEmpty
              ? const Center(child: Text('Nenhum computador cadastrado para este RM'))
              : RefreshIndicator(
                  onRefresh: fetchComputadores,
                  child: ListView.builder(
                    padding: const EdgeInsets.all(8),
                    itemCount: computadores.length,
                    itemBuilder: (context, i) {
                      final c = computadores[i];
                      return Card(
                        elevation: 2,
                        margin: const EdgeInsets.symmetric(vertical: 6),
                        child: ListTile(
                          leading: SizedBox(
                            width: 64,
                            height: 64,
                            child: ClipRRect(
                              borderRadius: BorderRadius.circular(8),
                              child: c.imagem.isNotEmpty
                                  ? Image.network(
                                      c.imagem,
                                      fit: BoxFit.cover,
                                      errorBuilder: (c, e, s) => const Icon(Icons.broken_image),
                                      loadingBuilder: (c, w, chunk) {
                                        if (chunk == null) return w!;
                                        return const Center(child: CircularProgressIndicator());
                                      },
                                    )
                                  : const Icon(Icons.image_not_supported, size: 40),
                            ),
                          ),
                          title: Text(c.titulo, style: const TextStyle(fontWeight: FontWeight.bold)),
                          subtitle: Text('memória em GB: ${c.memoria}'),
                          trailing: IconButton(
                            icon: const Icon(Icons.delete, color: Colors.red),
                            onPressed: () async {
                              final confirm = await showDialog<bool>(
                                context: context,
                                builder: (_) => AlertDialog(
                                  title: const Text('Confirmar exclusão'),
                                  content: Text('Excluir "${c.titulo}" ?'),
                                  actions: [
                                    TextButton(onPressed: () => Navigator.pop(context, false), child: const Text('Cancelar')),
                                    ElevatedButton(onPressed: () => Navigator.pop(context, true), child: const Text('Excluir')),
                                  ],
                                ),
                              );
                              if (confirm == true) {
                                await deleteComputador(c.id);
                              }
                            },
                          ),
                        ),
                      );
                    },
                  ),
                ),
    );
  }
}

/// --------------------- Perfume Form Screen ---------------------
class PerfumeFormScreen extends StatefulWidget {
  final String rm;
  const PerfumeFormScreen({super.key, required this.rm});

  @override
  State<PerfumeFormScreen> createState() => _PerfumeFormScreenState();
}

class _PerfumeFormScreenState extends State<PerfumeFormScreen> {
  static const String baseUrl = 'https://generic-items-api-a785ff596d21.herokuapp.com';
  final _formKey = GlobalKey<FormState>();
  final TextEditingController _imagemController = TextEditingController();
  final TextEditingController _tituloController = TextEditingController();
  final TextEditingController _descricaoController = TextEditingController();
  final TextEditingController _memoriaController = TextEditingController();

  bool _saving = false;
  String _imagePreviewUrl = '';

  @override
  void initState() {
    super.initState();
    _imagemController.addListener(_onImageChanged);
  }

  void _onImageChanged() {
    setState(() {
      _imagePreviewUrl = _imagemController.text.trim();
    });
  }

  Future<void> _saveComputador() async {
    if (!_formKey.currentState!.validate()) return;

    final computador = Computador(
      id: '',
      rm: widget.rm,
      imagem: _imagemController.text.trim(),
      titulo: _tituloController.text.trim(),
      descricao: _descricaoController.text.trim(),
      memoria: int.tryParse(_memoriaController.text) ?? 0,
    );

    setState(() => _saving = true);
    try {
      final url = Uri.parse('$baseUrl/api/computadores');
      final res = await http.post(
        url,
        headers: {'Content-Type': 'application/json'},
        body: jsonEncode(computador.toJson()),
      );

      if (res.statusCode == 200 || res.statusCode == 201) {
        ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Computador salvo com sucesso')));
        Navigator.of(context).pop(true); // retorna true indicando que salvou
      } else {
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('Erro ao salvar: ${res.statusCode}')));
      }
    } catch (e) {
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('Erro de rede: $e')));
    } finally {
      setState(() => _saving = false);
    }
  }

  @override
  void dispose() {
    _imagemController.removeListener(_onImageChanged);
    _imagemController.dispose();
    _tituloController.dispose();
    _descricaoController.dispose();
    _memoriaController.dispose();
    super.dispose();
  }

  Widget _imagePreviewWidget() {
    final url = _imagePreviewUrl;
    if (url.isEmpty) {
      return const SizedBox.shrink();
    }
    return Padding(
      padding: const EdgeInsets.only(top: 12.0),
      child: SizedBox(
        height: 180,
        child: ClipRRect(
          borderRadius: BorderRadius.circular(8),
          child: Image.network(
            url,
            fit: BoxFit.cover,
            width: double.infinity,
            errorBuilder: (c, e, s) => Container(
              color: Colors.grey[200],
              child: const Center(child: Icon(Icons.broken_image, size: 48)),
            ),
            loadingBuilder: (c, w, chunk) {
              if (chunk == null) return w!;
              return const Center(child: CircularProgressIndicator());
            },
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Novo Perfume')),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(16),
        child: Column(
          children: [
            // Mostrar RM no topo (carregado do shared prefs e passado via parâmetro)
            Row(
              children: [
                const Icon(Icons.badge, size: 20),
                const SizedBox(width: 8),
                Text('RM: ${widget.rm}', style: const TextStyle(fontWeight: FontWeight.bold)),
              ],
            ),
            const SizedBox(height: 12),
            Form(
              key: _formKey,
              child: Column(
                children: [
                  TextFormField(
                    controller: _imagemController,
                    decoration: const InputDecoration(
                      labelText: 'URL da imagem (imagem)',
                      border: OutlineInputBorder(),
                      hintText: 'https://...jpg',
                    ),
                    validator: (v) {
                      if (v == null || v.trim().isEmpty) return 'Imagem é obrigatória';
                      if (!v.trim().startsWith('http')) return 'Informe uma URL válida';
                      return null;
                    },
                  ),
                  // preview
                  _imagePreviewWidget(),
                  const SizedBox(height: 12),
                  TextFormField(
                    controller: _tituloController,
                    decoration: const InputDecoration(labelText: 'Título', border: OutlineInputBorder()),
                    validator: (v) => (v == null || v.trim().isEmpty) ? 'Título é obrigatório' : null,
                  ),
                  const SizedBox(height: 12),
                  TextFormField(
                    controller: _descricaoController,
                    decoration: const InputDecoration(labelText: 'Descrição', border: OutlineInputBorder()),
                    keyboardType: TextInputType.number,
                    validator: (v) => (v == null || v.trim().isEmpty) ? 'Descrição é obrigatório' : null,
                  ),
                  const SizedBox(height: 12),
                  TextFormField(
                    controller: _memoriaController,
                    decoration: const InputDecoration(labelText: 'Memória em GB', border: OutlineInputBorder()),
                    keyboardType: TextInputType.number,
                    validator: (v) => (v == null || v.trim().isEmpty) ? 'Memória é obrigatória' : null,
                  ),
                  const SizedBox(height: 20),
                  SizedBox(
                    width: double.infinity,
                    child: ElevatedButton.icon(
                      icon: _saving ? const SizedBox(width: 16, height: 16, child: CircularProgressIndicator(strokeWidth: 2)) : const Icon(Icons.save),
                      label: Text(_saving ? 'Salvando...' : 'Salvar'),
                      onPressed: _saving ? null : _saveComputador,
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
}