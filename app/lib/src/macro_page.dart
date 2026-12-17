// SPDX-License-Identifier: AGPL-3.0-only
// 自訂巨集：一串按鍵組合、文字、等待，存在本機。
import 'package:material_ui/material_ui.dart';

import 'remote_input.dart';
import 'store.dart';

const macroHelp = '一行一個動作：\n'
    '  Ctrl+Shift+T　按鍵組合（Ctrl、Alt/Option、Shift、Win/Cmd）\n'
    '  text: 你好　　打一段文字（支援中文）\n'
    '  wait: 500　　等 500 毫秒（最多 10000）\n'
    '  # 開頭是註解';

class MacroPage extends StatefulWidget {
  const MacroPage({super.key});

  @override
  State<MacroPage> createState() => _MacroPageState();
}

class _MacroPageState extends State<MacroPage> {
  final _store = MacroStore();
  List<Macro>? _list;

  @override
  void initState() {
    super.initState();
    _store.load().then((l) => setState(() => _list = l));
  }

  Future<void> _edit([int? index]) async {
    final list = _list!;
    final m = await showDialog<Macro>(context: context, builder: (_) => MacroDialog(initial: index == null ? null : list[index]));
    if (m == null) return;
    setState(() {
      if (index == null) {
        _list = [...list, m];
      } else {
        _list = [...list]..[index] = m;
      }
    });
    await _store.save(_list!);
  }

  Future<void> _delete(int index) async {
    setState(() => _list = [..._list!]..removeAt(index));
    await _store.save(_list!);
  }

  @override
  Widget build(BuildContext context) {
    final list = _list;
    return Scaffold(
      appBar: AppBar(title: const Text('我的巨集')),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: list == null ? null : () => _edit(),
        icon: const Icon(Icons.add),
        label: const Text('新增巨集'),
      ),
      body: list == null
          ? const Center(child: CircularProgressIndicator())
          : ListView(padding: const EdgeInsets.fromLTRB(12, 12, 12, 96), children: [
              const Card(child: Padding(padding: EdgeInsets.all(14), child: Text(macroHelp))),
              if (list.isEmpty) const Padding(padding: EdgeInsets.all(24), child: Text('還沒有巨集。', textAlign: TextAlign.center)),
              for (final (i, m) in list.indexed)
                Card(
                  child: ListTile(
                    leading: const Icon(Icons.playlist_play),
                    title: Text(m.name),
                    subtitle: Text(m.script.trim().split('\n').take(3).join('  ／  '), maxLines: 2, overflow: TextOverflow.ellipsis),
                    onTap: () => _edit(i),
                    trailing: IconButton(tooltip: '刪除', icon: const Icon(Icons.delete_outline), onPressed: () => _delete(i)),
                  ),
                ),
            ]),
    );
  }
}

class MacroDialog extends StatefulWidget {
  const MacroDialog({super.key, this.initial});
  final Macro? initial;

  @override
  State<MacroDialog> createState() => _MacroDialogState();
}

class _MacroDialogState extends State<MacroDialog> {
  late final _name = TextEditingController(text: widget.initial?.name ?? '');
  late final _script = TextEditingController(text: widget.initial?.script ?? '');
  String? _error;

  @override
  void dispose() {
    _name.dispose();
    _script.dispose();
    super.dispose();
  }

  void _save() {
    final name = _name.text.trim();
    if (name.isEmpty) {
      setState(() => _error = '請取個名字');
      return;
    }
    final p = parseMacro(_script.text);
    if (p.error != null) {
      setState(() => _error = p.error);
      return;
    }
    Navigator.pop(context, Macro(name.length > 30 ? name.substring(0, 30) : name, _script.text.trim()));
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: Text(widget.initial == null ? '新增巨集' : '編輯巨集'),
      content: SizedBox(
        width: 420,
        child: SingleChildScrollView(
          child: Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.start, children: [
            TextField(controller: _name, decoration: const InputDecoration(labelText: '名稱', border: OutlineInputBorder())),
            const SizedBox(height: 12),
            TextField(
              controller: _script,
              minLines: 5,
              maxLines: 12,
              style: const TextStyle(fontFamily: 'monospace'),
              decoration: const InputDecoration(labelText: '動作', border: OutlineInputBorder(), hintText: 'Win+R\nwait: 400\ntext: notepad\nEnter'),
            ),
            const SizedBox(height: 8),
            Text(macroHelp, style: Theme.of(context).textTheme.bodySmall),
            if (_error != null) ...[
              const SizedBox(height: 8),
              Text(_error!, style: TextStyle(color: Theme.of(context).colorScheme.error)),
            ],
          ]),
        ),
      ),
      actions: [
        TextButton(onPressed: () => Navigator.pop(context), child: const Text('取消')),
        FilledButton(onPressed: _save, child: const Text('儲存')),
      ],
    );
  }
}
