import 'package:flutter/material.dart';
import 'habito.dart';
import 'tela_impacto.dart';

// Ponto de partida do app: o Flutter chama o main() e a gente manda rodar
// o widget principal.
void main() {
  runApp(const EcoHabitosApp());
}

class EcoHabitosApp extends StatelessWidget {
  const EcoHabitosApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'EcoHábitos',
      debugShowCheckedModeBanner: false,
      theme: ThemeData(
        useMaterial3: true,
        colorScheme: ColorScheme.fromSeed(seedColor: Colors.green),
      ),
      home: const TelaPrincipal(),
    );
  }
}

// Tela principal: lista de hábitos + dica do dia + progresso da meta semanal
class TelaPrincipal extends StatefulWidget {
  const TelaPrincipal({super.key});

  @override
  State<TelaPrincipal> createState() => _TelaPrincipalState();
}

class _TelaPrincipalState extends State<TelaPrincipal> {
  List<Habito> _habitos = [];
  int _metaSemanal = 5;
  bool _carregando = true; // mostra um círculo girando enquanto lê os dados salvos

  // Dicas que aparecem no topo. A dica muda conforme o dia do mês.
  static const List<String> _dicas = [
    'Um banho de 5 minutos pode economizar dezenas de litros de água.',
    'Desligue da tomada os aparelhos que você não está usando.',
    'Leve sua própria sacola e garrafa para evitar plástico descartável.',
    'Separe o lixo reciclável do orgânico: o trabalho é pequeno e o ganho é grande.',
    'Sempre que der, vá a pé, de bicicleta ou de ônibus em vez de carro.',
    'Aproveite a luz natural e apague as luzes dos cômodos vazios.',
    'Antes de comprar algo novo, pense se dá para consertar, trocar ou doar.',
  ];

  @override
  void initState() {
    super.initState();
    // Assim que a tela nasce, carregamos o que ficou salvo da última vez.
    _carregarDados();
  }

  // CARREGAR: lê os hábitos e a meta salvos e atualiza a tela.
  Future<void> _carregarDados() async {
    final habitos = await Armazenamento.carregarHabitos();
    final meta = await Armazenamento.carregarMeta();
    if (!mounted) return; // se a tela já foi fechada, não faz nada
    setState(() {
      _habitos = habitos;
      _metaSemanal = meta;
      _carregando = false;
    });
  }

  // SALVAR: chamado depois de qualquer mudança na lista.
  Future<void> _salvar() async {
    await Armazenamento.salvarHabitos(_habitos);
  }

  // Abre o formulário, espera a resposta e adiciona o hábito se vier algo.
  Future<void> _abrirDialogoNovo() async {
    final resultado = await showDialog<(String, Categoria)>(
      context: context,
      builder: (_) => const _DialogNovoHabito(),
    );
    if (resultado != null) {
      _adicionar(resultado.$1, resultado.$2);
    }
  }

  // ADICIONAR
  void _adicionar(String titulo, Categoria categoria) {
    setState(() {
      _habitos.insert(
        0,
        Habito(
          id: DateTime.now().microsecondsSinceEpoch.toString(),
          titulo: titulo,
          categoria: categoria,
        ),
      );
    });
    _salvar();
  }

  // CONCLUIR (ou desmarcar): guarda também o momento em que foi concluído
  void _alternarConcluido(Habito habito) {
    setState(() {
      habito.concluido = !habito.concluido;
      habito.concluidoEm = habito.concluido ? DateTime.now() : null;
    });
    _salvar();
  }

  // REMOVER: tira da lista e oferece "Desfazer" por alguns segundos
  void _remover(Habito habito) {
    final posicao = _habitos.indexOf(habito);
    setState(() => _habitos.remove(habito));
    _salvar();

    final mensagens = ScaffoldMessenger.of(context);
    mensagens.clearSnackBars();
    mensagens.showSnackBar(
      SnackBar(
        content: Text('"${habito.titulo}" removido'),
        action: SnackBarAction(
          label: 'Desfazer',
          onPressed: () {
            setState(() {
              final volta =
                  posicao > _habitos.length ? _habitos.length : posicao;
              _habitos.insert(volta, habito);
            });
            _salvar();
          },
        ),
      ),
    );
  }

  // Chamado pela segunda tela quando a pessoa muda a meta semanal
  void _metaAlterada(int novaMeta) {
    setState(() => _metaSemanal = novaMeta);
    Armazenamento.salvarMeta(novaMeta);
  }

  // NAVEGAÇÃO: abre a segunda tela por cima da primeira
  void _abrirImpacto() {
    Navigator.of(context).push(
      MaterialPageRoute(
        builder: (_) => TelaImpacto(
          habitos: _habitos,
          metaSemanal: _metaSemanal,
          aoAlterarMeta: _metaAlterada,
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('EcoHábitos'),
        actions: [
          IconButton(
            tooltip: 'Meu impacto',
            icon: const Icon(Icons.eco),
            onPressed: _abrirImpacto,
          ),
        ],
      ),
      body: _carregando
          ? const Center(child: CircularProgressIndicator())
          : Column(
              children: [
                _cartaoDica(),
                _cartaoMeta(),
                Expanded(child: _lista()),
              ],
            ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: _abrirDialogoNovo,
        icon: const Icon(Icons.add),
        label: const Text('Novo hábito'),
      ),
    );
  }

  // Diferencial criativo 1: dica do dia
  Widget _cartaoDica() {
    final dica = _dicas[DateTime.now().day % _dicas.length];
    return Card(
      margin: const EdgeInsets.fromLTRB(12, 12, 12, 0),
      child: ListTile(
        leading: const Icon(Icons.lightbulb_outline),
        title: const Text('Dica do dia'),
        subtitle: Text(dica),
      ),
    );
  }

  // Diferencial criativo 2: progresso da meta semanal
  Widget _cartaoMeta() {
    final feitos = concluidosNaSemana(_habitos);
    final progresso = _metaSemanal == 0
        ? 0.0
        : (feitos / _metaSemanal).clamp(0.0, 1.0).toDouble();
    return Card(
      margin: const EdgeInsets.fromLTRB(12, 8, 12, 0),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('Meta da semana: $feitos de $_metaSemanal hábitos'),
            const SizedBox(height: 8),
            LinearProgressIndicator(value: progresso, minHeight: 8),
          ],
        ),
      ),
    );
  }

  Widget _lista() {
    if (_habitos.isEmpty) {
      return const Center(
        child: Padding(
          padding: EdgeInsets.all(32),
          child: Text(
            'Nenhum hábito ainda.\nToque em "Novo hábito" para começar!',
            textAlign: TextAlign.center,
          ),
        ),
      );
    }
    return ListView.builder(
      padding: const EdgeInsets.only(bottom: 88), // espaço para o botão não cobrir o último item
      itemCount: _habitos.length,
      itemBuilder: (context, indice) {
        final habito = _habitos[indice];
        return Dismissible(
          key: ValueKey(habito.id),
          direction: DismissDirection.endToStart, // arrastar para a esquerda remove
          background: Container(
            color: Colors.red.shade400,
            alignment: Alignment.centerRight,
            padding: const EdgeInsets.only(right: 24),
            child: const Icon(Icons.delete, color: Colors.white),
          ),
          onDismissed: (_) => _remover(habito),
          child: ListTile(
            leading: Checkbox(
              value: habito.concluido,
              onChanged: (_) => _alternarConcluido(habito),
            ),
            title: Text(
              habito.titulo,
              style: TextStyle(
                decoration:
                    habito.concluido ? TextDecoration.lineThrough : null,
              ),
            ),
            subtitle: Text(
              '${habito.categoria.nome} · evita ${habito.categoria.co2.toStringAsFixed(1)} kg de CO2',
            ),
            trailing: IconButton(
              tooltip: 'Remover',
              icon: const Icon(Icons.delete_outline),
              onPressed: () => _remover(habito),
            ),
            onTap: () => _alternarConcluido(habito),
          ),
        );
      },
    );
  }
}

// Formulário para criar um hábito. Fica num widget próprio para o campo de
// texto ser liberado (dispose) no momento certo, sem dar erro ao fechar.
class _DialogNovoHabito extends StatefulWidget {
  const _DialogNovoHabito();

  @override
  State<_DialogNovoHabito> createState() => _DialogNovoHabitoState();
}

class _DialogNovoHabitoState extends State<_DialogNovoHabito> {
  final TextEditingController _controlador = TextEditingController();
  Categoria _categoria = Categoria.transporte;

  @override
  void dispose() {
    _controlador.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: const Text('Novo hábito'),
      content: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          TextField(
            controller: _controlador,
            autofocus: true,
            textCapitalization: TextCapitalization.sentences,
            decoration: const InputDecoration(
              labelText: 'O que você vai fazer?',
              hintText: 'Ex.: Ir de ônibus para a faculdade',
            ),
          ),
          const SizedBox(height: 16),
          DropdownButtonFormField<Categoria>(
            value: _categoria,
            decoration: const InputDecoration(labelText: 'Categoria'),
            items: Categoria.values
                .map((c) => DropdownMenuItem(value: c, child: Text(c.nome)))
                .toList(),
            onChanged: (nova) {
              if (nova != null) setState(() => _categoria = nova);
            },
          ),
        ],
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context),
          child: const Text('Cancelar'),
        ),
        FilledButton(
          onPressed: () {
            final titulo = _controlador.text.trim();
            if (titulo.isEmpty) return; // não aceita hábito sem nome
            Navigator.pop(context, (titulo, _categoria));
          },
          child: const Text('Adicionar'),
        ),
      ],
    );
  }
}
