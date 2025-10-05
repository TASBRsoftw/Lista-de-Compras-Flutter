import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'dart:convert';

void main() {
  runApp(const MeuApp());
}

class MeuApp extends StatelessWidget {
  const MeuApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Lista de Compras',
      theme: ThemeData(
        primarySwatch: Colors.blue,
        useMaterial3: true,
      ),
      home: const PaginaInicial(),
    );
  }
}

class ItemCompra {
  String nome;
  String categoria;
  bool comprado;
  DateTime dataCriacao;

  ItemCompra({
    required this.nome,
    required this.categoria,
    this.comprado = false,
    required this.dataCriacao,
  });

  Map<String, dynamic> toJson() {
    return {
      'nome': nome,
      'categoria': categoria,
      'comprado': comprado,
      'dataCriacao': dataCriacao.toIso8601String(),
    };
  }

  factory ItemCompra.fromJson(Map<String, dynamic> json) {
    return ItemCompra(
      nome: json['nome'],
      categoria: json['categoria'],
      comprado: json['comprado'] ?? false,
      dataCriacao: DateTime.parse(json['dataCriacao']),
    );
  }

  // Método para debug
  @override
  String toString() {
    return 'ItemCompra{nome: $nome, categoria: $categoria, comprado: $comprado}';
  }
}

class PaginaInicial extends StatefulWidget {
  const PaginaInicial({super.key});

  @override
  State<PaginaInicial> createState() => _PaginaInicialState();
}

class _PaginaInicialState extends State<PaginaInicial> {
  List<ItemCompra> itensCompra = [];
  TextEditingController controladorTexto = TextEditingController();
  TextEditingController controladorPesquisa = TextEditingController();
  TextEditingController controladorCategoria = TextEditingController();
  
  String categoriaSelecionada = 'Todos';
  String termoPesquisa = '';
  bool mostrarApenasNaoComprados = false;
  bool _dadosCarregados = false;
  
  final List<String> categorias = [
    'Todos',
    'Padaria',
    'Hortifruti',
    'Açougue',
    'Laticínios',
    'Limpeza',
    'Bebidas',
    'Mercearia',
    'Outros'
  ];

  @override
  void initState() {
    super.initState();
    _inicializarDados();
    controladorPesquisa.addListener(_atualizarPesquisa);
  }

  // INICIALIZAÇÃO MELHORADA
  Future<void> _inicializarDados() async {
    await _carregarDados();
    setState(() {
      _dadosCarregados = true;
    });
  }

  void _atualizarPesquisa() {
    setState(() {
      termoPesquisa = controladorPesquisa.text;
    });
  }

  // PERSISTÊNCIA COM SHARED_PREFERENCES - CORRIGIDA
  Future<void> _salvarDados() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final listaJson = itensCompra.map((item) => item.toJson()).toList();
      final resultado = await prefs.setString('lista_compras', json.encode(listaJson));
      
      if (resultado) {
        debugPrint('✅ Dados salvos com sucesso! Itens: ${itensCompra.length}');
      } else {
        debugPrint('❌ Falha ao salvar dados no SharedPreferences');
      }
    } catch (e) {
      debugPrint('❌ Erro ao salvar dados: $e');
    }
  }

  Future<void> _carregarDados() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final dados = prefs.getString('lista_compras');
      
      if (dados != null && dados.isNotEmpty) {
        final listaDecodificada = json.decode(dados) as List;
        final listaCarregada = listaDecodificada.map((itemJson) {
          return ItemCompra.fromJson(itemJson);
        }).toList();

        debugPrint('📥 Dados carregados: ${listaCarregada.length} itens');
        
        setState(() {
          itensCompra = listaCarregada;
        });
      } else {
        debugPrint('📭 Nenhum dado encontrado no SharedPreferences');
        setState(() {
          itensCompra = [];
        });
      }
    } catch (e) {
      debugPrint('❌ Erro ao carregar dados: $e');
      // Em caso de erro, começa com lista vazia
      setState(() {
        itensCompra = [];
      });
    }
  }

  // SALVAR DADOS APÓS CADA MODIFICAÇÃO
  void _salvarEAAtualizar() {
    _salvarDados();
    setState(() {});
  }

  List<ItemCompra> get _itensFiltrados {
    return itensCompra.where((item) {
      final correspondePesquisa = item.nome.toLowerCase().contains(termoPesquisa.toLowerCase());
      final correspondeCategoria = categoriaSelecionada == 'Todos' || item.categoria == categoriaSelecionada;
      final correspondeFiltroComprado = !mostrarApenasNaoComprados || !item.comprado;
      
      return correspondePesquisa && correspondeCategoria && correspondeFiltroComprado;
    }).toList();
  }

  @override
  Widget build(BuildContext context) {
    final itensComprados = itensCompra.where((item) => item.comprado).length;
    final itensRestantes = itensCompra.length - itensComprados;

    // Mostrar loading enquanto os dados não são carregados
    if (!_dadosCarregados) {
      return Scaffold(
        body: Center(
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              CircularProgressIndicator(),
              SizedBox(height: 16),
              Text('Carregando sua lista...'),
            ],
          ),
        ),
      );
    }

    return Scaffold(
      appBar: AppBar(
        title: const Text('Lista de Compras'),
        backgroundColor: Colors.blue,
        foregroundColor: Colors.white,
        actions: [
          // Botão para debug - remover em produção
          IconButton(
            icon: Icon(Icons.bug_report),
            onPressed: _debugDados,
            tooltip: 'Debug dados',
          ),
          IconButton(
            icon: const Icon(Icons.share),
            onPressed: _compartilharLista,
            tooltip: 'Compartilhar lista',
          ),
          IconButton(
            icon: const Icon(Icons.clear_all),
            onPressed: limparLista,
            tooltip: 'Limpar lista',
          ),
        ],
      ),
      
      body: Column(
        children: [
          // Área de pesquisa
          Container(
            padding: const EdgeInsets.all(16.0),
            decoration: BoxDecoration(
              color: Colors.grey[100],
              boxShadow: [
                BoxShadow(
                  color: Colors.grey.withOpacity(0.3),
                  spreadRadius: 1,
                  blurRadius: 3,
                  offset: const Offset(0, 2),
                ),
              ],
            ),
            child: Column(
              children: [
                TextField(
                  controller: controladorPesquisa,
                  decoration: const InputDecoration(
                    hintText: 'Pesquisar itens...',
                    border: OutlineInputBorder(),
                    prefixIcon: Icon(Icons.search),
                  ),
                ),
                const SizedBox(height: 12),
                
                Row(
                  children: [
                    Expanded(
                      child: DropdownButtonFormField<String>(
                        value: categoriaSelecionada,
                        items: categorias.map((categoria) {
                          return DropdownMenuItem(
                            value: categoria,
                            child: Text(categoria),
                          );
                        }).toList(),
                        onChanged: (valor) {
                          setState(() {
                            categoriaSelecionada = valor!;
                          });
                        },
                        decoration: const InputDecoration(
                          labelText: 'Categoria',
                          border: OutlineInputBorder(),
                        ),
                      ),
                    ),
                    const SizedBox(width: 12),
                    FilterChip(
                      label: const Text('Apenas não comprados'),
                      selected: mostrarApenasNaoComprados,
                      onSelected: (selecionado) {
                        setState(() {
                          mostrarApenasNaoComprados = selecionado;
                        });
                      },
                    ),
                  ],
                ),
              ],
            ),
          ),
          
          // Área para adicionar itens
          Container(
            padding: const EdgeInsets.all(16.0),
            decoration: BoxDecoration(
              color: Colors.blue[50],
            ),
            child: Row(
              children: [
                Expanded(
                  child: Column(
                    children: [
                      TextField(
                        controller: controladorTexto,
                        decoration: const InputDecoration(
                          hintText: 'Digite um item...',
                          border: OutlineInputBorder(),
                        ),
                        onSubmitted: (texto) => adicionarItem(),
                      ),
                      const SizedBox(height: 8),
                      DropdownButtonFormField<String>(
                        value: 'Outros',
                        items: categorias.sublist(1).map((categoria) {
                          return DropdownMenuItem(
                            value: categoria,
                            child: Text(categoria),
                          );
                        }).toList(),
                        onChanged: (valor) {
                          controladorCategoria.text = valor!;
                        },
                        decoration: const InputDecoration(
                          labelText: 'Categoria',
                          border: OutlineInputBorder(),
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: 8),
                ElevatedButton(
                  onPressed: adicionarItem,
                  child: const Text('Adicionar'),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: Colors.blue,
                    foregroundColor: Colors.white,
                    padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 15),
                  ),
                ),
              ],
            ),
          ),
          
          // Estatísticas
          if (itensCompra.isNotEmpty)
            Container(
              padding: const EdgeInsets.all(16),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceAround,
                children: [
                  _criarEstatistica('Total', '${itensCompra.length}', Icons.list, Colors.blue),
                  _criarEstatistica('Comprados', '$itensComprados', Icons.check_circle, Colors.green),
                  _criarEstatistica('Restantes', '$itensRestantes', Icons.pending, Colors.orange),
                ],
              ),
            ),
          
          // Lista de itens
          Expanded(
            child: _itensFiltrados.isEmpty
                ? Center(
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Icon(Icons.shopping_cart_outlined, size: 64, color: Colors.grey[400]),
                        const SizedBox(height: 16),
                        Text(
                          itensCompra.isEmpty ? 'Sua lista está vazia!' : 'Nenhum item encontrado!',
                          style: const TextStyle(fontSize: 20, fontWeight: FontWeight.bold),
                        ),
                        Text(
                          itensCompra.isEmpty 
                            ? 'Adicione itens para começar suas compras'
                            : 'Tente ajustar os filtros de pesquisa',
                          style: TextStyle(fontSize: 16, color: Colors.grey),
                          textAlign: TextAlign.center,
                        ),
                      ],
                    ),
                  )
                : ListView.builder(
                    padding: const EdgeInsets.all(8),
                    itemCount: _itensFiltrados.length,
                    itemBuilder: (context, indice) {
                      final item = _itensFiltrados[indice];
                      final indiceOriginal = itensCompra.indexOf(item);
                      
                      return ItemLista(
                        key: ValueKey('${item.nome}_${item.dataCriacao.millisecondsSinceEpoch}'),
                        item: item,
                        onCheckChanged: (comprado) => marcarComoComprado(indiceOriginal, comprado),
                        onRemover: () => mostrarConfirmacaoRemocao(indiceOriginal),
                        onEditar: () => _mostrarDialogoEditarItem(indiceOriginal),
                      );
                    },
                  ),
          ),
        ],
      ),

      floatingActionButton: FloatingActionButton(
        onPressed: _mostrarDialogoAdicionarRapido,
        backgroundColor: Colors.blue,
        foregroundColor: Colors.white,
        child: const Icon(Icons.add),
      ),
    );
  }

  Widget _criarEstatistica(String titulo, String valor, IconData icone, Color cor) {
    return Column(
      children: [
        Icon(icone, color: cor, size: 24),
        const SizedBox(height: 4),
        Text(valor, style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold, color: cor)),
        Text(titulo, style: const TextStyle(fontSize: 12, color: Colors.grey)),
      ],
    );
  }

  void adicionarItem() {
    String novoItem = controladorTexto.text.trim();
    String categoria = controladorCategoria.text.isNotEmpty ? controladorCategoria.text : 'Outros';
    
    if (novoItem.isNotEmpty) {
      if (itensCompra.any((item) => item.nome.toLowerCase() == novoItem.toLowerCase())) {
        _mostrarMensagem('Este item já está na sua lista!');
        return;
      }
      
      setState(() {
        itensCompra.add(ItemCompra(
          nome: novoItem,
          categoria: categoria,
          dataCriacao: DateTime.now(),
        ));
        controladorTexto.clear();
      });
      
      _salvarEAAtualizar();
      _mostrarMensagem('Item "$novoItem" adicionado!');
    }
  }

  void removerItem(int indice) {
    String itemRemovido = itensCompra[indice].nome;
    setState(() {
      itensCompra.removeAt(indice);
    });
    _salvarEAAtualizar();
    _mostrarMensagem('Item "$itemRemovido" removido!');
  }

  void marcarComoComprado(int indice, bool comprado) {
    setState(() {
      itensCompra[indice].comprado = comprado;
    });
    _salvarEAAtualizar();
  }

  void limparLista() {
    if (itensCompra.isEmpty) return;
    
    showDialog(
      context: context,
      builder: (BuildContext context) {
        return AlertDialog(
          title: const Text('Limpar Lista'),
          content: const Text('Tem certeza que deseja remover todos os itens?'),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(context).pop(),
              child: const Text('Cancelar'),
            ),
            TextButton(
              onPressed: () {
                setState(() {
                  itensCompra.clear();
                });
                _salvarEAAtualizar();
                Navigator.of(context).pop();
                _mostrarMensagem('Lista limpa!');
              },
              child: const Text('Limpar', style: TextStyle(color: Colors.red)),
            ),
          ],
        );
      },
    );
  }

  void mostrarConfirmacaoRemocao(int indice) {
    showDialog(
      context: context,
      builder: (BuildContext context) {
        return AlertDialog(
          title: const Text('Remover Item'),
          content: Text('Remover "${itensCompra[indice].nome}" da lista?'),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(context).pop(),
              child: const Text('Cancelar'),
            ),
            TextButton(
              onPressed: () {
                removerItem(indice);
                Navigator.of(context).pop();
              },
              child: const Text('Remover', style: TextStyle(color: Colors.red)),
            ),
          ],
        );
      },
    );
  }

  void _mostrarDialogoAdicionarRapido() {
    final controllerNome = TextEditingController();
    String categoriaSelecionada = 'Outros';

    showDialog(
      context: context,
      builder: (context) {
        return AlertDialog(
          title: const Text('Adicionar Item'),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              TextField(
                controller: controllerNome,
                decoration: const InputDecoration(
                  labelText: 'Nome do item',
                  border: OutlineInputBorder(),
                ),
              ),
              const SizedBox(height: 12),
              DropdownButtonFormField<String>(
                value: categoriaSelecionada,
                items: categorias.sublist(1).map((categoria) {
                  return DropdownMenuItem(
                    value: categoria,
                    child: Text(categoria),
                  );
                }).toList(),
                onChanged: (valor) {
                  categoriaSelecionada = valor!;
                },
                decoration: const InputDecoration(
                  labelText: 'Categoria',
                  border: OutlineInputBorder(),
                ),
              ),
            ],
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(context).pop(),
              child: const Text('Cancelar'),
            ),
            ElevatedButton(
              onPressed: () {
                if (controllerNome.text.trim().isNotEmpty) {
                  setState(() {
                    itensCompra.add(ItemCompra(
                      nome: controllerNome.text.trim(),
                      categoria: categoriaSelecionada,
                      dataCriacao: DateTime.now(),
                    ));
                  });
                  _salvarEAAtualizar();
                  Navigator.of(context).pop();
                  _mostrarMensagem('Item adicionado!');
                }
              },
              child: const Text('Adicionar'),
            ),
          ],
        );
      },
    );
  }

  void _mostrarDialogoEditarItem(int indice) {
    final item = itensCompra[indice];
    final controllerNome = TextEditingController(text: item.nome);
    String categoriaSelecionada = item.categoria;

    showDialog(
      context: context,
      builder: (context) {
        return AlertDialog(
          title: const Text('Editar Item'),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              TextField(
                controller: controllerNome,
                decoration: const InputDecoration(
                  labelText: 'Nome do item',
                  border: OutlineInputBorder(),
                ),
              ),
              const SizedBox(height: 12),
              DropdownButtonFormField<String>(
                value: categoriaSelecionada,
                items: categorias.sublist(1).map((categoria) {
                  return DropdownMenuItem(
                    value: categoria,
                    child: Text(categoria),
                  );
                }).toList(),
                onChanged: (valor) {
                  categoriaSelecionada = valor!;
                },
                decoration: const InputDecoration(
                  labelText: 'Categoria',
                  border: OutlineInputBorder(),
                ),
              ),
            ],
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(context).pop(),
              child: const Text('Cancelar'),
            ),
            ElevatedButton(
              onPressed: () {
                setState(() {
                  itensCompra[indice].nome = controllerNome.text.trim();
                  itensCompra[indice].categoria = categoriaSelecionada;
                });
                _salvarEAAtualizar();
                Navigator.of(context).pop();
                _mostrarMensagem('Item atualizado!');
              },
              child: const Text('Salvar'),
            ),
          ],
        );
      },
    );
  }

  // DEBUG - Para verificar se os dados estão sendo salvos
  void _debugDados() async {
    final prefs = await SharedPreferences.getInstance();
    final dados = prefs.getString('lista_compras');
    
    showDialog(
      context: context,
      builder: (context) {
        return AlertDialog(
          title: Text('Debug - Dados Salvos'),
          content: SingleChildScrollView(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text('Itens na memória: ${itensCompra.length}'),
                Text('Dados no SharedPreferences: ${dados?.length ?? 0} bytes'),
                SizedBox(height: 16),
                Text('Itens:'),
                for (var item in itensCompra)
                  Text(' - ${item.nome} (${item.categoria}) - ${item.comprado ? "✓" : "□"}'),
              ],
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(context).pop(),
              child: Text('Fechar'),
            ),
          ],
        );
      },
    );
  }

  void _compartilharLista() {
    if (itensCompra.isEmpty) {
      _mostrarMensagem('A lista está vazia!');
      return;
    }

    final comprados = itensCompra.where((item) => item.comprado).toList();
    final naoComprados = itensCompra.where((item) => !item.comprado).toList();

    String textoCompartilhamento = '📋 MINHA LISTA DE COMPRAS 📋\n\n';
    
    if (naoComprados.isNotEmpty) {
      textoCompartilhamento += '🛒 A COMPRAR:\n';
      final porCategoria = _agruparPorCategoria(naoComprados);
      porCategoria.forEach((categoria, itens) {
        textoCompartilhamento += '\n$categoria:\n';
        itens.forEach((item) {
          textoCompartilhamento += '□ ${item.nome}\n';
        });
      });
    }

    if (comprados.isNotEmpty) {
      textoCompartilhamento += '\n✅ COMPRADOS:\n';
      final porCategoria = _agruparPorCategoria(comprados);
      porCategoria.forEach((categoria, itens) {
        textoCompartilhamento += '\n$categoria:\n';
        itens.forEach((item) {
          textoCompartilhamento += '✓ ${item.nome}\n';
        });
      });
    }

    showDialog(
      context: context,
      builder: (context) {
        return AlertDialog(
          title: const Text('Compartilhar Lista'),
          content: SingleChildScrollView(
            child: SelectableText(textoCompartilhamento),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(context).pop(),
              child: const Text('Fechar'),
            ),
          ],
        );
      },
    );
  }

  Map<String, List<ItemCompra>> _agruparPorCategoria(List<ItemCompra> itens) {
    final mapa = <String, List<ItemCompra>>{};
    for (final item in itens) {
      mapa.putIfAbsent(item.categoria, () => []).add(item);
    }
    return mapa;
  }

  void _mostrarMensagem(String mensagem) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(mensagem),
        duration: const Duration(seconds: 2),
      ),
    );
  }

  @override
  void dispose() {
    controladorTexto.dispose();
    controladorPesquisa.dispose();
    controladorCategoria.dispose();
    super.dispose();
  }
}

class ItemLista extends StatelessWidget {
  final ItemCompra item;
  final Function(bool) onCheckChanged;
  final VoidCallback onRemover;
  final VoidCallback onEditar;

  const ItemLista({
    Key? key,
    required this.item,
    required this.onCheckChanged,
    required this.onRemover,
    required this.onEditar,
  }) : super(key: key);

  @override
  Widget build(BuildContext context) {
    return Card(
      margin: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
      child: ListTile(
        leading: Checkbox(
          value: item.comprado,
          onChanged: (valor) => onCheckChanged(valor ?? false),
        ),
        title: Text(
          item.nome,
          style: TextStyle(
            decoration: item.comprado ? TextDecoration.lineThrough : null,
            color: item.comprado ? Colors.grey : Colors.black,
          ),
        ),
        subtitle: Text(item.categoria),
        trailing: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            IconButton(
              icon: Icon(Icons.edit, color: Colors.blue),
              onPressed: onEditar,
            ),
            IconButton(
              icon: Icon(Icons.delete, color: Colors.red),
              onPressed: onRemover,
            ),
          ],
        ),
        tileColor: item.comprado ? Colors.green[50] : null,
      ),
    );
  }
}